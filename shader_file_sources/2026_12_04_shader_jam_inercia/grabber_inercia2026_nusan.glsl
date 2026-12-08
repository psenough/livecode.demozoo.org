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

#define time fGlobalTime
vec2 res = v2Resolution;

float fft(float f) {
  return texture(texFFTSmoothed, 0.01+fract(f)*0.1).x;
}

vec4 tex(vec2 uv) {
  vec2 tuv = uv * vec2(1,1);
  tuv.y=1-tuv.y;
  vec4 tt=texture(texInercia2026, tuv + vec2(0.5,0));
  float m=step(0.7,tt.y*tt.w);
  if (abs(1.0-tuv.x)>0.5) {
    m=0;
  }
  return vec4(tt.xyz*tt.w, m);
}

void add(vec2 uv, vec3 c) {
  uv=uv*res.y+res*0.5;
  c*=10000;
  imageAtomicAdd(computeTex[0], ivec2(uv), int(c.x));
  imageAtomicAdd(computeTex[1], ivec2(uv), int(c.y));
  imageAtomicAdd(computeTex[2], ivec2(uv), int(c.z));
}

vec3 read(vec2 uv) {
  vec3 c;
  c.x = imageLoad(computeTexBack[0], ivec2(uv)).x;
  c.y = imageLoad(computeTexBack[1], ivec2(uv)).x;
  c.z = imageLoad(computeTexBack[2], ivec2(uv)).x;
  return c/10000;
}

float texd(vec2 uv) {
  uv=uv*res.y+res*0.5;
  return read(uv).y;
}

mat2 rot(float a) {
  float ca=cos(a);
  float sa=sin(a);
  return mat2(ca,sa,-sa,ca);
}

float box(vec3 p, vec3 s) {
  p=abs(p)-s;
  return max(p.x, max(p.y,p.z));
}

float inertia(vec3 p, float s) {
  
  p *= s;
  
  p.x-=0.2;
  p.y-=0.2;
  
  float d=1000.0;
  float iner=texd(p.xy*0.6+vec2(0.15,0.));
  
  d=iner*2.0/res.y;
  d=max(d, box(p+vec3(0,0.2,0), vec3(1.0,0.4,0.1)));
  
  return d/s;  
}

float rnd(float t) {
  return fract(sin(t*762.374)*623.833);
}

float curve(float t, float d) {
  t/=d;
  return mix(floor(t)+rnd(floor(t)), floor(t)+1+rnd(floor(t)+1), pow(smoothstep(0,1,fract(t)),10))*d;
}

float curve2(float t, float d) {
  t/=d;
  return mix(rnd(floor(t)), rnd(floor(t)+1), pow(smoothstep(0,1,fract(t)),10));
}

vec3 diff=vec3(0);
float map(vec3 p) {
  
  p.xz *= rot(curve(time,0.3)*1.3+0.5);
  p.yz *= rot(sin(curve(time,0.4))*0.4);
  
  
  vec3 bp=p;
  
  float d=inertia(p, 0.6 + fft(0.1)*10.0);

  float d2 = length(bp)-0.8;
  d2 = max(d2, 0.5-length(bp.xy));
  d2 = max(d2, 0.5-length(bp.xz));
  d2 = max(d2, 0.5-length(bp.zy));
  d=min(d, d2);

  diff += vec3(1,0.1,0.1) * 0.01/(0.01+abs(d));
  
  for (int i=0; i<3; ++i) {
    p.yz *= rot(curve(time, 0.3+i*0.1)*0.4);
    p.xz *= rot(time*0.1);    
    p.xz = abs(p.xz) - sin(time*vec2(0.5,0.6)) - 2.0;
  }
  
  p=abs(p)-1;
  float ss=0.01;
  float d3 = length(p.xz) - ss;
  d3 = min(d3,length(p.xy) - ss);
  d3 = min(d3,length(p.zy) - ss);
  d3 = max(d3, 3-length(bp));
  
  diff += vec3(0.4,0.3,1.0) * 0.01/(0.01+abs(d3));
  
  d=min(d,d3);
  
  return d;
}

void main(void)
{
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
	uv -= 0.5;
	uv /= vec2(v2Resolution.y / v2Resolution.x, 1);

	
  
  vec4 vv = tex(gl_FragCoord.xy / v2Resolution.y);
  float dd=10000;
  int count=200;
  for(int i=-count; i<count; ++i) {
    
    if (tex((gl_FragCoord.xy+vec2(0,1)*i) / v2Resolution.y).w>0.5) {
      dd=min(dd, abs(i));
    }
  }
    
  float dd2 = 10000;
  for(int i=-count; i<count; ++i) {
    vec3 v=read(gl_FragCoord.xy+vec2(1,0)*i);
    float d=sqrt(v.x*v.x+i*i);
    dd2=min(dd2,d);
  }
  
  add(uv, vec3(dd, dd2, 0));
  
  vec3 col=vec3(0);
  
  vec3 s=vec3(0,0,-2.5+sin(time*0.3)*0.6);
  vec3 r=normalize(vec3(uv, 1));
  
  float outside=1;
  vec3 p=s;
  
  for(int i=0; i<100; i++) {
    float d=abs(map(p));
    if(d<0.001) {
      outside=0;
      break;
    }
    if(d>100.0) break;
    p+=r*d;
    
  }
  
  vec2 uv2 = gl_FragCoord.xy/res.xy;
  float s2 = 20 + curve2(time, 0.2)*40;
  uv2=floor(uv2*s2)/s2;
  uv2=(uv2-0.5)*0.96+0.5;
  vec3 prev=texture(texPreviousFrame, uv2).xyz;
  
  
  if (outside>0.5) {
    col += diff;
    col = max(col, prev*0.9);
    //col.x += dd2*fft(0.1)/1.0;
  } else {
    
    vec2 off=vec2(0.01,0);
    vec3 n=normalize(map(p)-vec3(map(p-off.xyy), map(p-off.yxy), map(p-off.yyx)));
    //col += diff*map(p-r);
    vec3 l=vec3(1,3,-2);
    vec3 h=normalize(l-r);
    float lum=max(0,dot(n,l));
    float spec=max(0,dot(n,h));
    col += lum * (vec3(0.5,0.4,1) * 0.5 + pow(spec, 10) + pow(spec, 100));
    col += 0.2;
    col += pow(1-abs(dot(n,r)),3);
  }
  
  col = tanh(col);
  
  
  
	out_color = vec4(col, 1);
}