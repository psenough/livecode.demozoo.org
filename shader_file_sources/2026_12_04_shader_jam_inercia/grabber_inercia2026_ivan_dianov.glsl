#version 410 core

uniform float fGlobalTime; // in seconds
#define t fGlobalTime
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

layout(location = 0) out vec4 out_color; // out_color must be written in order to see anything

#define F float
#define o out_color
#define V vec2
#define W vec3
#define N normalize
#define L length
#define sf(x) (smoothstep(0.0,0.5,fract(x))+floor(x))
#define rot(x) mat2(cos(vec4(0,33,11,0)+x))
#define col(x) ((.5+.5*cos(vec3(1,2,3)+x)))
#define ts (t*6.283/4)


void main(void)
{
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y)-.5;
  o = vec4(0,0,0,1);
  F i=0,d=0,e=1;
  W P,p,rd=N(W(uv,1+.5*pow(sin(ts+log(L(uv)*8)),3))),ro=W(uv*2,0);
  for(;i++<9;){
    P=p=rd*d+ro;
    p.z+=-t+sf(t)*1;
    W stp=W(1,1+.2*sin(ts+L(uv)),1);
    
    F j=0,s,S=2;
    p-=stp/2;
    p.x+=pow(cos(ts*2+P.z),31);
    p.y+=fract(p.z+t);
    for(;j++<3;){
      
      p=abs(mod(p+stp/2,stp*4)-stp*2)-stp;
      p*=s=1.4/dot(p,p);
      S*=s;
      p=abs(p)-.3+.3*sin(ts+8*L(uv));
      p.xy*=rot(ts/4+j);
      
    }
    
    d+=e=(abs(L(p.xz+p.xy)))/S-.1;
    o.rgb +=.01/(e+.1) * col(d/ts);
    }

    //o=.001/o;
    //o/=.1/d;
    
    o=atan(o);
    //o.rg=fract(o.rg/8+d/10+t);
    
    o.a=1.;
}