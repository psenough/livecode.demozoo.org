#version 420 core

uniform float fGlobalTime; // in seconds
uniform vec2 v2Resolution; // viewport resolution (in pixels)
uniform float fFrameTime; // duration of the last frame, in seconds

uniform sampler1D texFFT; // towards 0.0 is bass / lower freq, towards 1.0 is higher / treble freq
uniform sampler1D texFFTSmoothed; // this one has longer falloff and less harsh transients
uniform sampler1D texFFTIntegrated; // this is continually increasing
uniform sampler2D texPreviousFrame; // screenshot of the previous frame
uniform sampler2D texChecker;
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

#define T  fGlobalTime



vec3 tex(vec3 p, float f, vec2 d,vec3 rd){
  vec3 skya=vec3(0.7,0.9,1.0);
  vec3 skyb=vec3(0.1,0.6,1.0);
  vec3 sky=mix(skya,skyb,pow(clamp(rd.y,0.0,1.0),0.6));
  
  vec3 sund=normalize(vec3(1.0));
  
  sky+=pow(max(dot(sund,rd),0.0),4.0)*2.0;
  
  vec3 c=vec3(0.0);
  if (d.x<0.5){
    c=vec3(sky);
  } else
  if (d.x<1.5){
    vec2 ts=textureSize(texInerciaID,0);
    c=vec3(texture(texInerciaID,vec2(p.x,1.0-p.z*ts.x/ts.y-T*2.0)));
  } else
  
  if (d.x<2.5){  
    c=texture(texNoise,
        vec2(
            dot(texture(texNoise,p.xy),texture(texNoise,p.xz)),
            dot(texture(texNoise,p.xy),texture(texNoise,p.xz))
         )).xyz;
  
  
  }
  
  c=mix(sky,c,1.0-clamp(f*f*0.01,0.0,1.0));
  return c;
  
}

vec2 union(vec2 a,vec2 b){
  if (a.y<b.y) return a; else return b;
}

vec2 sdf(vec3 p){
  vec2 f=vec2(1.0,p.y+0.5+sin(length(p.xz)*4.0-T*4.0)*0.1);
  vec2 o=vec2(2.0,length(
    vec3(
      sin(length(p.xz)+sin(p.x-T*3.0)),
      p.y,
      sin(length(p.xz)+cos(p.z-T*3.0))
      )/4.0
     )-0.25);
  
  return union(f,o);
}


vec3 normal(vec3 p){
   vec3 f=vec3(0.0,0.01,0.0);
   return normalize(vec3(
          sdf(p+f.yxx).y-sdf(p-f.yxx).y,
          sdf(p+f.xyx).y-sdf(p-f.xyx).y,
          sdf(p+f.xxy).y-sdf(p-f.xxy).y));
}

void main(void)
{
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
	uv -= 0.5;
	uv /= vec2(v2Resolution.y / v2Resolution.x, 1);

	vec3 ro=vec3(sin(T*0.2)*4.0,cos(T*0.5)*0.5+1.0,cos(T*0.5)*4.0)+0.5;
  vec3 rt=vec3(0.0,0.0,0.0);
  vec3 cz=normalize(rt-ro);
  
  vec3 cx=normalize(cross(vec3(0.0,1.0,0.0),cz));
  vec3 cy=normalize(cross(cz,cx));
  
  vec3 rd=cz+cx*uv.x+cy*uv.y;
  
  float f=0.0;
  vec2 d=vec2(0.0);
  vec3 p=vec3(0.0);
  for(int i=0;i<256;i++){
    p=ro+rd*f;
    d=sdf(p);
    f+=d.y;
    if (f>100.0) {
      d.x=0.0;
      break;
    }
    if (d.y<0.001){
      break; 
    }
  }
  
 
  vec3 c=tex(p,f,d,rd);
 

  if (d.x>1.5) {
    
    vec3 n=normal(p);
    vec3 ro=p;
    vec3 rd=reflect(rd,n);
    float f=0.1;
    vec2 d=vec2(0.0);
    vec3 p=vec3(0.0);
    for(int i=0;i<256;i++){
      p=ro+rd*f;
      d=sdf(p);
      f+=d.y;
      if (f>100.0) {
        d.x=0.0;
        break;
      }
      if (d.y<0.001){
        break; 
      }
    }
    c=mix(c,tex(p,f*4.0,d,rd),0.4);
  }
  
	out_color = vec4(c,1.0);
}