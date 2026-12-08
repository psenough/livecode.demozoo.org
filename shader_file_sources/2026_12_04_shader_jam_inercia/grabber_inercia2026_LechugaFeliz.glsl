#version 420 core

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
uniform sampler2D texTex5;
uniform sampler2D texTex6;
uniform sampler2D texTex7;

layout(r32ui) uniform coherent uimage2D[3] computeTex;
layout(r32ui) uniform coherent uimage2D[3] computeTexBack;

layout(location = 0) out vec4 out_color; // out_color must be written in order to see anything

float t = mod(fGlobalTime, 100.);
#define rot(a) mat2(cos(a),sin(a),-sin(a),cos(a))
float bx(vec3 p, vec3 s){
  p = abs(p)-s;
  return max(max(p.x,p.y),p.z);
}

float cc(float tt){
  return mix(floor(t), floor(t+1), smoothstep(0., 1., pow(fract(t), 20.)));
}

float smin(float a, float b, float k){
  float h = max(0., k-abs(a-b))/k;
  return min(a,b) - h*h*k*.25;
}

vec3 COL_1 = vec3(0.55,0.213,0.8);
vec3 COL_2 = vec3(0.1, 0.1, 0.35);

float isBx = 0.;
float tx = t;
float c1, c2;

float m(vec3 p){
  c1 = c2 = 0;
  p.xy *= rot(p.z*sin(t*.123)*.25-.25);
  
  vec3 ps = p+vec3(0., 0., 7.);
  float tl = 7.;
  ps.xy *= rot(t*.3245123+ps.z);
  float t2 = cc(t);
  for(float i = 0.; i++ < 2.;){
    ps = abs(ps)-.086;
    ps.xy *= rot(sin(t2*.475465)*tl-tl);ps.zy *= rot(cos(t2*.007243543)*tl-tl);ps.zx *= rot(-sin(t2*.012312)*tl-tl);
    ps.x = abs(ps.x)-.0523;
    ps.y = abs(ps.y)-.0234;
    ps.z += sin(ps.x*.6181+t)*.0125-.0125;
  }
  
  float d1 = length(ps)-.06189-sin(mod(t*12.,6.))*.07125-.07125;
  c1 += 1./(1.+d1*d1);
  p.z += t*2.7;
  float w = pow(1.-smoothstep(-1.0, 1.0, d1), 2.) * 2.;
  
  
  vec3 sr = vec3(3.);
  vec3 pr = p+vec3(0., 1.5, 0.);
  pr = (fract(pr/sr-.5)-.5)*sr;
  
  vec3 bs = vec3(1.);
  
  float d2 = bx(pr, bs);
  c2 += 1./(1.+d2*d2);
  isBx = d2;
  
  float d3 = length(p.xy)-1.;
  
  return smin(d1,(d2 + w),.65);
}

vec3 nm(vec3 p){
  vec2 e = vec2(0.1, 0.);
  
  return normalize(m(p)-vec3(m(p-e.xyy), m(p-e.yxy), m(p-e.yyx)));
}

vec4 plas( vec2 v, float time )
{
	float c = 0.5 + sin( v.x * 10.0 ) + cos( sin( time + v.y ) * 20.0 );
	return vec4( sin(c * 0.2 + cos(time)), c * 0.15, cos( c * 0.1 + time / .4 ) * .25, 1.0 );
}
void main(void)
{
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
	uv -= 0.5;
	uv /= vec2(v2Resolution.y / v2Resolution.x, 1);
  uv *= rot(sin(t)*.324-.324);
  vec3 tg = vec3(1.);
  
  vec3 s = vec3(0.01, 0.01, -10.);
  
  vec3 p = s;
  
  
  vec3 cz = normalize(tg-s);
  vec3 cy = normalize(cross(cz, vec3(0., -1, 0.)));
  vec3 cx = normalize(cross(cz,cy));
  
  
  
  vec3 r = mat3(cx,cy,cz)*normalize(vec3(uv, .75+fract(sin(cc(t*.2134)))));
  vec3 co = vec3(0.1);
  float i = 0.;
	for(i; i++ < 100.;){
    float d = m(p)*.76;
    if(d < 0.0001) {
      if(isBx > 0.){
        r = reflect(r, nm(p));
        p-=.079125;
      }
      else break;
    }
    
    p+=d*r;
  }
  co = 1-vec3(pow(i/100.,2.));
  co = mix(co, c1 * COL_1, -p.z);
  co = mix(co, c2 * COL_2, -p.z*.1);
  co *= 1-length(p-s)/12.;
	out_color = vec4(co,1.);
}