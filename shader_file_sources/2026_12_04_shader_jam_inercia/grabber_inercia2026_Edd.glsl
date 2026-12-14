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


mat2 rotate2d(float _angle)
{
    return mat2(cos(_angle),-sin(_angle),
                sin(_angle),cos(_angle));
}
float SDF(vec3 p, float t)
{
  
  float modval = 2.0;
  t*= 1.15;
  vec3 spacing = vec3(modval,modval + sin(t) * 0.5,modval);
  
  vec3 cellId = floor(p/spacing);
  
  p = mod(p, spacing) - (spacing *.5);
  p.y *= max(0.05,pow(sin(t*3.0),2.0));
  
  float sOffset = sin(cellId.x * 0.5 + t) * cos(cellId.x * 0.5) * .15;
  
  float iRadius = .25 + sOffset;
  //p.y += sin(p.x*10)*.1;
  float d = sin(length(p) - iRadius);
  
  return min(d,p.y + 1.5)*.5 ;
}
bool RayMarch(vec3 ro, vec3 rd,float time,out float f )
{
  bool isHit = false;
  //keep track of distance traveled along ray 
  f = 0.0;  
  //keep track of distance to scene sdfs
  float d = 0.0;
  vec3 p = vec3(0.0);
  
  for(int i = 0; i< 256; i++)
  {
    p = ro + rd * f;
    //rotate point
    
    p.zy *= rotate2d(time /8);
    d = SDF(p,time);
    f+= d;
    
    if(d <0.0001) 
    {
      isHit = true;
      break;
    }
    if(f > 100.0) break;    
    
  }
  return isHit;
}

void main(void)
{
  
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
	uv -= 0.5;
  uv.x *= v2Resolution.x / v2Resolution.y;
  
  vec3 ro = vec3(0,0,-5);
  vec3 rt = vec3(uv.x,uv.y,-4.0);

  vec3 rd = normalize(rt - ro);
  
  vec3 p = vec3(0.0);
  vec3 c = vec3(0.0);
  
  float f = 0.0;
  
  vec3 normal = vec3(0);
  float epsilon = 0.001;
  
  float dxa = 0.0;
  float dxb = 0.0;
  
  float dya = 0.0;
  float dyb = 0.0;
  
  float dza = 0.0;
  float dzb = 0.0;
  
  float time = fGlobalTime;
  //Raymarc
  if(RayMarch(ro,rd,time,f))
  {
    RayMarch( ro + vec3(epsilon,0,0),rd,time,dxa);
    RayMarch( ro + vec3(-epsilon,0,0),rd,time,dxb);
    
    RayMarch( ro + vec3(0,epsilon,0),rd,time,dya);
    RayMarch( ro + vec3(0,-epsilon,0),rd,time,dyb);
    
    RayMarch( ro + vec3(0,0,epsilon),rd,time,dza);
    RayMarch( ro + vec3(0,0,-epsilon),rd,time,dzb);
    
    float ddx = dxa - dxb;
    float ddy = dya - dyb;
    float ddz = dza - dzb;    
    
    normal = normalize(vec3(ddx,ddy,ddz));   
    c = vec3(dza);
    
  }
  else vec3(0);
  
  
  vec3 Lvector = normalize(vec3(0,1,1));
  
  float ndot = dot(Lvector,normal);
  vec3 cols = mix(vec3(1,1,0),vec3(0,1,1),clamp(0,2,f));
  out_color = vec4(vec3(ndot) * cols,1);
  //


	
  
}