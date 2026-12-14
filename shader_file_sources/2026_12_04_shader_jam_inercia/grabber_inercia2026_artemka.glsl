// shiptost time

// THE CYLINDER MUST REAMIN UNHARMED
// sorry i have no ideas tonight ;_;

// greets to everyone at inercia!

// --artemka o5.12.2o26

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


// YES
// RE
// RE
// RE
// CYYYYCLINGGGGGGG

// font
const int font[] =  int[](
    0,0,0,0,0,0,48,48,48,0,48,0,
    40,40,0,0,0,0,20,62,20,62,20,0,
    30,40,28,10,60,0,34,4,8,16,34,0,
    16,40,26,36,26,0,16,32,0,0,0,0,
    16,32,32,32,16,0,32,16,16,16,32,0,
    8,42,28,42,8,0,0,16,56,16,0,0,
    0,0,0,48,16,32,0,0,56,0,0,0,
    0,0,0,48,48,0,2,4,8,16,32,0,
    28,54,58,50,28,0,24,56,24,24,60,0,
    60,6,28,48,62,0,62,6,12,38,28,0,
    12,28,52,62,4,0,62,48,60,6,60,0,
    28,48,60,50,28,0,62,6,12,24,48,0,
    28,50,28,50,28,0,28,50,30,2,28,0,
    48,48,0,48,48,0,48,48,0,48,16,32,
    8,16,32,16,8,0,0,56,0,56,0,0,
    32,16,8,16,32,0,60,12,24,0,24,0,
    28,42,46,32,28,0,28,50,50,62,50,0,
    60,50,60,50,60,0,28,50,48,50,28,0,
    60,50,50,50,60,0,62,48,60,48,62,0,
    62,48,60,48,48,0,30,48,54,50,30,0,
    50,50,62,50,50,0,60,24,24,24,60,0,
    62,6,6,54,28,0,50,52,56,52,50,0,
    48,48,48,48,62,0,54,62,62,42,34,0,
    50,58,62,54,50,0,28,50,50,50,28,0,
    60,50,50,60,48,0,28,50,50,50,28,2,
    60,50,50,60,50,0,30,56,28,14,60,0,
    60,24,24,24,24,0,50,50,50,50,28,0,
    50,50,50,28,8,0,34,42,62,62,54,0,
    50,50,28,50,50,0,52,52,60,24,24,0,
    62,12,24,48,62,0,48,32,32,32,48,0,
    32,16,8,4,2,0,48,16,16,16,48,0,
    8,20,34,0,0,0,0,0,0,0,60,0,
    32,16,0,0,0,0,0,30,38,38,30,0,
    48,60,50,50,60,0,0,30,56,56,30,0,
    6,30,38,38,30,0,0,28,54,56,28,0,
    14,24,62,24,24,0,0,28,38,62,6,28,
    48,60,50,50,50,0,48,0,48,48,48,0,
    6,0,6,6,38,28,48,50,60,50,50,0,
    48,48,48,48,28,0,0,52,62,42,42,0,
    0,60,50,50,50,0,0,28,50,50,28,0,
    0,60,50,50,60,48,0,30,38,38,30,6,
    0,60,50,48,48,0,0,30,56,14,60,0,
    24,62,24,24,14,0,0,50,50,50,28,0,
    0,50,50,28,8,0,0,34,42,62,54,0,
    0,54,28,28,54,0,0,38,38,30,6,28,
    0,62,12,24,62,0,24,16,48,16,24,0,
    32,32,32,32,32,0,48,16,24,16,48,0,
    0,20,40,0,0,0,48,48,0,0,0,0
);

// TODO reconvert me
int text[] = int[](
    0,0,0,0,14,0,0,0,0,0,0,0,0,0,0,0,
    84,72,69,0,67,89,76,73,78,68,69,82,0,77,85,83,
    84,0,82,69,77,65,73,78,0,85,78,72,65,82,77,69,
    68,0,0,
    80,79,86,0,74,69,78,83,69,78,0,72,14,0,65,73,
    0,68,69,67,69,76,69,82,65,84,79,82,0,25,16,16,
    16,0,0,
    80,76,65,67,69,72,79,76,68,69,82,0,84,69,88,84,
    0,70,79,82,0,76,65,90,89,0,80,69,79,80,76,69,
    0,0,0,
    73,0,65,84,69,0,72,65,77,80,84,69,82,0,65,78,
    68,0,72,69,0,84,85,82,78,69,68,0,71,82,69,69,
    78,0,0,
    72,65,80,80,89,0,66,73,82,84,72,68,65,89,0,90,
    16,82,71,0,65,78,68,0,67,72,73,89,79,75,79,0,
    0,0,0
);

float hash3(vec3 co){
    return 2*fract(sin(dot(co, vec3(12.9898, 24.233, 16.4495))) * 47358.5453)-.5;
}

float hash2(vec2 co){
    return 2*fract(sin(dot(co, vec2(180.9898, 180.4495))) * 47358.5453)-.5;
}

float time = fGlobalTime;
float mt   = mod(time, 120);
float tt = mod(fGlobalTime + 0.01*hash2(gl_FragCoord.xy/v2Resolution), 180.0);

const float PI = 3.14159265359;

mat2 rot2(float a) {return mat2(cos(a), sin(a), -sin(a), cos(a)); }


// char grid
vec3 drawgrid(vec2 fuv, vec2 o, vec4 b, float scale, vec3 col, int ofs) { 
  if (fuv.x < b.x || fuv.y < b.y || fuv.x > b.z || fuv.y > b.w) return col;
  
  vec3 ccc  = vec3(0.0);
  {
  fuv += vec2(-b.x,b.y);
  fuv.y = 1.0 - fuv.y;
  
  ivec2 cg = ivec2(floor(fuv*scale));
  if (cg.y < 0 || cg.y > 5) return col;
  
  int bitpos = 0x20 >> (cg.x%6);
  int bit = font[((text[(ofs + cg.x/6) % text.length()]*6)+(int((cg.y)))) % font.length()] & bitpos;
    //ccc += ;
    return bit==0 ? col : col + 0.5*vec3(1.0);
  }
}

float cylinder(vec3 p, float r, float h) {
  vec2 d = abs(vec2(length(p.xz),p.y)) - vec2(r,h);
  float f = min(max(d.x,d.y),0)+length(max(d,0));
  f -= 0.03*((texture(texNoise, 0.1*p.xy).r + texture(texNoise, 0.1*p.zx).r));
  return f;
  //length(p.xz)-c.z;
}

float sphere(vec3 p, float r, int idx) {
  // TODO REMOVE ME
  return cylinder(p - vec3(0,sin(mt*(idx+3.4)),0), 0.3, 1);
}


vec3 rep(vec3 p, float s, vec3 l) {
   return p - s*clamp(round(p/s),-l,l);
}


float map(vec3 p) {
   p.xy *= rot2(mt*0.3);
   p.yz *= rot2(mt*0.8);
  
   int idx = int(p.x+0.5);
   p = rep(p, 2, vec3(2,0,1));
   
   return sphere(p, 0.0, idx);
}

vec3 norm(vec3 p) {
  vec2 b = vec2(0., 0.001);
  float a = map(p);
  return normalize(vec3(
    -a+map(p+b.yxx),
    -a+map(p+b.xyx),
    -a+map(p+b.xxy)
  ));
}

vec2 trace(vec3 o, vec3 d) {
  float t = 0.;
  float mct = 1000.0;
  for (int i = 0; i < 256; i++) {
    vec3 p = o + t*d;
    float ct = map(p);
    if ((abs(ct) < 0.0001) || (t > 128.)) break;
    t += ct;
    mct = min(mct, abs(ct));
  }
  
  return vec2(t, mct);
}

vec3 light(vec3 o, vec3 l, vec3 n, vec3 r) {
  float a = 0.6*(sin(n.x*6.3+n.z*6.3)+cos(n.y*7.3+n.x*8.2+0.5)+cos(n.z*8.24+n.x*0.45+0.5))+0.4;
  a += 0.2*max(dot(n, normalize(o)), 0);
  a += 0.9*pow(max(dot(l, r), 0), 32);
  a  = a/(1.0+0.3*a);
  a  += 0.02*hash2(n.xy);
  a  = min(a, 1.0);
  return mix(vec3(a), vec3(0.1,1,0.1), 0.8);
}

void main(void)
{
	vec2 fuv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
	vec2 uv = fuv - 0.5;
	uv /= vec2(v2Resolution.y / v2Resolution.x, 1);
  vec2 auv = abs(uv);
  
  vec3 color = vec3(0.0);
  color += 0.1*vec3(0.03,1,0.05)*(0.4+0.6*hash2((abs(uv.xy)+(mt*0.01))*144.6));
  //color = vec3(abs(uv),uv.x + abs(sin(mt))); 
  
  vec3 l = normalize(vec3(
    3*sin(mt*5.4),
    3*cos(mt*3.6),
    3*sin(mt*3.5)
  ));
  
  vec3 ray = normalize(vec3(uv, -0.7));
  vec3 o = vec3(0,2,3);
  if (abs(uv.y)>.4) {
    o.xy += 0.2*hash2(uv.xy*0.022+sin(vec2(time*0.5)));
  } else {
    o.z += 0.08*hash2(uv*3+mod(mt,1));
    //o.z += 0.03*hash2(uv*2+mod(mt,1));
  }
  
    text[0] = (int(time)/1000 % 10) + 16;
    text[1] = (int(time)/100 % 10) + 16;
    text[2] = (int(time)/10 % 10) + 16;
    text[3] = (int(time)/1 % 10) + 16;
    text[5] = (int(time*10) % 10) + 16;
    text[6] = (int(time*100) % 10) + 16;
    text[7] = (int(time*1000) % 10) + 16;
    
  vec2 tm = trace(o, ray);
  float t = tm.x;
  vec3 p = o+t*ray;
  vec3 n = norm(p);
  vec3 r = reflect(-l, n);
  if (t < 128.0) {
    color = light(o, l, n, r) * (tm.x / (1+tm.x));
  }
  
  #if 1
  if (length(uv) < 0.1) color -= vec3(0.2);
  if (length(uv) > 0.15 && length(uv) < 0.3) {
    int a = int(6*PI*atan(uv.x, uv.y));
    if ((a & 1) == 1) color -= vec3(0.2);
  }
  #endif
  
  if ((auv.x>0.84)&&(auv.x<0.843)&&(auv.y>0.35)&&(auv.y<0.45))  color += vec3(0.5);
  if ((auv.x>0.74)&&(auv.x<0.843)&&(auv.y>0.45)&&(auv.y<0.453)) color += vec3(0.5);
  
  ivec2 iuv = ivec2((fuv/vec2(v2Resolution.y / v2Resolution.x, 1)) * 40);
  color += 0.03*vec3(0.2,1,0.2)*sin(hash2(iuv+mt*8.2));
  iuv = ivec2((fuv/vec2(v2Resolution.y / v2Resolution.x, 1)) * 160);
  color += 0.03*vec3(0.2,1,0.2)*sin(hash2(iuv+mt*0.1));
  
  color = drawgrid(fuv/vec2(v2Resolution.y / v2Resolution.x, 1), vec2(0.0), vec4(0.065+1.395,0.065,2,1), 200, color, 0);
  color = drawgrid(fuv/vec2(v2Resolution.y / v2Resolution.x, 1), vec2(0.0), vec4(0.065,0.065,1.1,1), 200, color, 16+35*int(mod(mt/10,5)));

  
  color *= 1.0-0.7*length(fuv-vec2(0.5)-0.05*hash2(uv+0.002*mt));
  color = pow(color, vec3(1.0/2.2));
  
  // overlaysss
  if (abs(uv.y)>.396 && abs(uv.y)<.4) color -= vec3(0.4);
  if (abs(uv.y)>.4) {
    color -= 0.9*(texture(texFFT, 0.1*abs(uv.x)).r);
  }
  out_color = vec4(color, 1.0);
}