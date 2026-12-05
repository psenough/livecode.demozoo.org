#version 330 core

// Windows VISTA :tm: OP!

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


layout(location = 0) out vec4 out_color;

float rnd(vec2 uv)
{
  return fract(sin(dot(uv, vec2(12.9898,78.233))) * 43758.5453);
}

float beat(float a) {
  float bpm = 137;
  float one_bpm = 60 / bpm;
  return fract(fGlobalTime / (one_bpm * a));
}

vec3 draw_circle(float time, float x)
{
  vec2 uv = gl_FragCoord.xy / v2Resolution.xy;
  // (0..1) -> (0..2) -> (-1, 0)
  uv = uv * 2.0 - 1.0;
  uv.x = uv.x * (v2Resolution.x / v2Resolution.y);
  
  vec3 g1 = vec3(1.0, 0.0, 0.0);
  vec3 g2 = vec3(0.5, 1.0, 0.5);
  float gradient = mix(uv.x * 3.0, uv.y * -x, 0.9);
  vec3 background = vec3(0.0, 0.0, 0.0);

  float d = length(vec2(x+uv.x - x*sin(time) - 2, sin(uv.y+time*2*x)));
  d *= sin(d)*3;
  
  return d <= 0.2 ? mix(g1, g2, rnd(uv) * gradient) : background;
}

vec3 draw_rect(vec2 uv, vec4 bounds, vec3 color)
{
  vec3 u = uv.x >= bounds.x && uv.x <= bounds.y ? color : vec3(0);
  vec3 v = uv.y >= bounds.z && uv.y <= bounds.w ? color : vec3(0);
  return u*v;
}


vec3 draw_tunnel(float time)
{
  vec2 uv = gl_FragCoord.xy / v2Resolution.xy;
  // (0..1) -> (0..2) -> (-1, 0)
  uv = uv * 2.0 - 1.0;
  uv.x = uv.x * (v2Resolution.x / v2Resolution.y);
  
  float d = length(max(abs(uv) - 0.05, 0.001));
  
  vec4 tex = texture(texNoise, uv);
  
  return vec3(0.5 * tex.x*1 * time, 0.1 * time, fract(d * 15.0 * beat(1)) / 4);
}

vec3 draw_wave(float time)
{
  if (cos(fGlobalTime) < 1.0) return vec3(0);
  //vec2 uv = gl_FragCoord.xy / v2Resolution.xy;
  //return vec3(sin(uv.x), sin(uv.y), 0);
  return vec3(0);
}

void main(void)
{
  float cycle = abs(sin(fGlobalTime));

	vec2 uv = gl_FragCoord.xy / v2Resolution.xy;
  
  vec3 circles = vec3(0);
  for (float x = 1; x < 7; ++x) {
    circles += draw_circle(cycle, x);
  }
  
  float r3 = step(cos(fGlobalTime), 0.5);
  
  vec3 result = vec3(0);
  for (float x = 0; x < 1; x += (r3 < 0.9 ? 0.1 : 0.15)) {
    result += draw_rect(uv, vec4(x, x+0.2, 1.5*cycle, 1.0), vec3(x, 0.2, 0.3));
    result.x *= cycle*2;
  }
  
  result += (r3 < 1.0 ? circles : vec3(0)) * cycle;
  result += draw_tunnel(cycle);
  result += draw_wave(cycle);
  
  
	out_color = vec4(result, 1.0);
}