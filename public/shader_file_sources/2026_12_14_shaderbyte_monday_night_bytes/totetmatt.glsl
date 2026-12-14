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
#define PI 3.14159
float bpm = fGlobalTime*125/60;
mat2 rot(float a)
{
    float s=sin(a), c=cos(a);
    return mat2(c,s,-s,c);
}

vec2 koch(vec2 p, int n, out float d, out float w) {
    p = rot(PI/3.)*abs(p)-vec2(0,.5);   
    w = 0.866;    
    for (int i = 0; i<n; i++) {
        p = vec2(abs(p.x) - w, -p.y)*rot(PI/6.);
        w /= 1.732;
        p.x += w;
    }
    d = sign(p.y)*length(vec2(p.x-clamp(p.x,-w,w),p.y));  
    return p;
}

vec4 koch2(vec2 p, int n)
{
    float d,w;
    vec2 q = koch(p,n,d,w);
    return vec4(q,d,w);
}
vec3 hash3d(vec3 p){
    uvec3 q = floatBitsToUint(p);
    q+=((q>>16u)^q.xyz)*1111111111;
    q+=((q>>15u)^q.yzx)*1111111111;
    q+=((q>>16u)^q.xyz)*1111111111;
  return vec3(q)/float(-1U);
}
float box2(vec2 p,vec2 b){p=abs(p)-b;return length(max(vec2(0),p))+min(0,max(p.x,p.y));}
vec3 stepNoise(float t,float n){
     return mix(hash3d(vec3(floor(t),-1U,1234567890)),hash3d(vec3(floor(t+1),-1U,1234567890)),smoothstep(.5-n,.5+n,fract(t)));
  }
  
ivec2 font_data[2] = ivec2[](
    ivec2(0x909090ff,0x00000000), //F
    ivec2(0x340834c3,0x000000c3) //X
);
  vec3 font(vec2 uv,int id){
    vec2 uv1 = uv;
    uv = uv * 8.0;
    ivec2 texel = ivec2(uv);
    int bit_offset = texel.x * 8 + texel.y;

    int s,t;
    s = font_data[id].x;
    t = font_data[id].y;

    int tex = 0;
    
    if(bit_offset <= 31){
        s = s >> bit_offset;
        s = s & 0x00000001;
        tex = s;
    }
    else{
        t = t >> (bit_offset - 32);
        t = t & 0x00000001;
        tex = t;
    }

    tex = (abs(uv1.x - 0.5) < 0.5 && abs(uv1.y - 0.5) < 0.5) ? tex : 0;
    return vec3(tex); 
}
void main(void)
{
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
	uv -= 0.5;
	uv /= vec2(v2Resolution.y / v2Resolution.x, 1);
	 vec3 ccol=vec3(0);
     uv *= 1+step(.4,abs(uv.y));
  vec4 zk = koch2(uv*2,4);
  if(mod(bpm,16)<2)uv.xy =zk.xy;
  for(float i=0.,im=8;i<im;i++){
     vec3 rnd = hash3d(vec3(i,im,-1u));
     vec3 srnd = stepNoise(i*5+bpm*.5+i/im*.5,.4);
    vec3 col = vec3(0);
    float sc= fract(i/im-bpm*.125/2);
   vec2 guv =uv*mix(.01,2.,sc);
    guv *= rot(srnd.z-.5+i/im+bpm*.125);
    guv+=(srnd.xz-.5);
    guv = asin(sin(guv*05));
    
  vec4 k = koch2(guv,int(mix(4,8,rnd.x)));
  float d = k.z;

  float ff = sqrt(texture(texFFTSmoothed,mix(.1,.2,atan(k.x,k.y)/6.28+.5)).r);
  d= abs(d)-ff*.7;
  d = .1/(.01+max(0,d));
  //d= smoothstep(fwidth(d),0,d);
  col +=d*ff*5       ;//    +exp(-5*fract(-floor(k.z*10)*.1+atan(uv.x,uv.y)/6.28+.5+bpm*.0125+texture(texFFTIntegrated,.4).r*4));
   col = mix(vec3(.01,.01,.01),vec3(.2,.5,.95),col);
  d = min(length(k.y),length(k.x))-.05;
  d= smoothstep(fwidth(d),0,d);
  col += vec3(.2,.4,.9)*d;
    ccol+=col/im*exp(-1*fract(-sc+bpm*.25));
  }
  vec3 nnrd = (stepNoise(floor(bpm*.5),.3)-.5)*2;
  uv+=nnrd.xy*exp(-7*fract(bpm*.5));
  uv*=rot(texture(texFFTIntegrated,.3).r*2);
  vec4 d= koch2(uv*2,6);
  uv*=.5+2*exp(-3*fract(bpm));
    uv=uv*8+vec2(1.25,.5);
  ccol += font(uv,0);
  uv*=1+exp(-3*fract(bpm+.33));
  ccol += font(uv-vec2(1,0),0);
  uv*=1+exp(-3*fract(bpm+.66));
  ccol += font(uv-vec2(2,0),1);
  ccol = mix(1-sqrt(ccol)+dFdx(ccol)*vec3(-1,1,1)+dFdy(ccol)*vec3(-1,1,1),ccol,step(0,d.z)*step(0,d.x+d.y));
  ccol += fwidth(ccol);

  if(mod(bpm,16)>8 && mod(bpm,16)<10)ccol = mix(ccol,.1/ccol,2*exp(-3*fract(ccol+bpm*4)));
  ivec2 gl=ivec2(gl_FragCoord.xy);ivec2 off=ivec2(3,0);
    vec3 pcol=vec3(
  
     texelFetch(texPreviousFrame,gl+off,0).r,
     texelFetch(texPreviousFrame,gl-off,0).g,
  
     texelFetch(texPreviousFrame,gl-off,0).b
  );
  ccol = mix(sqrt(ccol)*.9,pcol,.3+fwidth(ccol));
	out_color = vec4(ccol,1.);
  
}