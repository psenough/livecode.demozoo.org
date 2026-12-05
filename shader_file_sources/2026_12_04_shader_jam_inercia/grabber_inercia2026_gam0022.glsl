#version 410 core

uniform float fGlobalTime;  // in seconds
uniform vec2 v2Resolution;  // viewport resolution (in pixels)
uniform float fFrameTime;   // duration of the last frame, in seconds

uniform sampler1D texFFT; // towards 0.0 is bass / lower freq, towards 1.0 is higher / treble freq
uniform sampler1D texFFTSmoothed; // this one has longer falloff and less harsh transients
uniform sampler1D texFFTIntegrated; // this is continually increasing
uniform sampler2D texPreviousFrame; // screenshot of the previous frame
uniform sampler2D texAcorn1;
uniform sampler2D texAcorn2;
uniform sampler2D texChecker;
uniform sampler2D texInercia2026;
uniform sampler2D texInerciaBW;
uniform sampler2D texInerciaID;
uniform sampler2D texLeafs;
uniform sampler2D texLynn;
uniform sampler2D texNoise;
uniform sampler2D texRevisionBW;
uniform sampler2D texTex1;
uniform sampler2D texTex2;
uniform sampler2D texTex3;
uniform sampler2D texTex4;

layout(location = 0) out vec4 out_color;  // out_color must be written in order to see anything

#define time fGlobalTime
#define PI acos(-1)
#define TAU (2*PI)
#define saturate(x) clamp(x,0,1)
#define VOL 0
#define SOL 1
#define phase(x) (floor(x)+0.5+0.5*cos(PI*exp(-5*fract(x))))

float beat, beatTau, beatPhase;

void U(inout vec4 m, float d, float a, float b, float c) {
  if (d<m.x) m = vec4(d, a, b, c);
}

float sdBox(vec3 p, vec3 b) {
  vec3 q = abs(p)-b;
  return length(max(q,0)) + min(0,max(q.x,max(q.y,q.z)));
}

void rot(inout vec2 p, float a) {
  p *= mat2(cos(a),sin(a),-sin(a),cos(a));
}

vec4 getTexture(sampler2D sampler, vec2 uv){
  vec2 size = textureSize(sampler,0);
  float ratio = size.x/size.y;
  return texture(sampler,uv*vec2(1.,-1.*ratio)-.5);
}

bool isInsideTexture(sampler2D sampler, vec2 uv) {
  vec2 size = textureSize(sampler,0);
  float ratio = size.x/size.y;
  uv = uv*vec2(1.,-1.*ratio)-.5;
  return uv.x > -1 && uv.y > -1 && uv.x < 0 && uv.y < 0;
}

vec4 map(vec3 pos) {
    vec4 m = vec4(1);

    vec3 p = pos;
    float a = 4;
    vec3 of = vec3(1.0, 0.2, 0.2);
    float s = 1;
    if (mod(beat, 16) < 8) rot(p.xy, pos.z * 0.2);
    // p.y -= cos(pos.z * TAU / 32) * 2.;
    p = mod(p, a) - 0.5 * a;
    p -= of;
    for (int i = 0; i < 1 + int(beat) % 5; i++) {
      p = abs(p + of) - of;
      U(m, sdBox(p, vec3(0.2, 0.05, 0.15)), VOL, saturate(cos(beatTau)), 0.4);
      rot(p.xz, TAU * (0.5 + 0.2 * cos(beatTau / 8)));
      if (mod(beat, 32) < 4) rot(p.zy, TAU * 0.9);
    }

    float scale = 1.1;
    s *= scale;
    p *= scale;

    float e = 1;
    e = saturate(cos(beatTau - TAU * pos.z / 16));
    U(m, sdBox(p, vec3(1, 0.2, 0.1)) / s, SOL, 1, 10 * saturate(cos(beatTau)));
    float h = 0.0;
    h += floor(mod(beat, 2)) * fract(pos.z);
    U(m, sdBox(p, vec3(1.1, 0.21, 0.01)) / s, VOL, 4 * e, h);

    return m;
}

vec3 normal(vec3 p) {
  vec2 e = vec2(0.01, 0);
  return normalize(vec3(
    map(p + e.xyy).x - map(p - e.xyy).x,
    map(p + e.yxy).x - map(p - e.yxy).x,
    map(p + e.yyx).x - map(p - e.yyx).x
  ));
}

vec3 evalLight(vec3 p, vec3 normal, vec3 view, vec3 light, vec3 baseColor, float metallic, float roughness) {
    vec3 ref = mix(vec3(0.04), baseColor, metallic);
    vec3 h = normalize(light + view);
    vec3 diffuse = mix(1.0 - ref, vec3(0.0), metallic) * baseColor / PI;
    float eps = 6e-8;
    float m = clamp(2.0 * (1.0 / (roughness * roughness)) - 2.0, eps, 1.0 / eps);
    vec3 specular = ref * pow(max(0.0, dot(normal, h)), m) * (m + 2.0) / (8.0 * PI);
    return (diffuse + specular) * max(0.0, dot(light, normal));
}

vec3 pal(float h) {
  vec3 col = vec3(0.5) + 0.5 * cos(TAU * (vec3(0,0.33,0.66) + h));
  return mix(col,vec3(1),0.1*floor(h));
}

vec3 render(vec3 ro, vec3 rd) {
  vec3 col = vec3(0);
  float t = 0;
  for(int i = 0; i < 100; i++) {
    vec3 p = ro + rd * t;
    vec4 m = map(p);
    float d = m.x;

    if (m.y == SOL) {
      t += d;
      if (d < 0.001) {
        vec3 n = normal(p);
        col += evalLight(p, n, -rd, normalize(vec3(1, 1, -1)), vec3(1), 0.7, 0.5) * pal(m.w) * m.z;
        break;
      }
    } else {
      t += abs(d) * 0.5 + 0.01;
      col += saturate(0.001 * pal(m.w) * m.z / abs(d));
    }
  }

  col = mix(vec3(0), col, exp(-0.1*t));

  return col;
}

void main(void) {
  vec2 uv = gl_FragCoord.xy / v2Resolution;
  uv -= 0.5;
  uv.x *= v2Resolution.x / v2Resolution.y;
  
  vec2 uv2 = gl_FragCoord.xy / v2Resolution;
  uv2.x *= v2Resolution.x / v2Resolution.y;

  beat = time * 132 / 60;
  beatTau = beat * TAU;
  beatPhase = phase(beat / 2);

  vec3 ro = vec3(0, 0, beat);
  float fl = 0.7;
  if (mod(beat + 8, 32) < 16) fl += cos(beatTau / 16);
  vec3 rd = vec3(uv, fl);
  rd = normalize(rd);

  if (mod(beat, 32) < 16)
  {
    rot(rd.xz, beatTau / 32);
    rot(rd.xy, beatTau / 32);
  }

  vec3 col = render(ro, rd);
  if (mod(beat, 4) < 1) col = vec3(1) - 10 * col;
  
  uv *= 2.5;
  if (isInsideTexture(texInercia2026, uv))
  {
    vec4 tex = getTexture(texInercia2026, uv);
    col += tex.rgb * tex.a;
  }
  out_color = vec4(col, 1);
}