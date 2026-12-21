#version 420 core

uniform float fGlobalTime; // in seconds
uniform vec2 v2Resolution; // viewport resolution (in pixels)
uniform float fFrameTime; // duration of the last frame, in seconds

uniform sampler1D texFFT; // towards 0.0 is bass / lower freq, towards 1.0 is higher / treble freq
uniform sampler1D texFFTSmoothed; // this one has longer falloff and less harsh transients
uniform sampler1D texFFTIntegrated; // this is continually increasing
uniform sampler2D texPreviousFrame; // screenshot of the previous frame
uniform sampler2D texAmiga;
uniform sampler2D texAtari;
uniform sampler2D texC64;
uniform sampler2D texChecker;
uniform sampler2D texEvilbotTunnel;
uniform sampler2D texEwerk;
uniform sampler2D texNoise;
uniform sampler2D texRevisionBW;
uniform sampler2D texST;
uniform sampler2D texSessions;
uniform sampler2D texShort;
uniform sampler2D texTex1;
uniform sampler2D texTex2;
uniform sampler2D texTex3;
uniform sampler2D texTex4;
uniform sampler2D texZX;

layout(r32ui) uniform coherent restrict uimage2D[3] computeTex;
layout(r32ui) uniform coherent restrict uimage2D[3] computeTexBack;

layout(location = 0) out vec4 out_color; // out_color must be written in order to see anything

vec4 plas( vec2 v, float time )
{
	float c = 0.5 + sin( v.x * 10.0 ) + cos( sin( time + v.y ) * 20.0 );
	return vec4( sin(c * 0.2 + cos(time)), c * 0.15, cos( c * 0.1 + time / .4 ) * .25, 1.0 );
}

float fbm(vec2 uv) {
  float res = 0;
  float a = 0.4;
  for (int i=0;i<4;++i) {
    res += texture(texNoise, uv).x * a;
    a *= 0.5;
    uv *= 2;
  }
  return res;
}

float map(vec3 p) {
  float rt = fGlobalTime;
  float rr = 2;
  vec3 q = p;
  q.x += rr * sin(rt);
  q.z += rr * cos(rt);
  float mrl = atan(q.x,q.y);
  vec2 mpo = vec2(mrl, q.y);
  float mn = length(q)-0.3-fbm(mpo)*0.1*+(2.-q.y*texture(texFFT,0.6).x*10);
  float erl =  atan(p.x,p.z);
  vec2 epo = vec2(
    erl,
    p.y
  );
  float ohp = erl-mod(rt,3.1415);
  float earp = length(p)- 1-fbm(epo)*0.1+exp(-ohp*ohp)*10;
  return min(earp, mn);
}

vec3 gn(vec3 p) {
  vec2 e= vec2(0.01,0);
  return normalize(map(p) - vec3(map(p-e.xyy),map(p-e.yxy), map(p-e.yyx)));
}

void main(void)
{
  float story = floor(texture(texFFTIntegrated, 0.4).x*10);
  float tt = mod(gl_FragCoord.x, 40) < 20 ? -fGlobalTime : fGlobalTime;
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
	uv -= 0.5;
	uv /= vec2(v2Resolution.y / v2Resolution.x, 1);
  uv = floor(uv*220)/220;
  story-=floor(abs(uv.y*4)+texture(texFFT, 0.1+(abs(uv.x)*0.5)).x*25*(1-abs(uv.x)))+2;
  if (mod(story,13) < 6) {
    uv /= mod(story,13);
  }
  if (mod(story, 3)> 1) {
    uv *= uv;
  }
  
  vec3 ro = vec3(0,0,10);
  if (mod(story,17) > 13) {
    ro = vec3( 5* sin(fGlobalTime),1,5*cos(fGlobalTime));
  }
  
  float bga = 0.3;
  vec2 buv = uv*vec2(1.0,0.4);
  buv = vec2(buv.x*cos(bga) - buv.y*sin(bga), buv.x*sin(bga)+ buv.y*cos(bga));
  vec3 col = vec3(0.01,0.05,1.0)*fbm(vec2(buv));
  for (float lp =0; lp < 1.+max(0,floor(sin(55*story)*5)); ++lp) {
  vec3 la = vec3(lp*.4,sin(lp*107) + mod(story,4)-2,0);
  vec3 f = normalize(la-ro);
  vec3 r = cross(f, vec3(0,1,0));
  vec3 u = cross(f,r);
  vec3 rd= normalize(f*(1+mod(story,4)) + uv.x*r + uv.y * u);
  float t=0, d;
  
  for(int i=0; i<100; ++i) {
    d = map(ro+rd*t);
    if (d<0.01) break;
    t += d;
    if (t > 100) break;
  }
  
  vec3 ld = normalize(vec3(3,2,-1));
  
  if (d<0.01) {
    vec3 p = ro+rd*t;
    
    col +=mix(vec3(0.2,0.6,0.1), vec3(1.,0.,1.), smoothstep(1,2, length(p)));
    
    vec3 n = gn(p);
    col *= dot(n, ld);
  }
}
  col=mod(story+1,12) <4 ? exp(-col)*.4 : mod(story, 6)> 4 ? col.grb : col;
col = mix(col, vec3(length(col)), length(uv));
  out_color.rgb = col;
}