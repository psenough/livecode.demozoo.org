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
uniform sampler2D texTex5;
uniform sampler2D texTex6;
uniform sampler2D texTex7;
uniform sampler2D texTex8;
uniform float fMidiKnob;
uniform sampler2D texInerciaBW;

in vec2 out_texcoord;
layout(location = 0) out vec4 out_color; // out_color must be written in order to see anything

mat2 rot(float a) {return mat2( cos(a), -sin(a), sin(a), cos(a) ) ;}

// Hash function from - https://suricrasia.online/blog/shader-functions/
#define FK(k) floatBitsToInt(cos(k))^floatBitsToInt(k)
float hash(vec2 p) {
  int x = FK(p.x); int y = FK(p.y);
  return float((x-y*y)*(x*x+y)-x)/2.14e9;
}

float beat(float a) {
  float bpm = 124.;
  float one_bpm = 60. / bpm;
  return fract(fGlobalTime/(one_bpm*a));
}

// Box function from https://iquilezles.org/articles/distfunctions2d/
float sdBox( in vec2 p, in vec2 b )
{
    vec2 d = abs(p)-b;
    return length(max(d,0.0)) + min(max(d.x,d.y),0.0);
}

vec4 plas( vec2 v, float time )
{
	float c = 0.5 + sin( v.x * 10.0 ) + cos( sin( time + v.y ) * 20.0 );
	return vec4( sin(c * 0.2 + cos(time)), c * 0.15, cos( c * 0.1 + time / .4 ) * .25, 1.0 );
}

void main(void)
{
	vec2 uv = out_texcoord;
	uv -= 0.5;
	uv /= vec2(v2Resolution.y / v2Resolution.x, 1);
  

	vec3 col = vec3(0);
  
  
  if(beat(0.5) < 0.5) {
        uv.y *= 1.5;
        }
        
        if(beat(0.5) < 0.5) {
        uv *= rot(0.9);
        }
  
  vec2 uvb = uv;
  vec2 uva = uv;
  
        
  
        
  if(beat(8) < 0.5) {
    uva *= sin(uv);
    }
    
    if(beat(4) < 0.5) {
      uva = abs(uva);
      }
      
      
  
  uva *= rot(beat(4));
  int steps = 8;
      
  vec2 id = steps + floor(uva*steps);
  
  for(int i = 6; i < steps + 6; i++) {
   if(id.y < i) {
    uva.x += sin(fGlobalTime * 0.1);
  
  } else {
    uva.x -= sin(fGlobalTime * 0.1 ) ;
    }
  }
  
  

  vec3 ass = vec3(step(fract(uva.x * steps), 0.5));;
  col = ass;
  
  
  if(beat(4) < 0.5) {
    col *= vec3(0.2,0.1,beat(2));
   } else {
     col /= vec3(0.8,beat(4),0.1);
     }
   
   
  
     
     
     
  float mixv = 0.5;
   
   if(beat(2) < 0.5 ){
     mixv = abs(uva.x);
     }
     
     if(beat(8) < 0.5) {
       mixv = texture(texPreviousFrame, uva).x * 0.9;
       }
       
       
   
   
   
     
     
  vec4 final = mix(vec4(col, 1.0), texture(texPreviousFrame, uv), mixv);
     
       
         vec2 tuv = vec2(out_texcoord.x,-out_texcoord.y);
       
        if(beat(2) < 0.5) {
          tuv -= 0.2;
          tuv *= rot(0.5);
          }
       
         tuv.x += fGlobalTime * 0.75;
         tuv.x = fract(tuv.x * 0.6);
          vec4 ass1 = 1-step(texture(texInerciaBW, tuv * 1.0), vec4(0.9));
         final = max(final, ass1);
       
     
   float b = step(length(uvb) - beat(2), 0.1);
       b += hash(uva) * 0.76;
     final *= b;
       
       if(beat(2) < 0.5) {
         uv = fract(uv * 5);
          float abb = step(sdBox(uv, vec2(0.2)), 0.001);
       
         uv *= rot(beat(0.5));
         if(beat(1) < 0.5) {
           final.x /= abb;
           } else {
             final.x = abb;
             }
         
         }
         
         if(beat(2) < 0.5) {
           final *= ass1;
           }
           

         
       
     
	out_color = vec4(final);
}