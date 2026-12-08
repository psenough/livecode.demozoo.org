#version 420 core

uniform float fGlobalTime; // in seconds
uniform vec2 v2Resolution; // viewport resolution (in pixels)
uniform float fFrameTime; // duration of the last frame, in seconds

uniform sampler1D texFFT; // towards 0.0 is bass / lower freq, towards 1.0 is higher / treble freq
uniform sampler1D texFFTSmoothed; // this one has longer falloff and less harsh transients
uniform sampler1D texFFTIntegrated; // this is continually increasing
uniform sampler2D texPreviousFrame; // screenshot of the previous frame
uniform sampler2D texChecker;
uniform sampler2D texInercia2025;
uniform sampler2D texInerciaBW;
uniform sampler2D texInerciaID;
uniform sampler2D texNoise;
uniform sampler2D texTex1;
uniform sampler2D texTex2;
uniform sampler2D texTex3;
uniform sampler2D texTex4;

float T;
float T2;
#define V(A,B) ((fract(B)*A-fract(fract(B)*A))/A)
#define P(A,B) (((A)*(B)-fract((A)*(B)))/(B))

layout(r32ui) uniform coherent uimage2D[3] computeTex;
layout(r32ui) uniform coherent uimage2D[3] computeTexBack;

layout(location = 0) out vec4 out_color; // out_color must be written in order to see anything

vec4 plas( vec2 v, float time )
{
  time=time*.25+texture(texFFTIntegrated, 0.0).r/1;
  v.x+=sin(v.y)*2.0*V(2,T);
  vec4 pc=mix(vec4(.9,.1,.2,1.0), vec4(.1,.5,.1,1.0), V(5,T/3));
	float c = 0.5 + sin( v.x * (2.0+V(2,T/8)*16.0) ) + cos( sin( time + v.y ) * 40.0 );
  float f= dot(vec4( sin(c * 1.4 + cos(time)), c * 0.15, cos( c * 0.1 + time / .4 ) * .25, 1.0 ), vec4(1.0));
  f=sin(f*4.0);
  f*=1.0+V(2,T/3);
  float q=smoothstep(0.8,.9,sin(f*2.0))*4.0;
  f=mix(f, q, V(4,T/2));
	return f*pc;
}

void main(void)
{
  T = (fGlobalTime*1.17/2);
  T2=T*.25+texture(texFFTIntegrated, 0.01).r/1;
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
  vec2 suv=uv;
  uv=mix(uv,P(uv,512.0*(.25+V(3,T/4)*4.0)), V(2,T/4.5)*2.0)+vec2(1e-3)*sin(4*vec2(T,T+3.14159/2));
	uv -= 0.5;
  vec2 ouv=uv;
	uv /= vec2(v2Resolution.y / v2Resolution.x, 1);
  uv+=sin(vec2(T*.8545+V(4,T/3),T/2+V(4,T/4)))*sin(T*.312-V(3,T/9.3))*V(3,T/2);
  
	vec2 m;
	m.x = atan(uv.x,uv.y);
	m.y = 1 / length(uv) * .2;
  m.x+=T;
	float d = m.y;

	float f = (.01+V(3,T/7+4.0)*.2)/pow(abs(sin(m.x*V(8,T/3)*8.0+2.0)-texture( texFFT, cos(3.14*pow(fract(1.*d/(2+V(4,T/5))),6.0))*9.0+T).r*10.0),2.);
	
	m.y += fGlobalTime * 0.25;

	vec4 t = plas( m, fGlobalTime ) / d;
  vec4 c = t;
  
  vec4 lc=mix(vec4(.1,.5,.3,1.0), vec4(1,.2,.1,1.0), V(5,T/3));
	c = lc*f + t;
  c += lc*pow(d,2.0)*.1;
  c*=.8-length(ouv);
  c=max(vec4(0.0),c);
  c=mix(vec4(1,2,3,1), vec4(3,2,1,1), mix(ouv.x, ouv.y, V(2,T/9)*2.0))*1.0*c/(1.0+c);
  vec4 c2=texture(texPreviousFrame, mix(suv,vec2(1.0)-suv, V(2,T/4)*2)-vec2(1e-3));
  c=mix(c,c2,sin(T)*.5);
  vec4 c3=texture(texPreviousFrame, P(suv,64)+vec2(1e-2));
  c=mix(c, 1.5*mix(c,c3, sin(P(uv.x+uv.y,32)+T2)), V(2,T/7));
  out_color = c;
}