#version 330 core

#define PI 3.1415

// TRITON COMPUTING CORP.
// CEO HERE
// ON THE MAGNIFICENT WINDOWS VISTA!!!!
// BEST OS EVER <3

// FIRST TIME DOING SHADERS :)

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
uniform sampler2D texMacieira;
uniform vec2 texMacieiraResolution;

vec3 colorA = vec3(0.149,0.141,0.912);
vec3 colorB = vec3(1.000,0.833,0.224);


layout(location = 0) out vec4 out_color; // out_color must be written in order to see anything

// Hash function from - https://suricrasia.online/blog/shader-functions/
#define FK(k) floatBitsToInt(cos(k))^floatBitsToInt(k)
float hash(vec2 p) {
  int x = FK(p.x); int y = FK(p.y);
  return float((x-y*y)*(x*x+y)-x)/2.14e9;
}

mat2 rot(float a) {return mat2( cos(a), -sin(a), sin(a), cos(a) ) ;}

float beat(float a) {
  float bpm = 140.;
  float one_bpm = 60. / bpm;
  return fract(fGlobalTime/(one_bpm*a));
}

float plot(vec2 st, float pct){
  return  smoothstep( pct-0.02, pct, st.y) -
          smoothstep( pct, pct+0.02, st.y);
}

vec4 plas( vec2 v, float time )
{
  float c = length(v) - 0.1 - 0.1*beat(1);
	//float c = 0.5 + sin( v.x * 15.0 ) + cos( sin( time + v.y ) * 20.0 );
	return vec4( sin(c * 0.2 + cos(time)), c * 0.15, cos( c * 0.1 + time / .4 ) * .25, 1.0 );
}
void main(void)
{
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
	uv -= 0.5;
	uv /= vec2(v2Resolution.y / v2Resolution.x, 1);
  float c = length(uv) - 0.1 - 0.1*beat(2);
  
  vec3 color = vec3(0.0);
  vec3 pct = vec3(uv.x);
  
  pct.r = smoothstep(0.0,0.8, abs(sin(fGlobalTime/2*PI+uv.x)));
  pct.g = smoothstep(0.2,0.8, abs(sin(fGlobalTime/PI+uv.x)));
  pct.b = pow(abs(sin(PI*(fGlobalTime+uv.x))),2);
  
  color = mix(colorA, colorB, pct);

	vec4 color_v4 = vec4(color, 1.0);
  //uv.x += 0.75;
  //for(int i = 0; i < 4; i++) {
  //  float movx = i*0.5;
  //  float movy = 0.5*sin((1+i)*fGlobalTime);
  //  vec2 mov = vec2(movx, movy);
  //  float radius = 0.05 + i*0.05;
  //  float cc = step(length(uv - mov) - radius - 0.1*beat(1.0), 0);
  //  out_color += cc;
  //}
  
  vec2 id = 10+floor(uv*10);
  vec2 uv6 = fract(uv*rot(sin(fGlobalTime))*beat(1.0)*10);
  
  out_color = color_v4;
  vec2 movement = vec2(sin(fGlobalTime/PI), sin(fGlobalTime*2.0)*0.25);
  uv6 -= 0.5;
  //float d = (sin(fGlobalTime * 0.5) * 0.5 + id.x * 0.025) ; // uncomment to show same for x
  float c6 = length(uv6) - 0.1 - beat(1.0)*0.1 ;  
  out_color += vec4(smoothstep(0.1,0.9,c6));
  
  c = length(uv) - 0.1 - 0.1*beat(1);
  out_color -= vec4(smoothstep(0.0, 1.0, c));
  
  float y = uv.x*sin(fGlobalTime);
  float plt = plot(uv, y);
  vec3 plot_color = (1.0-plt)*vec3(uv.y)+plt*vec3(0.0,1.0,0.0);
  out_color+=vec4(plot_color, 1.0);
  
  out_color*=texture2D(texTex1,uv);

}