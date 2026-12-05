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

#define R v2Resolution
#define T fGlobalTime

#define PI  3.141592653
#define PI2 6.283185307

#define MIN_DIST 1e-5
#define MAX_DIST 90.

vec3 hit,hp;
float travelSpeed = 0.;
const float sp = 7., hf = sp/2., qt = hf/2.;

mat2 rot (float a) { return mat2(cos(a),sin(a),-sin(a),cos(a)); }

float hash21( vec2 p ) { return fract(sin(dot(p,vec2(23.43,84.21))) *4832.3234); }

vec4 getTexture(sampler2D sampler, vec2 uv){
     ivec2 size = textureSize(sampler,0);
     float ratio = float(size.x/size.y);     
    return texture(sampler,uv*vec2(1.,-1.*ratio)-.5);
}

float box(vec3 p, vec3 b){
    vec3 d = abs(p)-b;
    return length(max(d,0.))+min(max(d.x,max(d.y,d.z)),.0);
}

void modPolar(inout vec2 p, float n) {
    float h = PI/n;
    float a = mod(atan(p.y,p.x)+h, 2.*h)-h;
    p = vec2(cos(a),sin(a))*length(p);
}

vec2 path(float z) {
    return vec2(
        2.3*sin(z*.153)-1.2*sin(z*.079),
        1.4*cos(z*.223)-2.1*sin(z*.127)
    );
}

float fractal(vec3 p, float df) {
    float s = 1.75;
    float tf = 0.;
    float md = texture(texFFTSmoothed, .25).x;
    for (int i=0; i<2; i++) {
      p = abs(p)-(1.25);
      
      
      if (p.x<p.y) p.xy = p.yx;
      if (p.x<p.z) p.xz = p.zx;
      if (p.y<p.z) p.yz = p.zy;

      p = p*2.5-vec3(15+(md*50.),3,-1);
      s *= .75/2.5;
    }
  
    return box(p,vec3(.25,sp,1.25))*s;
}
  
vec2 map(vec3 p) {
    vec2 res = vec2(1e5,0);
    p.xy -= path(p.z);
    vec3 q = p;
    float id = floor((p.z+hf)/sp);
    p.z = mod(p.z+hf,sp)-hf;

    float hs =hash21(vec2(1,id));
    float md = texture(texFFT, hs).x*10.;
    p.xy*=rot(T*(hs*.5));

    float cuts = floor(hs*10.)+2.;
    modPolar(p.xy,cuts);

    q.xy*=rot(T*.5-md);
    modPolar(q.xy,3.);
    
    float d = fractal(p,md);
    if(d<res.x) {res=vec2(d,1.); hit = p;}
    float fw = .4+.3*sin(T*.5);
    q -= vec3(.5,0,-(fw+travelSpeed));
    float b = box(q,vec3(.3334,.112,.01));
    if(b<res.x) {res=vec2(b,2.); hit = q;}
    
    return res;
}
  
vec3 normal(vec3 p, float t)
{   
    float e = .001*t;
    vec2 h =vec2(1,-1)*.5773;
    vec3 n = h.xyy * map(p+h.xyy*e).x+
             h.yyx * map(p+h.yyx*e).x+
             h.yxy * map(p+h.yxy*e).x+
             h.xxx * map(p+h.xxx*e).x;
    return normalize(n);
}


void main(void)
{
  
  travelSpeed = T*12.; 
  
  vec2 F = gl_FragCoord.xy;
  vec2 vv = F.xy/R.xy;
	vec2 uv = (2.*F-R.xy) / max(R.x,R.y);

  vec3 lp = vec3(0,0,-travelSpeed);
  vec3 ro = vec3(0,0,.65);
  vec3 pf = texture(texPreviousFrame,vv).rgb;
  float md = texture(texFFT, .05).x;
  vec3 fg = mix(vec3(.1,0,0),vec3(.8),md);
  ro += lp; 
    lp.xy += path(lp.z);
    ro.xy += path(ro.z);
    
    vec3 f = normalize(lp-ro),
         r = normalize(cross(vec3(0,1,0),f)),
         u = normalize(cross(f,r)),
         c = ro+f*.575,
         i = c+uv.x*r+uv.y*u,
        rd = i-ro;

    vec3 C = vec3(0), p = ro;
    float d = 0., m = 0.;
    
    for(int i=0;i<80;i++) {
        p = ro + rd * d;
        vec2 ray = map(p);
        if(ray.x<MIN_DIST*d||d>MAX_DIST) break;
        d += i<32? ray.x*.25: ray.x;
        m  = ray.y;
    } 
    
    hp = hit;
    
    if(d<MAX_DIST)
    {
        vec3 n = normal(p,d);
        float z = travelSpeed-8.;
        vec3 l = normalize(vec3(path(z)+15., z)-p);

        float diff = clamp(dot(n,l),0.,1.);
     
        vec3 h = vec3(.5);

        if(m==1.) h = mix(vec3(0,1,0),vec3(1,0,0),.5+.5*sin(p.z*.4));
        if(m==2.) {h = getTexture(texInerciaID,(hp.xy*vec2(-1.5,1.5))).rgb; C = h * diff;}
  
       
    }        

    C = mix(fg,C,  exp(-.00005*d*d*d));

	  out_color = vec4(pow(C, vec3(.4545)),1.0);
}