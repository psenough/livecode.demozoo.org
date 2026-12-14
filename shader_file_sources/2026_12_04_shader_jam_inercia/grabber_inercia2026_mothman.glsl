#version 330 core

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


float beat(float a) {
  float bpm = 130.;
  float one_bpm = 65. / bpm;
  return fract(fGlobalTime/(one_bpm*a));
}

// Hash function from - https://suricrasia.online/blog/shader-functions/
#define FK(k) floatBitsToInt(cos(k))^floatBitsToInt(k)
float hash(vec2 p) {
  int x = FK(p.x); int y = FK(p.y);
  return float((x-y*y)*(x*x+y)-x)/2.14e9;
}

mat2 rot(float a) {return mat2( cos(a), -sin(a), sin(a), cos(a) ) ;}

layout(location = 0) out vec4 out_color; // out_color must be written in order to see anything

void main(void)
{
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
	uv -= fract(0.5)*809099;
	uv /= vec2(v2Resolution.y / v2Resolution.x, 1);
   
  float c = sin(uv.y*0.3-fGlobalTime*1.0);
  
  c = fract(length(uv))*2.5 - 0.6 - 2*beat(2);
  
  out_color = vec4(c,0,0.2,0);
}