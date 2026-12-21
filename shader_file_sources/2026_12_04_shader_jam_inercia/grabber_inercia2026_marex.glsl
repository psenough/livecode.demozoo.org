#version 330 core

out vec4 out_color;

uniform vec2 v2Resolution;
uniform float fGlobalTime;
uniform sampler2D texPreviousFrame;

float ti = fGlobalTime,n1,n2,n3,n4;

vec3 hash3(vec3 p)
{
    uvec3 q = floatBitsToUint(p);
    q = ((q>>16u)^q.yzx)*1111111111u;
    q = ((q>>16u)^q.yzx)*1111111111u;
    q = ((q>>16u)^q.yzx)*1111111111u;
    return vec3(q)/float(-1U);
}

mat2 r2d(float r){return mat2(cos(r),-sin(r),sin(r),cos(r));}

#define bul(x) exp(-abs((mod(x+ti*10,20)-10.)))*.4;

float mc(float z, float m1, float m2, float time){return clamp(cos(z*m1+ti*time)*m2,-.25,.25);}

vec3 hash3(vec2 n){return fract(2345.237527357*sin(dot(n,vec2(1.,113.0))+vec3(0,1,2)));}

float sdf(vec3 p)
{
    p.x += sin(p.z/20)*10;
    p.y += sin(p.z/10-ti*.2)*2;
    
    vec3 p3 = p-2.5;
    
    p3.xy *= r2d(p3.z/10-ti);
    
    p3.xy = abs(p3.xy)-.75;
    
    float su = length(p3.xy)-sin(p3.z*2.+ti*5.)*.1-.2-bul(p.z);
    
    p.z = mod(p.z-ti*5.,50.)-25;
    
    for(float i = 0; i++<5.;)
    {
        p = abs(p-vec3(2.5,2.5,0))-5.-sin(p.y)/4.;
    }
    
    
    p.xz *= r2d(p.y*.4-ti/2.);
    p.xz += sin(p.y/20.);
    
    vec3 p2 = p;
    
    p.xz = abs(p.xz)-.5+hash3(floor(p.xy*2.)).x;
    
    float sp = length(p.xz)-1.-  hash3(floor(p*2.)).x;
    sp*=.9;
    
    sp = min(-p2.y+1.-hash3(floor(p*2.-ti*2.)).y,sp);
    
    float so = p2.y;
    
    #define nn(s) .1/(s*s*40.+.1)
    n1 += nn(sp);
    n2 += nn(su);
    sp = min(su*.5,sp);
    
    return sp;
}

void main()
{
    
    vec2 uv = (gl_FragCoord.xy/v2Resolution.xy-.5)/vec2(v2Resolution.y/v2Resolution.x,1.),uv2 = uv;
    
    float bz = mc(ti, .1, .5, .2);
    
    uv = mix(uv*r2d(ti/4.),uv,bz);
    
    vec3 ro = mix(vec3(0,2.5,5.),vec3(2.5,0.,5.),bz);
    ro += mix(hash3(uv),vec3(0.),length(uv)+1.)*.1;
    ro.y -= sin(ro.z/10-ti)*2;//p.y += sin(p.z/20-ti*.2)*5;
    //ro.xz *= r2d(ti/4.);
    
    vec3 target = mix(vec3(2.5,3.,0.), vec3(2.5,1.,0.),bz);
    target.y -= sin(target.z/10-ti)+.5;
    
    vec3 fr = normalize(target-ro);
    vec3 ri = normalize(cross(fr,vec3(sin(ti/5.),1,0)));
    vec3 up = normalize(cross(ri,fr));
    vec3 rd = normalize(ri*uv.x+up*uv.y+fr);
    
    float t = 0.;
    
    for(int i = 0; i<128; i++)
    {
        float d = sdf(ro+rd*t);
        if(d<.001||t>200.)break;
        t+=d;
        
    }
    
    vec3 p = ro+rd*t;
    
    float pat = ceil(sin(uv2.y*4.5+3.1415/2.));
    
    float bull = bul(p.z);
    
    out_color = vec4(n1*.05+n2*.01)/pat;

}
