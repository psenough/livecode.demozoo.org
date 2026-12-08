#version 410 core

uniform float fGlobalTime; // in seconds
uniform vec2 v2Resolution; // viewport resolution (in pixels)
uniform float fFrameTime; // duration of the last frame, in seconds

uniform sampler1D texFFT; // towards 0.0 is bass / lower freq, towards 1.0 is higher / treble freq
uniform sampler1D texFFTSmoothed; // this one has longer falloff and less harsh transients
uniform sampler1D texFFTIntegrated; // this is continually increasing
uniform sampler2D texPreviousFrame; // screenshot of the previous frame
uniform sampler2D texChecker;
uniform sampler2D texNoise;
uniform sampler2D texTex1;
uniform sampler2D texTex2;
uniform sampler2D texTex3;
uniform sampler2D texTex4;
uniform float fMidiKnob;

layout(location = 0) out vec4 out_color; // out_color must be written in order to see anything

#define time fGlobalTime
#define beat (time*125/60.)
#define rep(p,s) (mod(p,s)-s/2.)
#define repc(p,s) (rep(p-s/2., s))
#define rep2(p,s) (abs(rep(p,2.*s))-s/2.)
#define PI 3.14159265
#define INF 1e12
#define quant(p,s) (floor(p/s)*s)

float hash(float t) {return fract(sin(t)*4331.21335);}
float hash(vec2 t) {return hash(dot(t, vec2(1.123, 2.12313)));}
float hash(vec3 t) {return hash(dot(t, vec3(1.123, 2.12313, 1.5143)));}

mat2 mr(float t) {float c=cos(t),s=sin(t); return mat2(c,s,-s,c);}

float box(vec3 p, vec3 s) {
  p=abs(p)-s;
  return max(p.x, max(p.y, p.z));
}

vec3 ct(vec3 p) {
  if(p.x<p.y) p.xy = p.yx;
  if(p.y<p.z) p.yz = p.zy;
  if(p.x<p.y) p.xy = p.yx;
  return p;
}

float h=0.;

float map(vec3 p) {
  vec3 op=p;
  p.z += time-.3*exp(-fract(beat)*3.)*h;
  p.xy *= mr(p.z*.12);
  vec3 pc = floor(p);
  
  p = rep(p, 1.4);
  float m;
  vec3 bs = vec3(vec2(.0), INF).zxy;
  p = ct(abs(p));
  p.xy *= mr(min(0., sin(time*.6-.05*h)));
  p.yz *= mr(min(0., sin(time*.4-.05*h)));
  m = box(p, bs);
  
  float s=1., o=mix(.0, .2, sqrt(sin(op.z*.4-time)*.5+.5));
  vec3 bs1=vec3(.25);
  for(float i=0.; i<3.; ++i) {
    float ss = 2.17;
    s *= ss;
    p *= ss;
    p=p.yzx;
    float rn=pc.z + i;
    p = ct(abs(p));
    
    bs1.xy *= mr(mix(.1, .2, hash(rn)));
    p += vec3(hash(rn), hash(rn+1.2), hash(rn+.55));
    float bb = beat + hash(rn+.22);
    p.x += (floor(bb) + pow(fract(bb), 4.))*.01;
    p = rep2(p, .8);
    float m1=box(p, bs1)/s;
    m1 = max(m1, m-o);
    m = min(m, m1);
    o *= mix(.33, .43, exp(-.2*fract(beat - .1*pc.z)));
  }
  return m;
}

void main(void)
{
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
	uv -= 0.5;
	uv /= vec2(v2Resolution.y / v2Resolution.x, 1);
  h = hash(uv.y+1.17+time) * 2.*length(uv);

  vec3 c;
  vec3 O=vec3(0.), D=vec3(uv, .5);
  D.xy *= 1.+mix(1.2, 1., exp(-fract(beat)))*length(D.xy);
  D=normalize(D);
  mat2 m1=mr(time*.1), m2=mr(sin(time*.12)*4.);
  O.xz *= m1; D.xz *= m1; 
  O.xy *= m2; D.xy *= m2; 
  float d, i, I=64.;
  for(i=0.; i<I; ++i) {
    vec3 p=O+D*d;
    float m=map(p);
    d += m;
    float thr = mix(.001, .03, hash(uv+time) * exp(-fract(beat)*2.));
    if(m < thr*d) {
      break;
    }
  }
  c += exp(-d*.1) * pow(1.-i/I, 4.)*1.4;
  vec3 colo = vec3(1.5, 1.3, 1.);
  colo = mix(colo.bgr, colo, exp(-d*.2));
  c = pow(c, colo/2.);
  c *= 1.-smoothstep(.5, 1.2, length(uv + vec2(0., .05*(h-.5))));
  
	out_color = vec4(c, 0.);
}