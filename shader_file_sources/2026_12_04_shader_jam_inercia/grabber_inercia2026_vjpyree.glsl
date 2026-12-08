#version 410 core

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

layout(location = 0) out vec4 out_color; // out_color must be written in order to see anything

float T = fGlobalTime;

mat2 rot(float a) { float c = cos(a), s = sin(a); return mat2(c, -s, s, c); }


// -- Base MATHS

vec3 rgb2hsv(vec3 c)
{
  vec4 K = vec4(0., -1. / 3., 2. / 3., -1.);
  vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
  vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
  float d = q.x - min(q.w, q.y);
  float e = 1e-10;
  return vec3(abs(q.z + (q.w - q.y) / (6. * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c)
{
  vec3 p = abs(fract(c.xxx + vec3(1., 2. / 3., 1. / 3.)) * 6. - 3.);
  return c.z * mix(vec3(1.), clamp(p - 1., 0., 1.), c.y);
}

// -- Perlin

float perlin(vec3 p)
{
  vec3 i = floor(p);
  vec3 f = fract(p);
  f = f * f * (3. - 2. * f); // smoothstep fade
  vec4 a = dot(i, vec3(1., 57., 113.)) + vec4(0., 57., 113., 170.);
  vec4 h = mix(fract(sin(a) * 43758.5453), fract(sin(a + 1.) * 43758.5453), f.x);
  h.xy = mix(h.xz, h.yw, f.y);
  return mix(h.x, h.y, f.z) * 2. - 1.;
}

// fractal sum, 3 octaves
float fbm(vec3 p)
{
  return 0.5 * perlin(p) + 0.25 * perlin(p * 2.02 + 17.3) + 0.125 * perlin(p * 4.03 + 31.7);
}


// --- signed distance functions ---
float sdSphere(vec3 p, float r) { return length(p) - r; }
float sdBox(vec3 p, vec3 b) { vec3 q = abs(p) - b; return length(max(q, 0.)) + min(max(q.x, max(q.y, q.z)), 0.); }

vec3 palette( in float t, in vec3 a, in vec3 b, in vec3 c, in vec3 d )
{
    return a + b*cos( 6.283185*(c*t+d) );
}

// scene: returns distance in .x, material id in .y
vec3 map(vec3 p)
{
  float bass = texture(texFFTSmoothed, 0.01).r;
  float not_bass = texture(texFFTSmoothed, 0.41).r;

  // spinning rounded box that pulses with the bass
  vec3 q = p;
  q.xz *= rot(T * 0.5) * (bass*.1+1.);
  q.xy *= rot(T * 0.3);
  
  q.x += fbm(p*2.);
  
  // Box distort
  q.x += sin(p.x*10.)*.1;
  q.y += cos(p.x*10.3 + not_bass)*.1;
  
  
 
  float box = sdBox(q, vec3(0.2 + bass * 2.)) - 0.1;
  

  // sphere bobbing around it
  vec3 sp = p - vec3(sin(T) * 1.8, 0.2 + cos(T * 1.3) * 0.5, cos(T) * 1.8);
  
  float fire_step = smoothstep(0., 0.2, sp.y);
  sp.y += fbm(p*(1.+ fire_step)*(2.+fire_step) + bass)*fire_step;
  
  float sph = sdSphere(sp, 0.4 + bass);

  return box < sph ? vec3(box, 1., length(q)) : vec3(sph, 2., step(0., sp.y)*sp.y);
}

vec3 normal(vec3 p)
{
  vec2 e = vec2(0.001, 0.);
  return normalize(vec3(
    map(p + e.xyy).x - map(p - e.xyy).x,
    map(p + e.yxy).x - map(p - e.yxy).x,
    map(p + e.yyx).x - map(p - e.yyx).x));
}

// -- Bloom
vec3 bloom(vec2 fc)
{
  vec2 uv = fc / v2Resolution;
  vec2 px = vec2(v2Resolution.y / v2Resolution.x, 1.); // keep the rings round
  vec3 b = vec3(0.);
  for (int i = 0; i < 6; i++)
  {
    float a = float(i) * 1.0472; // 60 degrees
    b += max(texture(texPreviousFrame, uv + vec2(cos(a), sin(a)) * px * 0.01).rgb - 0.6, 0.);
    a += 0.5236; // outer ring offset by 30 degrees
    b += max(texture(texPreviousFrame, uv + vec2(cos(a), sin(a)) * px * 0.025).rgb - 0.6, 0.);
  }
  return b / 12.;
}

// returns distance travelled in .x, material in .y (-1 = miss)
vec3 march(vec3 ro, vec3 rd)
{
  float t = 0.;
  for (int i = 0; i < 128; i++)
  {
    vec3 h = map(ro + rd * t);
    if (h.x < 0.001) return vec3(t, h.y, h.z);
    t += h.x;
    if (t > 50.) break;
  }
  return vec3(t, -1., 0.);
}

void main(void)
{
  vec2 uv = (gl_FragCoord.xy - 0.5 * v2Resolution) / v2Resolution.y;
  float bass = texture(texFFTIntegrated, 0.01).r;
  float bass2 = texture(texFFTIntegrated, 0.021).r;
  
  // camera orbiting the origin
  vec3 ro = vec3(0., 1., -5.);
  ro.xz *= rot(T * 0.2);
  vec3 ta = vec3(0.);
  vec3 fw = normalize(ta - ro);
  vec3 ri = normalize(cross(vec3(0., 1., 0.), fw));
  vec3 up = cross(fw, ri);
  vec3 rd = normalize(fw * 1.5 + ri * uv.x + up * uv.y);
  
  vec3 hit = march(ro, rd);
  
  vec3 sky = palette(length(uv*0.1)-0.4 + hit.x*0.01, vec3(0.5, 0.5, 0.5), vec3(0.5, 0.5, 0.5), vec3(1.0, 0.7, 0.4), vec3(0.00, 0.15, 0.20))*0.2;
  sky = rgb2hsv(sky);
  sky.y *= 1.-length(uv)*0.25;
  //sky.x += 0.1 - sin(hit.x*0.009)*000.0001;
  sky.z = length(uv)*0.25;
  sky = hsv2rgb(sky);
  vec3 col = sky;
  
  // Inercia sample
  vec2 uv2 = uv;
  float quant = 150.;
  uv2.x = floor(uv.x*quant)/quant;
  vec4 inercia = texture(texInerciaBW, vec2(uv2.x*2.5 + hit.x*0.005, uv2.y*-10.));
  
  if (hit.y >= 0.)
  {
    vec3 p = ro + rd * hit.x;
    vec3 n = normal(p);
    vec3 ld = normalize(vec3(1., 2., -1.5));
    
    // Box Color
    float pal1_parm = smoothstep(0.2, 0.5, tan(bass*0.3));
    
    vec3 boxcol = palette(length(uv*2)*0.1 + pal1_parm*0.3 - fGlobalTime + bass*0.2 + hit.z, vec3(0.5, 0.5, 0.5), vec3(0.5, 0.5, 0.5), vec3(1., 1., 1.), vec3(0.00, 0.33, 0.67)) * 0.2;
    
    // Sphere Color
    float fire_noise = fbm(p*10.);
    vec3 scol = vec3(fire_noise*100. + 0.2, 0., 0.) * hit.z;
    
    
    vec3 alb = hit.y == 1. ? boxcol : scol;

    float dif = max(dot(n, ld), 0.);
    float amb = 0.5 + 0.5 * n.y;
    float spe = pow(max(dot(reflect(rd, n), ld), 0.), 32.);

    col = alb * (dif + 0.2 * amb) + spe * 0.5;
    col = mix(col, sky, 1. - exp(-0.002 * hit.x * hit.x)); // fog
    
    //col = inercia.rgb * 0.1;
  } else {
    col = inercia.rgb*0.2;
  }

  col = pow(col, vec3(0.3545)); // gamma
  col += bloom(gl_FragCoord.xy) * 1.5;
  
  out_color = vec4(col, 1.);
  
  
  // Debug
  //out_color = vec4(hit.x*0.005, hit.y*0.05, hit.z*1., 1.);
}
