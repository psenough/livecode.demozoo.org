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

/* Calculated values for all functions */
float time = 0.0;
float beat = 0.0;
float bar = 0.0;
float fft = 0.0;
float fftI = 0.0;
float fftS = 0.0;

/* Utility functions */

float sunshafts( vec2 uv, vec2 center, float stepSize )
{
  float sum = 0.0;
  vec2 stepUv = ( uv - center) / 256.0 * stepSize;
  for(int i =0; i < 256.0; i++){
    float a = texture(texPreviousFrame, uv).a;
    sum += a * smoothstep(0.0,0.5, a);
    uv -= stepUv;
  }
  return sum/256.0;
}


vec2 kaleidoscope( vec2 uv, float amount, float slices, float rotation, float zoom)
{
  float radius = length(uv)/zoom;
  float angle = atan( uv.y, uv.x) - rotation;
  float sliceAngle = 6.2831853718 / max(floor(slices+0.5),2.0);
  float foldedAngle = abs(mod(angle,sliceAngle) - sliceAngle*0.5);
  vec2 folded = radius * vec2(
    cos(foldedAngle+rotation),
    sin(foldedAngle+rotation)
  );
  vec2 kUv = uv + folded;
  return mix(uv, kUv, amount);
}

vec3 getcam( vec3 from, vec3 to, vec2 uv, float fov)
{
  vec3 forward = normalize(to - from);
  vec3 right = normalize( cross(vec3(0,1,0), forward));
  vec3 up = normalize(cross(forward, right));
  return normalize( forward*fov + uv.x * right + uv.y * up );
}

float smin( float a, float b, float k)
{
  float h = clamp(0.5 + 0.5*(b-a)/k,0.0, 1.0);
  return mix(b,a,h)-k*h*(1.0-h);
}

/* SDF functions */
float sphere(vec3 p, float radius) 
{
  return length(p) -radius;
}

float HexPrism( vec3 p, vec2 h )
{
  const vec3 k = vec3(-0.8660254, 0.5, 0.57735);
  p = abs(p);
  p.xy -= 2.0*min(dot(k.xy, p.xy), 0.0)*k.xy;
  vec2 d = vec2(
       length(p.xy-vec2(clamp(p.x,-k.z*h.x,k.z*h.x), h.x))*sign(p.y-h.x),
       p.z-h.y );
  return min(max(d.x,d.y),0.0) + length(max(d,0.0));
}

float ground( vec3 p, float h) 
{
  return p.y-h;
}

vec3 repeat(vec3 p, vec3 c)
{
  return mod(p+0.5*c, c)-0.5*c;
}

/* Mapping */
float getShape( vec3 p, float phase )
{
  float s = sphere( p, 0.5);
  float hp = HexPrism(p, vec2(0.5,0.4));
  return mix(s,hp, phase);
}

vec3 map( vec3 p )
{
  vec3 pS1 = repeat(p, vec3(5.5, 5.5, 5.5));
  
  
  float t1 = time*0.1 + fftI*1.2;
  vec3 ps1Off = vec3( 
    sin(t1),
    sin(t1*0.4),
    sin(t1*-1.2)
  ) * 0.4;
  t1 += fftI*0.2;
  vec3 ps2Off = vec3( 
    sin(-0.6*t1),
    sin(t1*0.2),
    sin(t1*-1.45)
  )*0.4;
  t1 += fftI*0.2;
  vec3 ps3Off = vec3( 
    sin(t1*0.9),
    sin(t1*0.2),
    sin(t1*-0.2)
  )*0.4;
  
  float s1 = getShape(pS1 + ps1Off, sin(bar));
  float s2 = getShape(pS1 + ps2Off, sin(bar*1.5));
  float s3 = getShape(pS1 + ps3Off, sin(bar*2.75));
  
  s1 = smin(s1,s2,0.2);
  s1 = smin(s1,s3,0.2);
  
  float g1 = ground( p, 0.0);
  s1 = smin(s1,g1,0.1);
  
  return vec3(s1, 1.0, 0.0);
}

/* Marching */
vec3 march( vec3 from, vec3 rd, out vec3 p, out float travel)
{
  float mindist = 999.9;
  travel = 0.0;
  for(int i = 0; i < 100; i++)
  {
    p = from + rd*travel;
    vec3 res = map(p);
    travel += res.x;
    mindist = min(mindist, res.x);
    if(res.x < 0.001) {
      res.z = mindist;
      return res;
    }
    if(travel > 50.0){
      travel = 50.0;
      return vec3(-1.0, -1.0, mindist);
    }
  }
  return vec3(-1.0, -1.0, mindist);
}

/* lighting */
vec3 normal( vec3 p)
{
  vec3 c = map(p);
  vec2 e = vec2(0.01, 0.0);
  return normalize( vec3(
    map( p +e.xyy).x,
    map( p +e.yxy).x,
    map( p +e.yyx).x
  )-c.x );
}


/* main loop */
void main(void)
{
  time = fGlobalTime*0.5;
  fftI = texture( texFFTIntegrated, 0.05).r + texture( texFFTIntegrated, 0.1).r + texture( texFFTIntegrated, 0.2).r;
  fftI/=5.0;
  fftS = texture( texFFTSmoothed, 0.05).r + texture( texFFTSmoothed, 0.1).r + texture( texFFTSmoothed, 0.2).r;
  beat = time * 124.0 / 60.0;
  bar = floor(beat / 4.0);
  
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
  vec2 ouv = uv;
  
	uv -= vec2(sin(bar)*0.25+ 0.5,sin(bar*1.78)*0.25+ 0.5);
  //uv -=0.5;
	uv /= vec2(v2Resolution.y / v2Resolution.x, 1);

  
  //vec2 kaleidoscope( vec2 uv, float amount, float slices, float rotation, float zoom)
  float kAmount = 7.5 + sin(fftI)*7.5;
  float kSlices = round(sin(fftI)*15.0)+2.0;  
  uv = kaleidoscope(uv, kAmount, kSlices, time+sin(fftI), 1.0);
  uv = kaleidoscope(uv, kSlices, kAmount, time+sin(-fftI*0.3), 1.0);
  
  vec4 c = vec4(0.0);
	
  float fov = 1.75;
  vec3 cam = vec3(
    sin(time)*2.0,
    4.0 + sin(time)*0.5,
    time
  );
  vec3 target = vec3( 
    0,
    0,
    time+1.5
  );
  
  vec3 raydir = getcam( cam, target, uv, fov);
  vec3 hit = cam;
  float travel = 0.75;
  vec3 res = march( cam, raydir, hit, travel );
  
  vec3 n = normal(hit);
  
  /* Materials */
  if( res.y < -0.5 )
  {
      // Sky 
  }
  else if(res.y < 0.5){
      // Ground
  }
  else if(res.y < 1.5){
      // objects 
    float hint = smoothstep(0.01, 0.05, hit.y);
    
    vec3 ballc = vec3(
      abs(sin(fftI*0.5+n.y)),
      abs(sin(fftI*0.3+n.x)),
      abs(sin(fftI*0.221+n.z))
    );
    vec3 groundc = vec3(0.3,0.2,0.2)*0.2;
    c.rgb = mix(groundc, ballc, hint);
    
    // lasers
    float intensity = smoothstep(0.005,0.15, fftS)*0.05;
    c += (0.02+intensity) / length( sin(time*0.01 + fftI*5.0+ hit.x*1.0)) ;
    c += (0.02+intensity) / length( sin(time*0.01 + fftI*5.0+ hit.z*0.5)) ;
    
  }
  
//  c.rgb =vec3(length(c.rgb)*0.75);
  
  c.a = smoothstep( 0.8, 1.5, length(c.rgb));
  
  //float sunshafts( vec2 uv, vec2 center, float stepSize )
  c.rgb += sunshafts(ouv, vec2(
    0.5 + sin(fftI)*0.4 * sin(fftI*2.42), 
    0.5 + cos(fftI)*0.4 * sin(fftI*0.42)
  ), 0.3)*5.0 * vec3(
    sin(time*0.4),
    sin(time*0.24),
    sin(time*0.64)
   ) * sin(fftI);
  
  
  
  
  ouv -=0.5;
  ouv *= 1.15 - fftS*0.15;
  ouv +=0.5;
  vec3 prev = texture( texPreviousFrame, ouv).rgb;
  c.rgb = mix(c.rgb, c.rgb+prev*0.5, smoothstep(0.0, 0.02, fftS));
  
  
  float bm = mod(bar,4.0);
  if(bm < 1.0) c.rgb = c.grb;
  else if(bm < 2.0) c.rgb = c.brg;
  else if(bm < 3.0) c.rgb = c.rbg;
  
  
  
  
  c.rgb = vec3(1.0) - c.rgb;
  
  //vec2 kaleidoscope( vec2 uv, float amount, float slices, float rotation, float zoom)
  
  c.rg = kaleidoscope(c.rb, 1.0, 3.0, time, 1.5);
  c.br = kaleidoscope(c.br, 1.0, 6.0, time*0.5, .5);
  c.rg = kaleidoscope(c.rg, 1.0, 4.0, time*0.25, 1.0);
    
  
  
  out_color =c * (0.01+smoothstep(0.001, 0.1,fftS)*1.0);
}