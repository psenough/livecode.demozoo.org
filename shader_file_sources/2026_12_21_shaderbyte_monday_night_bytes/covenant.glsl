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

#define PI 3.141592

float hash(vec2 uv)
{
  return fract(sin(dot(uv, vec2(123.4, 567.8))) * 1234.5678);
}

vec3 gear(vec2 suv, vec2 c, float nTeeth, float l1, float l2, float speed, vec3 color)
{
  vec2 uv = mod(suv - c + 0.5, 1) - 0.5;
  float angle = atan(uv.y, uv.x);
  float radius = length(uv);
  
  float th = sign(sin(angle * nTeeth + fGlobalTime * speed));
  float d = l1 + th * (l2 - l1);
  
  float tt = 0.05 + 0.4 * texture(texFFTSmoothed, 0.02).r;
  
  if (radius < tt)
    return vec3(0);
  if (radius < d)
    return color;
  
  return vec3(0);
}

void main(void)
{
	vec2 base_uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
	base_uv -= 0.5;
	base_uv /= vec2(v2Resolution.y / v2Resolution.x, 1);  
  
  base_uv *= 1;
  
  vec2 uv = base_uv;
  
  float d = length(uv);
  float base_ang = atan(uv.y, uv.x);
  float ang = base_ang;
  
  ang = mod(ang, PI / 3);
  
  uv.x = d * cos(ang);
  uv.y = d * sin(ang);
  
  uv = fract(uv);

  float spiral = step(1, ang + d + cos(fGlobalTime));  
  
  float r = smoothstep(-1.0, 0.25, sin(d * 32 + 8.50 * cos(fGlobalTime)));
  float g = smoothstep(-1.0, 0.25, sin(d * 32 + 4.75 * fGlobalTime));
  float b = smoothstep(-1.0, 0.25, sin(d * 32 + 6.25 * sin(fGlobalTime)));  
  
  vec3 color1 = vec3(r,g,b);
  
  vec3 color2 = gear(base_uv, vec2(-0.1, 0), 16, 0.2, 0.21, 4, vec3(1.0, 0.7, 0.4));
  color2 += gear(base_uv, vec2(0.3, 0), 16, 0.2, 0.21, -4, vec3(0.7, 1.0, 0.4));
  color2 += gear(base_uv, vec2(0.30, 0.4), 16, 0.2, 0.21, 4, vec3(1.0, 1.0, 0.4));
  color2 += gear(base_uv, vec2(-0.25, -0.37), 16, 0.2, 0.21, -4, vec3(0.2, 1.0, 0.8));
  
  float h = 0.7 + 0.3 * hash(uv);
  vec3 color = mix(color1, 1 - color1, 1 - color2) * h; 

	out_color = vec4(color, 1);
}