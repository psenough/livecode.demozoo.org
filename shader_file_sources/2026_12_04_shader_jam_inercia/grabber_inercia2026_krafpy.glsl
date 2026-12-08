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

vec4 getTexture(sampler2D sampler, vec2 uv){
     vec2 size = textureSize(sampler,0);
     float ratio = size.x/size.y;
     return texture(sampler,uv*vec2(1.,-1.*ratio)-.5);
}

void main(void)
{
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
	uv -= 0.5;
	uv /= vec2(v2Resolution.y / v2Resolution.x, 1);
  
  vec3 col = vec3(0);
  
  float res[] = {100, 500, 1000};
  float scales[] = {3.0, 2.0, 1.0};
  for(int k = 0; k < 3; k++) {
    float q = fGlobalTime*2. + k*48457.378;
    vec2 off = vec2(sin(q), cos(q));
    float z = texture(texFFTSmoothed, 0.01).x*1;
    off *= smoothstep(0.0, 0.1, z)*smoothstep(0.2, 0.1, z)*0.1*(k+1);
    float resol = res[k];
    uv = floor((uv-off)*resol)/resol;
    
    float r1 = texture(texFFTSmoothed, 0.05).x;
    float r2 = r1 + texture(texFFTSmoothed, 0.2).x*2;
    float r3 = r2 + texture(texFFTSmoothed, 0.5).x*3;
    
    float freqs[] = {0.05, 0.2, 0.3, 0.4};
    vec3 cols[] = {vec3(0.5,0.7,0.9), vec3(0.8,0.2,0.3), vec3(0.5,0.5,0.6), vec3(0.2,0.8,1)};
    float r = length(uv)/scales[k];
    int im = int(floor(r/0.1));
    int i = im % 4;
    float w = exp(texture(texFFTSmoothed, freqs[i]).x*2)-1;
    float s = 0.1;
    w = clamp(w, 0.01, s*0.95);
    float f1 = smoothstep(w, w-0.01, abs(mod(r, s)-0.5*s));
    vec3 colk = f1*cols[i];
    float it = texture(texFFTIntegrated, freqs[i]).x;
    float t = sign(sin(float((im+k)*5450+7452)))*(0.5*fGlobalTime + 3*it);
    vec2 p = vec2(cos(t), sin(t));
    float f2 = smoothstep(0.5, 0.7, abs(dot(normalize(uv), p)));
    colk *= f2;
    col = mix(col, colk, 0.5);
  }
  
  col = col;
  
	out_color = vec4(col, 1);
}