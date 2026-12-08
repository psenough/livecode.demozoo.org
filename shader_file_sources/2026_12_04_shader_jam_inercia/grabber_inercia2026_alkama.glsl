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

float bpm = 128;
const float pi = acos(-1.0);
float ttt = mod(fGlobalTime*bpm/60, pi*100.);
float tt = fract(ttt*.25) > .5 ? ttt * .2 : ttt;
float it=floor(tt);
float ft=fract(tt);
float t=it+ft;

layout(location = 0) out vec4 out_color; // out_color must be written in order to see anything

#define sat(a) clamp(a, 0., 1.)

mat2 rot(float a) { float c=cos(a),s=sin(a); return mat2(c,s,-s,c); }
float sphere(vec3 p, float r) { return length(p)-r; }
float torus(vec3 p, vec2 c) { vec2 q = vec2(length(p.xz)-c.x, p.y); return length(q)-c.y; }
float box(vec3 p, vec3 s) { vec3 b=abs(p)-s; return max(max(b.x,b.y),b.z); }

float scene(vec3 p) {
	vec3 psb = p+vec3(0,-1,0)+3*vec3(sin(t+sin(t)), 0, cos(t));
  float s = sphere(psb-vec3(0,.5,0), .75+.4*sin(t));
  float b = 10000;
  vec3 pp = psb-vec3(0,.5,0);
  for(float i=0; i<8+5*sin(t*.25); i++) {
    pp.xz *= rot(.3*t+i*.8);
    pp.yz *= rot(.3*t+i*.4);
    pp = abs(pp);
    pp -= .1;
    
    b = min(b, box(pp, vec3(.1,.005,9.)));
  }
	float sb = min(s,b);
	
  float yi = .7+.3*sin(t*5);
  float pl = p.y +
  .05 * yi * texture(texNoise, sin(t*.08)+p.xz*.5).r +
  .5  * yi * texture(texNoise, sin(-t*.04)+p.xz*.15).r +
  2.  * yi * texture(texNoise, t*.02+p.xz*.05).r;
  return min(sb,pl);
}

vec3 march(in vec3 ro, in vec3 rd, in float maxd, in float tresh, in int it) {
  float d = 0;
  vec3 p = ro;
  int i=0;
  for(i=0; i<it; i++) {
    float h = scene(p)*.6;
    if(abs(h)<tresh) return vec3(d,i,1);
    if(d>maxd) return vec3(d,i,0);
    d+=h;
    p+=rd*h;
  }
  return vec3(d, i, 0);
}

vec3 normal(vec3 p) {
  vec2 e=vec2(.31,0);
  return normalize(scene(p)-vec3(scene(p-e.xyy),scene(p-e.yxy),scene(p-e.yyx)));
}

vec3 getcam(vec2 uv, vec3 o, vec3 tg, float z) {
  vec3 f = normalize(tg-o);
  vec3 s = normalize(cross(vec3(.125*sin(t),1,0), f));
  vec3 u = normalize(cross(f,s));
  return normalize(f*z+uv.x*s+uv.y*u);
}

void main(void)
{
  vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
  uv -= 0.5;
  uv /= vec2(v2Resolution.y / v2Resolution.x, 1);
	
	float tt = .501+.499*sin(t*.5);

  vec3 col = vec3(0);
  vec3 eye = vec3(0,1.5+cos(t),-2);
  eye.xz += 6*vec2(sin(t*.05), cos(t*.05));
  vec3 target = vec3(sin(t+sin(t)), .5+.5*sin(t*2), cos(t));
  vec3 dir = getcam(uv,eye,target,.4+.25*sin(t));
  
  vec3 lp = 3*vec3(1,2,2);
  
  float coeff = (2+sin(t*4));
  vec3 colortint = vec3(.8, .7, 1.);
  vec3 m = march(eye, dir, 100., .001, 400);
  if(m.z == 1) {
    vec3 p = eye+dir*m.x;
    vec3 n = normal(p);
    vec3 ld = normalize(lp-p);
    float diff = sat(max(0, dot(n,ld)));
    float spec = sat(pow(max(0, dot(dir,reflect(ld,n))), 100.));
    float fres = sat(pow(max(0, 1.-dot(-dir,n)), 2.));
    col = sat(vec3(diff+spec)*fres*cos(dir*2)*coeff*colortint);
  } else {
    col = cos(dir*1.1)*colortint*smoothstep(0.,.01,dir.y);
  }
  col += pow(m.y/50., 2.)*cos(-dir*1.4)*coeff*colortint;
  col = sat(col);

  out_color = vec4(col, 1);
}