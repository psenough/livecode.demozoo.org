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
uniform float fMidiKnob;

layout(r32ui) uniform coherent uimage2D[3] computeTex;
layout(r32ui) uniform coherent uimage2D[3] computeTexBack;

layout(location = 0) out vec4 out_color; // out_color must be written in order to see anything

float time = fGlobalTime;
float shade = 0., st= 450., pres=0.001, max_st = 64.;
mat2 rot (float a) { return mat2(cos(a), sin(a),-sin(a), cos(a));}
#define PI 3.141592f
#define ToRad PI / 180.0f
int id=0;
bool hit = false;
vec3 col = vec3 (0.1);
vec3 tex = vec3 (1.);

vec3 ro = vec3(0.,0.,5.);
vec3 pTarget= vec3(0.);

//////////////////
// Fixed data
//////////////////
vec3 ambCol;
vec3 lightDir;
vec3 k_wallsize = vec3(0.5,1.,0.1);

//////////////////
// Textures
//////////////////

vec2 getSphereUV(vec3 n) {
	float u = atan(n.z, n.x) / (2.0 * PI) + 0.5;
	float v = asin(n.y) / PI + 0.5;
	return vec2(u, v);
}

vec2 getBoxUV(vec3 p, vec3 n, vec3 boxSize)
{
	vec3 an = abs(n);
	vec2 uv = vec2(0.0);
	// Map based on dominant normal axis
	if (an.x > an.y && an.x > an.z)
	{
		uv = p.zy / boxSize.zy; // Hit left or right face yz
		if (n.x < 0.0) uv.x = -uv.x; // Mirror correction if needed
	}
	else
	{
		if (an.y > an.x && an.y > an.z)
		{
			uv = p.xz / boxSize.xz; // Hit top or bottom face
			//if (n.y < 0.0) uv.x = -uv.x;  // Espejo (opcional)
		}
		else
		{
			uv = p.xy / boxSize.xy; // Hit front or back face
			//if (n.z < 0.0) uv.x = -uv.x;  // Espejo (opcional)
		}
	}
	// Shift from [-1, 1] local range to [0, 1] UV range
	return uv * 0.5 + 0.5;
}

//////////////////
// 3D Primitives
//////////////////
float plane (vec3 p, vec3 n, float high)
{
	return dot(p,n) + high;
}

float box (vec3 p, vec3 size)
{
	vec3 q = abs(p) - size;
	return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0);
}

float boxpos (vec3 p, vec3 size, vec3 pos)
{
	vec3 q = abs(p-pos) - size;
	return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0);
}
float sp(vec3 p, float r)
{
	return length(p)-r;
}

vec4 getTexture(sampler2D sampler, vec2 uv){
     vec2 size = textureSize(sampler,0);
     float ratio = size.x/size.y;
     return texture(sampler,uv*vec2(-1.,-1.*ratio)-.5);
}


vec2 map (vec3 p, bool selfIlum)
{
	p.x = mod(p.x,6.0)-3.; // Infinity repeat
	if (mod(time,5) > 3) 
	{
		p.y = mod(p.y,6.0)-3.; // Infinity repeat
	}
	if (mod(time,5) > 1) 
	{
		p.z = mod(p.z,6.0)-3.; // Infinity repeat
	}
	vec2 r = vec2(1.,0.);
	vec3 pos=p;
	//pos.xz *= rot(time);
	//pos.xy *= rot(time);
	float A = min(r.x,box(pos,vec3(1.,1.,1.)));
	float B = min(r.x,sp(pos,1.));
	r.x = mix (A,B,mod(time,1.));
	if(r.x<pres){r.y = 0.;return r;}
	//pos.xz += vec2(1.,1.);
	pos.x += 2.*sin(time*3.);
	pos.z += 2.*cos(time*3.);
	r.x = min(r.x,sp(pos,1.));
	if(r.x<pres){r.y = 1.;return r;}
	pos.x = p.x + 4.*cos(PI/2+time*3.);
	pos.y = p.y + 4.*sin(PI/2+time*3.);
	A = min(r.x,box(pos,vec3(1.,1.,1.)));
	B = min(r.x,sp(pos,1.));
	r.x = mix (A,B,mod(-time,1.));
	if(r.x<pres){r.y = 1.;return r;}
	return r;
}

vec3 calcNormal(vec3 p)
{
	float h = 0.0001;
	vec2 k = vec2(1., -1.);
	return normalize(
		k.xyy * map(p + k.xyy * h,true).x +
		k.yyx * map(p + k.yyx * h,true).x +
		k.yxy * map(p + k.yxy * h,true).x +
		k.xxx * map(p + k.xxx * h,true).x
	);
}
	
float sdBox( vec2 p, vec2 size, vec2 pos )
{
	p-=pos;
	vec2 d = abs(p)-size;
	return length(max(d,0.0)) + min(max(d.x,d.y),0.0);
}

float sdRombo( vec2 p, vec2 size, vec2 pos )
{
	p-=pos;
	p*= rot(PI/4.);
	vec2 d = abs(p)-size;
	return length(max(d,0.0)) + min(max(d.x,d.y),0.0);
}
void TPMLogo( vec2 p2D, vec2 pos, float zoom, float angle)
{
	p2D -= pos;
	p2D *=rot(angle);
	float coll2D = 0.;
	float size = zoom;
	float offset = 2.*sqrt(2.*size*size)+(size/10.)*2.;
	// Zones negres
	coll2D = max(coll2D,-sdBox( p2D,vec2(offset/4.,offset/2.),vec2(-offset*0.75,offset/2.)));
	coll2D = max(coll2D,-sdBox( p2D,vec2(offset/2.,offset/4.),vec2(-offset*0.5,-offset*0.75)));
	coll2D = max(coll2D,-sdBox( p2D,vec2(offset/4.,offset/2.),vec2(offset*1.25,-offset*0.5)));
	coll2D = max(coll2D,-sdBox( p2D,vec2(offset/2.,offset/4.),vec2(offset*.5,offset*0.75)));
	if (coll2D>0.0)
	{
	   col = vec3(0.1);
	}
	coll2D = 0.;
	// Linea superior
	coll2D = max(coll2D,-sdRombo( p2D, vec2(size),vec2(-offset,offset)));
	coll2D = max(coll2D,-sdRombo( p2D, vec2(size),vec2(0.,offset)));
	coll2D = max(coll2D,-sdRombo( p2D, vec2(size),vec2(offset,offset)));
	// Linea inferior
	coll2D = max(coll2D,-sdRombo( p2D, vec2(size),vec2(-offset,0.)));
	coll2D = max(coll2D,-sdRombo( p2D, vec2(size),vec2(offset,0.)));
	// Linea inferior
	coll2D = max(coll2D,-sdRombo( p2D, vec2(size),vec2(-offset,-offset)));
	coll2D = max(coll2D,-sdRombo( p2D, vec2(size),vec2(0.,-offset)));
	coll2D = max(coll2D,-sdRombo( p2D, vec2(size),vec2(offset,-offset)));
	// Exteriors
	coll2D = max(coll2D,-sdRombo( p2D, vec2(size),vec2(-offset/2.,1.5*offset)));
	coll2D = max(coll2D,-sdRombo( p2D, vec2(size),vec2(offset*1.5,.5*offset)));
	coll2D = max(coll2D,-sdRombo( p2D, vec2(size),vec2(-offset*1.5,-.5*offset)));
	coll2D = max(coll2D,-sdRombo( p2D, vec2(size),vec2(offset*.5,-1.5*offset)));
	// Fer la resta
	float quad = max(0.,-sdBox( p2D, vec2(offset*1.5),vec2(0.)));
	//coll2D = quad;
	if (quad<=0.) coll2D = 0.;
	if (coll2D>0.0)
	{
	   col = vec3(0.9);
	}
}

void main(void)
{
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
	vec2 uv2d = uv;
	uv -= 0.5;
	uv /= vec2(v2Resolution.y / v2Resolution.x, 1);
	float offsett =  4.*texture(texFFT,0.0).r;
	col = getTexture(texInercia2026,vec2(-uv.x+offsett,uv.y+offsett)).rgb *0.4 + offsett/2.;
	//col = texture(texFFT,0.).rgb;
	
	// CAM
	pTarget = vec3(0.);
	ro = pTarget;
	if (mod(time,1) > 0.5)
	{
		ro.x = 3.+ pTarget.x +7. * abs(sin (time*1.));
		ro.y = pTarget.y +3.;
	}
	else
	{
	//	ro.y = 3.+ pTarget.y +5. * (cos (time*1.));
	//	ro.x = pTarget.x +3.;
		ro.z = mod(-time*10.,6.);
	}
	
	vec3 rp = ro;
	vec3 Cfrontal = normalize(pTarget-ro);
	vec3 Cleft = normalize(cross(Cfrontal,vec3(0.,1.,0.)));
	vec3 Cup = normalize(cross(Cleft,Cfrontal));
	
	vec3 rd = normalize(Cfrontal+Cleft*uv.x+Cup*uv.y);
	
	lightDir = normalize(ro);//normalize(vec3(.05, -.95, -0.05));

	vec2 r = vec2 (0.);
	vec3 normal;
	float dist = 0.0;
	for (float i=0.; i<st;++i)
	{
		r = map(rp,true);
		if (r.x < pres)
		{
			normal = calcNormal(rp);
			hit =true;
			shade=i/st;
			break;
		}
		dist += r.x;
		if (dist > max_st) break;
		rp += rd*r.x;
	}
	
	if (hit)
	{
		float diff = max(dot(normal,lightDir),0.0);
		float lightIntensity = 3.;
		float objShadow = diff * lightIntensity;		
		if(r.y == 0.)
		{
			vec2 uvtext = getBoxUV(rp, normal, vec3(1.0)) + vec2(0.,0.25);
			tex = vec3(0.62,0.6,0.34) * getTexture(texInercia2026,uvtext).rgb;
			col = (ambCol * 1.5 + objShadow) * tex;
		}
		if(r.y == 1.)
		{
			vec2 uvtext = getSphereUV(normal)*0.5;
			tex = vec3(0.62,0.6,0.34) * getTexture(texInerciaID,uvtext).rgb;
			
			col = (ambCol * 1.5 + objShadow) * tex;
		}		
		
		col = clamp(col * vec3(1.*sqrt(1.-shade*1.)),vec3(0.),vec3(1.));
	}

	// Nou Logo TPM
	vec2 p2D = uv;
	vec2 posTPM = vec2(0.,0.);
	TPMLogo( p2D, posTPM, 0.1, 0.);
	
	
	
	col = clamp (col,vec3(0.),vec3(1.));
	float mixer =.5;
	if (mod(time,3) > 1.5)
	{
		mixer = 1.;
	}
	else
	{
		mixer = 0.25;
	}
		
	col = mix(texture(texPreviousFrame,uv2d).rgb,col,mixer);
	float changecolor = mod(time,3);
	if (changecolor > 1)
	{
		vec3 colO = col;
		col.r = (colO.r+colO.g)/2.;
		col.g = (colO.g+colO.b)/2.;
		col.b = (colO.r+colO.b)/2.;
		col = clamp (col,vec3(0.),vec3(1.));
	}
	if (changecolor > 2)
	{
		vec3 colO = col;
		col.r = (colO.g+colO.b)/2.;
		col.g = (colO.r+colO.b)/2.;
		col.b = (colO.r+colO.g)/2.;
		col = clamp (col,vec3(0.),vec3(1.));
	}
	col = col + vec3(1.7)*offsett;
	
	float grain = fract(sin(offsett * 127.1) * 43758.5453);
	col += 0.10 * vec3(grain);	
	
	out_color = vec4(col,1.0);
}