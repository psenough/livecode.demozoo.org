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

layout(r32ui) uniform coherent uimage2D[3] computeTex;
layout(r32ui) uniform coherent uimage2D[3] computeTexBack;

layout(location = 0) out vec4 out_color; // out_color must be written in order to see anything

const float EPS = .001;
const float PI = acos(-1);
float t = fGlobalTime;

mat2 rotation(float a) {
  float s = sin(a), c = cos(a);
  return mat2(c, -s, s, c);
}

float cucube(vec3 p, float s, float e) {
  p = abs(p) - s;
  vec3 q = abs(p + e) - e;
  return min(min(
    length(max(vec3(p.x, q.y, q.z), 0)) + min(max(p.x, max(q.y, q.z)), 0),
    length(max(vec3(q.x, p.y, q.z), 0)) + min(max(q.x, max(p.y, q.z)), 0)),
    length(max(vec3(q.x, q.y, p.z), 0)) + min(max(q.x, max(q.y, p.z)), 0));
}
float man(vec3 p){
  p=abs(p);
  return p.x+p.y+p.z;
  
  
}

float map(vec3 p) {
  
  p.z+=t*2.;
  
  float k =3.;
  float id = floor(p.z/k);
  p.xy*=rotation(id);
  p= mod(p,k)-.5*k;
  vec3 op = p;
  
  float fr = 2.,amp=0.3;
  for(int i =0;i<4; i++){
    p+=cos(p.yzx*fr+t)*amp;
    fr*=2.;amp*=0.5;
    
  }
  
  
  for(int i =0; i<3; i++){
  p.xy *= rotation(t);
  p.xz *= rotation(t);
  p.yz *= rotation(t);
   p= abs(p)-0.1;
  }
  float cc1 = cucube(p, .2, .01);
  
  
  
  p = op;
  p.xy *= rotation(-2 * t);
  p.xz *= rotation(-2 * t);
  p.yz *= rotation(-2 * t);
  float cc2 = cucube(p, mix(.2, .6, sin(t) * .5 + .5), .015);
 
  
  return abs(min(cc1, cc2))*0.2+0.001;
}

vec3 acc;
#define pal(t) (0.5+0.5*cos(t+vec3(1,3,5)))

float march(vec2 uv, vec3 ro, vec3 rd) {
  vec3 p = ro;
  float td = 0;
  acc = vec3(0);
  for (int i = 0; i < 64; i++) {
    rd+=cos(p.yzx+t)*0.01;
    
    rd= normalize(rd);
    float d = map(p);
    if (d < EPS)
      return td;
    acc += pal(float(i)*0.2+t) /(d+0.02);
    p += d * rd;
    td += d;
  }
  
  return -1;
}

vec3 render(vec2 uv) {
  vec3 c = vec3(0);
  vec3 ro = vec3(0, 0, -3);
  vec3 rd = normalize(vec3(uv, 1));
  float td = march(uv, ro, rd);
  if (td > 0) {
    vec3 p = ro + td * rd;
    c = vec3(1);
  }
  return tanh(0.002*acc);
}

void main(void)
{
	vec2 uv = (gl_FragCoord.xy - .5 * v2Resolution.xy) / v2Resolution.y;
  
  
  vec3 c = render(uv);
  float lum = dot(c, vec3(0.2,0.7,0.07));
  c= mix(vec3(lum),c,2.);
	out_color = vec4(c, 1);
}