#version 410 core

uniform float fGlobalTime; // in seconds
uniform vec2 v2Resolution; // viewport resolution (in pixels)
uniform float fFrameTime; // duration of the last frame, in seconds

uniform sampler1D texFFT; // towards 0.0 is bass / lower freq, towards 1.0 is higher / treble freq
uniform sampler1D texFFTSmoothed; // this one has longer falloff and less harsh transients
uniform sampler1D texFFTIntegrated; // this is continually increasing
uniform sampler2D texPreviousFrame; // screenshot of the previous frame

uniform sampler2D texInercia2026;
uniform sampler2D texInerciaBW;

in vec2 out_texcoord;
layout(location = 0) out vec4 out_color; // out_color must be written in order to see anything

#define PI 3.14159

mat2 rot(float a) {return mat2( cos(a), -sin(a), sin(a), cos(a) ) ;}

float beat(float a) {
  float bpm = 130.;
  float one_bpm = 60. / bpm;
  return fract(fGlobalTime/(one_bpm*a));
}

float sdCircle(vec2 c, float r) {
  return length(c) - r;
}

vec3 palette( in float t, in vec3 a, in vec3 b, in vec3 c, in vec3 d )
{
    return a + b*cos( 6.283185*(c*t+d) );
}

vec3 palette1(float t) {
  return palette(t, vec3(0.5, 0.5, 0.5), vec3(0.5, 0.5, 0.5), vec3(2.0, 1.0, 0.0), vec3(0.50, 0.20, 0.25));
}

void main(void)
{
  float size = 16;
  
	vec2 uv = out_texcoord;
  uv -= 0.5;
	uv /= vec2(v2Resolution.y / v2Resolution.x, 1);
  
  vec2 id_vec = floor(uv * size);
  vec2 uv2 = fract(uv * size) - 0.5;
  
  float id = id_vec.y * size + id_vec.x;
  
  float circle = 0.0;
  
  vec2 uv0 = uv * rot(fGlobalTime);
  
  float d = texture(texFFTSmoothed, abs(uv0.x * uv0.y)).r * 0.2;
  
  vec2 uv3 = uv * rot(fGlobalTime * 2);
	if (uv.x < 0 && uv.y > 0) {
    circle = sdCircle(uv2, 0.4 * (sin((-uv3.y + fGlobalTime * 0.5) * 10.0) + 1.0));
  } else if (uv.x >= 0 && uv.y > 0.0) {
    circle = sdCircle(uv2, 0.4 * (sin((uv3.x + fGlobalTime * 0.5) * 10.0) + 1.0));
  } else if (uv.x < 0 && uv.y <= 0.0) {
    circle = sdCircle(uv2, 0.4 * (sin((-uv3.x + fGlobalTime * 0.5) * 10.0) + 1.0));
  } else if (uv.x >= 0 && uv.y <= 0.0) {
    circle = sdCircle(uv2, 0.4 * (sin((uv3.y + fGlobalTime * 0.5) * 10.0) + 1.0));
  }
  float beat_circ = sdCircle(uv, 0.1 * beat(1) + 0.3 + d * 5);
  
  float beat_circ2 = sdCircle(uv, 0.1 * beat(1) + 0.2 + d * 5);
  
  float beat_circ3 = sdCircle(uv, 0.1 * beat(1) + 0.1 + d * 5);
  
  vec3 color = palette1(uv3.x);
  
  vec2 uvinercia = (uv + 0.5) / 0.5 - 0.5;
  uvinercia.y = clamp(-uvinercia.y, -1, 0);
  uvinercia.x = clamp(uvinercia.x, 0, 1);
  
  vec4 inercialogo = texture(texInercia2026, uvinercia);
   
	out_color = vec4(color, 1.0) * smoothstep(circle, 0.0, 0.1);
  
  out_color -= smoothstep(0.1, 0.0, beat_circ);
  
  out_color = clamp(out_color, 0, 1);
  
  out_color += vec4(0.0, 1-length(uv) + 0.2, 0.0, 1.0) * step(beat_circ, 0.0);
  
  out_color += vec4(1-length(uv) + 0.2, 0.0, 0.0, 1.0) * step(beat_circ2, 0.0);
  out_color += vec4(-(1-length(uv) + 0.2), 0.0, 1-length(uv) - 0.1, 1.0) * step(beat_circ3, 0.0);
  /*
  if (inercialogo.a > 0.0 && uvinercia.y > -1 && uvinercia.y < 0 && uvinercia.x> 0 && uvinercia.x< 1) {
    out_color = inercialogo;
  }
  */
  
  
}