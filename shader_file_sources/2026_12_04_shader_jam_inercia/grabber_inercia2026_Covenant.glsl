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

#define MAX_STEPS 500
#define MAX_DIST 100
#define EPSILON 1e-3
#define DIST_SCALE 0.1
#define NEPSILON 1e-1

float get_beat()
{
  float bpm = 140;
  float spb = 60 / bpm;
  float p = 1 - (mod(fGlobalTime, spb) / spb);
  
  return p;
}

struct Material
{
  vec3 color;
};

Material make_material(vec3 color)
{
  Material ret;
  ret.color = color;
  
  return ret;
}

struct Hit
{
  float dist;
  vec3 normal;
  Material material;
};

Hit make_hit(float dist, Material material)
{
  Hit ret;
  ret.dist = dist;
  ret.material = material;
  return ret;
}

Hit sdf_sphere(vec3 p, vec3 c, float r, Material mat)
{
  return make_hit(length(p-c)-r, mat);
}

Hit sdf_box(vec3 p, vec3 hs, Material material)
{
  vec3 q = abs(p) - hs;
  return make_hit(length(max(q,0.0)) + min(max(q.x,max(q.y,q.z)),0.0), material);
}

Hit sdf_gyroid(vec3 p, Material mat)
{
  float d = dot(cos(p * (0.1 + 0.05 * sin(fGlobalTime * 0.1))), sin(p.xyz + (0.2 + 0.1 * sin(fGlobalTime * 0.25))));
  
  d = d - 0.1 * get_beat() + 1;
  
  return  make_hit(d, mat);
}

vec3 rot(vec3 p, vec3 axis, float ang)
{
  vec3 par = axis * dot(p, axis);
  vec3 perp = par - p;
  
  return par + perp * cos(ang) + cross(axis, perp) * sin(ang);
}

Hit sdf_subtract(Hit h1, Hit h2)
{
  float d = max(h1.dist, -h2.dist);
  
  return make_hit(d, h1.material);
}

Hit sdf(vec3 p)
{
  //p = rot(p, normalize(vec3(1,0.7,0.3)), 0.2 * fGlobalTime);
  
  //return sdf_sphere(p, vec3(0,0,0), 1, make_material(vec3(1,1,0.5)));
  //Hit gyroid_hit = sdf_gyroid(p, make_material(vec3(1,1,0.5)));
  
  //return sdf_subtract(gyroid_hit, sdf_sphere(p, vec3(0,0,0), 20, make_material(vec3(0,0,0))));
  
  vec3 p2 = mod(p.xyz, 2.0) - 0.5 * 2;  
  //vec3 p2 = p;
  
  Hit hit1 = sdf_sphere(p2, vec3(0,0,0), 1.4, make_material(vec3(1, 1, 0)));
  Hit hit2 = sdf_box(p2, vec3(1,1,1), make_material(vec3(1, 1, 0)));
  
  return sdf_subtract(hit2, hit1);
  return hit2;
}

vec3 calc_normal(vec3 p, float base_dist)
{
  float d1 = sdf(p+vec3(NEPSILON, 0, 0)).dist - base_dist;
  float d2 = sdf(p+vec3(0, NEPSILON, 0)).dist - base_dist;
  float d3 = sdf(p+vec3(0, 0, NEPSILON)).dist - base_dist;
  
  return normalize(vec3(d1,d2,d3));
}

float fresnel(vec3 n, vec3 rd, float f0)
{
  float cos_theta = dot(n, -rd);
  
  return f0 + (1 - f0) * pow(1 - cos_theta, 2);
}

vec3 flat_figure(vec3 p)
{
/*  float r = length(p.xy - vec2(0.5, 0.5));
  float v = r;
  if (v > 0.3) v = 0;
  else v = 1 - v;
  
  return vec3(v,v,v);*/
  
  return vec3(0,0,0);
}

vec3 get_light_dir()
{
  return normalize(vec3(1, -0.5, 0.4));
}

void main(void)
{
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
  vec2 screenUV = uv;
	uv -= 0.5;
	uv /= vec2(v2Resolution.y / v2Resolution.x, 1);
  
  vec3 ro = vec3(fGlobalTime,1,-9);
  vec3 rd = vec3(uv.xy, 1);
  vec3 p = ro;
  float td = 0.0;
  vec3 c=vec3(0);
  bool has_hit = false;
  
  for (int i = 0; i < MAX_STEPS; i++)
  {
    if (td > MAX_DIST) break;
    
    Hit hit = sdf(p);
    
    if (hit.dist < EPSILON)
    {
      hit.normal = calc_normal(p, hit.dist);
      //c = hit.normal * 0.5 + 0.5; //hit.material.color;
      vec3 ld = get_light_dir();
      float specular = pow(dot(-rd, reflect(ld, hit.normal)), 2);
      float diffuse = max(0, abs(dot(hit.normal, ld)));
      //c = vec3(diffuse, specular, 0); 
      c = vec3(diffuse);
      //c = vec3(fract(td/5.0f), fract(td/10.0f), fract(td/2.0f)) * vec3(fresnel(hit.normal, rd, 0.1));
      has_hit = true;
      break;
    }
    
    p += rd * hit.dist * DIST_SCALE;
    td += hit.dist * DIST_SCALE;
  }
   
  if (!has_hit)
  {
    rd = rot(rd, normalize(vec3(1,0.7,0.3)), 0.2 * fGlobalTime);
    vec2 back_uv = vec2(0.5 + atan(rd.z, rd.x) / 6.28, 0.5 + asin(rd.y) / 3.14);
    
    c = flat_figure(vec3(fract(back_uv * 50), fGlobalTime));
  }
  
  /*if (screenUV.y < 0.1)
  {
    c = vec3(0,0,0);
    float v = 0.1 * texture(texFFT, uv.x).r;
    
    if (screenUV.y < v) c = vec3(1,1,0);
  }*/
  
	out_color = vec4(c.xyz, 1);
}