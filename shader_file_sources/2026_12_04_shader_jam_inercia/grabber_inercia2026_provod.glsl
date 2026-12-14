#version 420 core

uniform float fGlobalTime; // in seconds
uniform vec2 v2Resolution; // viewport resolution (in pixels)
uniform float fFrameTime; // duration of the last frame, in seconds

uniform sampler1D texFFT; // towards 0.0 is bass / lower freq, towards 1.0 is higher / treble freq
uniform sampler1D texFFTSmoothed; // this one has longer falloff and less harsh transients
uniform sampler1D texFFTIntegrated; // this is continually increasing
uniform sampler2D texPreviousFrame; // screenshot of the previous frame
uniform sampler2D texChecker;
uniform sampler2D texInercia2026;
uniform sampler2D texInerciaBW;
uniform sampler2D texInerciaBW_t;
uniform sampler2D texInerciaID;
uniform sampler2D texInerciaID_t;
uniform sampler2D texNoise;
uniform sampler2D texTex1;
uniform sampler2D texTex2;
uniform sampler2D texTex3;
uniform sampler2D texTex4;

layout(r32ui) uniform coherent uimage2D[3] computeTex;
layout(r32ui) uniform coherent uimage2D[3] computeTexBack;

layout(location = 0) out vec4 out_color; // out_color must be written in order to see anything

float t=0.;

#define fft(f) (texture(texFFT,f/textureSize(texFFT,0).x).r)
#define ffts(f) (texture(texFFTSmoothed,f/textureSize(texFFTSmoothed,0).x).r)
#define ffti(f) (texture(texFFTIntegrated,f/textureSize(texFFTIntegrated,0).x).r)

#define mr(a) mat2(cos(a),sin(a),-sin(a),cos(a)) 

float hash(float f) { return fract(sin(f)*64598.2345);}
float hash(vec2 f){return hash(dot(f,vec2(17.34578,42.1324)));}

const vec3 E=vec3(0.,.001,1.);
float noise(vec2 f) {
  vec2 F=floor(f);f-=F;
  f*=f*(3.-2.*f);
  return mix(
    mix(hash(F),hash(F+E.zx),f.x),
    mix(hash(F+E.xz),hash(F+E.zz),f.x), f.y);
}

float fbm(vec2 v){
  return noise(v)*.5+noise(v*1.89)*.25 + noise(v*4.2)*.125;
}

float vmax(vec3 v){return max(max(v.x,v.y),v.z);}
float box(vec3 p, vec3 s) {
  return vmax(abs(p)-s);
}
#define rep(p,s) (mod(p,s)-s*.5)

float wm = 0.;
float w(vec3 p) {
  wm = 0.;
  float h = fbm(p.xz*1.4);
  h*=h*h;
  float d = p.y - max(0.,h-.15) + fbm(p.xz*3.)*.07;
  d*=.6;
  
  vec2 cs = vec2(3.);
  vec2 cell = floor(p.xz/cs);
  p.xz = rep(p.xz, cs);
  float ch = hash(cell)-.5;
  p.xz += ch*1.;
  
  float bd = 1e6;
  for (float i = 0.; i < 5.; ++i) {
    float rnd=hash(i+ch)-.5;
    vec2 bs = vec2(.07+.03*hash(rnd),.6+1.*rnd+.8*ffts(i));
    vec3 bp = p;
    bp += .3*rnd;
    rnd=hash(rnd+i)-.5;
    bp.xy *= mr(rnd + sign(hash(rnd)-.5)*.4*fft(i));
    bp.xz *= mr(rnd*3.+sign(hash(i)-.5)*ffti(i)*.3);
    bd = min(bd, box(bp, bs.xyx));
  }
  
  if (bd < d) { d = bd; wm = 1.; }
  
  return d;
}

vec3 wn(vec3 p) {
  return normalize(vec3(
    w(p+E.yxx) - w(p-E.yxx),
    w(p+E.xyx) - w(p-E.xyx),
    w(p+E.xxy) - w(p-E.xxy)));
}

float tr(vec3 O, vec3 D, float l, float L) {
  for (float i = 0.; i < 100.; ++i) {
    float d = w(O+D*l);
    l += d;
    if (d < .001*l || l > L) break;
  }
  return l;
}

vec3 ld=normalize(vec3(1.));

vec3 planes(vec3 O, vec3 D, float L) {
  if (D.z == 0.) return vec3(0.);
  float gap = 5.;
  float dl = gap / abs(D.z);
  
  float l = 0.;
  l = fract(O.z) - gap;
  l = mod(O.z, gap) - gap;
  //l = 0.;
  
  
  vec3 c = vec3(0.);//vec3(step(length(pc),.02));
  /*
  vec2 uv = (O+D*(l+dl)).xy;
  uv.x -= 1.; 
  uv.y *= -4.; uv.y += 1.5;
  if (all(lessThan(uv,vec2(1.))) && all(greaterThan(uv,vec2(0.))))
    c += .4*texture(texInerciaBW, uv).rgb;
  */
  
  for (float pi = 0.; pi < 5.; ++pi) {
    l += dl;
    if (l >= L) break;

    vec3 p = O + D * l;
    
    //p.y-=t*.1;
    
    
    float d = w(p);
    c += .3*step(abs(.1-d), .01);
    
    vec2 uv = p.xy;
    uv.x -= 2.;// + hash(floor(p.z)); 
    uv.y *= -4.; uv.y += 1.5;
    if (pi == 1. && d > 0. && all(lessThan(uv,vec2(1.))) && all(greaterThan(uv,vec2(0.))))
      c += .4*texture(texInerciaBW, uv).rgb;
    
    vec2 pc = rep(p.xy, vec2(1.));
    c += .2*vec3(step(length(pc),.02));
  }
  
  return c;
}

vec3 pix(vec2 uv, float seed) {
  vec3 O=vec3(0., 0., 0.), D=normalize(vec3(uv, -2.));
  vec3 C=vec3(0.);
  
  float coc = .1;
  float fov = 1.;
  float foc = 2.;
  
  //float r1 = seed+=hash(seed+uv.x-uv.y), r2 = hash(seed) * 3.141593 * 2.;
  //O.xy += coc * sqrt(r1) * vec2(sin(r2), cos(r2));
  
  //D = normalize(vec3(uv *fov, -foc));
  
  float tb = floor(t);
  float tb2 = floor(t/2.);
  float trnd = hash(tb);
  D.xz*=mr(.4*(trnd-.5));
  D.yz*=mr(.2+.1*hash(tb+.1));
  
  O.y += 1. + hash(tb2+.2);
  O.x += hash(tb+.3);
  O.z -= 10. * mod(t, 100.);
  
  float l = 0., L = 20.;
  l = tr(O, D, l, L);
  C += planes(O, D, l);
  
  if (l < L) {
    vec3 p = O + D * l;
    vec3 n = wn(p);
    vec3 c=vec3(0.);
    vec3 ma = vec3(.3);
    float ms = 0.;
    if (wm == 1.) {
      ma = 1.6*vec3(.5,.13,.05);
      ms = 100.;
    }
    
    c += ma * max(0., dot(ld, n));
    float shL = 5.;
    float sh = step(shL, tr(p,ld,.01,shL));
    c *= sh;
    c += ma*vec3(.1,.2,.3)*max(0., dot(ld,reflect(ld,n)));
    c += ma*pow(max(0., dot(n,normalize(ld-D))), ms);
    C += c*(1.-l/L);
  }

  
  return C;
}

void main(void) {
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
	uv -= 0.5;
	uv /= vec2(v2Resolution.y / v2Resolution.x, 1);
  
  t=fGlobalTime;

  
  vec3 C = pix(uv, fract(t));

  C *= 1.-length(uv)+.4;

  //C=vec3(fft(gl_FragCoord.x));
	out_color = vec4(C, 0.);
}