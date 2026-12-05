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
uniform sampler2D texInerciaID;
uniform sampler2D texInerciaBW;
uniform sampler2D texInerciaID_t;
uniform sampler2D texInerciaBW_t;
uniform sampler2D texNoise;
uniform sampler2D texTex1;
uniform sampler2D texTex2;
uniform sampler2D texTex3;
uniform sampler2D texTex4;

layout(r32ui) uniform coherent uimage2D[3] computeTex;
layout(r32ui) uniform coherent uimage2D[3] computeTexBack;

layout(location = 0) out vec4 out_color; // out_color must be written in order to see anything
float bpm = 125*fGlobalTime/60;

vec3 erot(vec3 p,vec3 ax,float t){return mix(dot(ax,p)*ax,p,cos(t))+cross(ax,p)*sin(t);}
vec3 hash3d(vec3 p){
    uvec3 q= floatBitsToUint(p);
    q+=((q>>16u)^q.yzx)*1111111111u;
    q+=((q>>15u)^q.zxy)*1111111111u;
    q+=((q>>16u)^q.yzx)*1111111111u;
  return vec3(q)/float(-1u);

}
vec3 stepNoise(float t,float n){
     return mix(hash3d(vec3(floor(t),-1U,123465798)),hash3d(vec3(floor(t+1),-1U,123465798)),smoothstep(.5-n,.5+n,fract(t)));
  }
vec3 stepTime ;
vec3 iso(vec3 p){

      p =erot(p,vec3(1,0,0),tan(cos(-1)));
      p = erot(p,vec3(0,-1,0),.785+stepTime.x*6.28);
  return p;
 }
 vec3 riso(vec3 p){
     p = erot(p,vec3(0,-1,0),-(.785+stepTime.x*6.28));
      p =erot(p,vec3(1,0,0),-tan(cos(-1)));
    
  return p;
 }
 vec2 toBuf(vec3 p){
   
     p= riso(p)/2;
    
    vec2 rx=vec2(v2Resolution.x/v2Resolution.y,1.);
    return (p.xy+.5*rx)/rx*v2Resolution.xy ; 
  }
void set(vec2 p,vec3 c){for(int i=0;i<3;i++)imageAtomicAdd(computeTex[i],ivec2(p),int(c[i]*2048));}
vec3 get(vec2 p){
      vec3 c= vec3(0);
      for(int i=0;i<3;i++){c[i]=imageLoad(computeTexBack[i],ivec2(p)).x;}
        return c/2048.;
  }

  // Alternative totetmatt
   mat3 orth(vec3 z){
       z = normalize(z);
       vec3 up = normalize(vec3(z.z,0.,-z.x));
       return mat3(up,normalize(cross(z,up)),z);
   }
  vec3 cyclicNoise( vec3 p, float pump ) {
    vec4 sum = vec4( 0.0 );
    mat3 basis = orth( vec3( -1.0, 2.0, -3.0 ) );
    
    for ( int i = 0; i < 5; i ++ ) {
      p *= basis;
      p += sin( p.yzx );
      sum += vec4(
        cross( cos( p ), sin( p.zxy ) ),
        1.0
      );
      sum *= pump;
      p *= 2.0;
    }
    
    return sum.xyz / sum.w;
  }
#define _0 0
#define _1 1
#define _2 2
#define _3 3
#define _4 4
#define _5 5
#define _6 6
#define _7 7
#define _8 8
#define _9 9
#define _SPACE 10
#define _A 11
#define _B 12
#define _C 13
#define _D 14
#define _E 15
#define _F 16
#define _G 17
#define _H 18
#define _I 19
#define _J 20
#define _K 21
#define _L 22
#define _M 23
#define _N 24
#define _O 25
#define _P 26
#define _Q 27
#define _R 28
#define _S 29
#define _T 30
#define _U 31
#define _V 32
#define _W 33
#define _X 34
#define _Y 35
#define _Z 36
ivec2 font_data[37] = ivec2[](
    ivec2(0x7e91897e,0x00000000), //0
    ivec2(0x01ff4121,0x00000000), //1
    ivec2(0x71898543,0x00000000), //2
    ivec2(0x6e919142,0x00000000), //3
    ivec2(0x08ff4838,0x00000000), //4
    ivec2(0x8e9191f2,0x00000000), //5
    ivec2(0x0e91916e,0x00000000), //6
    ivec2(0xc0b08f80,0x00000000), //7
    ivec2(0x6e91916e,0x00000000), //8
    ivec2(0x6e919162,0x00000000), //9
    ivec2(0x00000000,0x00000000), //space
    ivec2(0x7f88887f,0x00000000), //A
    ivec2(0x6e9191ff,0x00000000), //B
    ivec2(0x4281817e,0x00000000), //C
    ivec2(0x7e8181ff,0x00000000), //D
    ivec2(0x919191ff,0x00000000), //E
    ivec2(0x909090ff,0x00000000), //F
    ivec2(0x4685817e,0x00000000), //G
    ivec2(0xff1010ff,0x00000000), //H
    ivec2(0x0081ff81,0x00000000), //I
    ivec2(0x80fe8182,0x00000000), //J
    ivec2(0x413608ff,0x00000000), //K
    ivec2(0x010101ff,0x00000000), //L
    ivec2(0x601060ff,0x000000ff), //M
    ivec2(0x0c1060ff,0x000000ff), //N
    ivec2(0x7e81817e,0x00000000), //O
    ivec2(0x609090ff,0x00000000), //P
    ivec2(0x7f83817e,0x00000001), //Q
    ivec2(0x619698ff,0x00000000), //R
    ivec2(0x4e919162,0x00000000), //S
    ivec2(0x80ff8080,0x00000080), //T
    ivec2(0xfe0101fe,0x00000000), //U
    ivec2(0x0e010ef0,0x000000f0), //V
    ivec2(0x031c03fc,0x000000fc), //W
    ivec2(0x340834c3,0x000000c3), //X
    ivec2(0x300f30c0,0x000000c0), //Y
    ivec2(0xe1918d83,0x00000081) //Z
);
struct Grid{vec3 cell,hash,size,n;float d;};
Grid grid;
void doGrid(vec3 ro,vec3 rd,vec3 size){
      grid.cell = floor((ro+rd*.001)/size+.5)*size;
      grid.cell.y = 0;
  grid.hash = hash3d(grid.cell);
      vec3 s= -(ro-grid.cell)/rd;
     s += abs(.5*size/rd);
     grid.d= min(s.x,min(s.y,s.z));
  
  
     grid.n=-step(s,vec3(grid.d))*sign(rd);
  }


vec3 font(vec2 uv,int id){
    vec2 uv1 = uv;
    uv = uv * 8.0;
    ivec2 texel = ivec2(uv);
    int bit_offset = texel.x * 8 + texel.y;

    int s,t;
    s = font_data[id].x;
    t = font_data[id].y;

    int tex = 0;
    
    if(bit_offset <= 31){
        s = s >> bit_offset;
        s = s & 0x00000001;
        tex = s;
    }
    else{
        t = t >> (bit_offset - 32);
        t = t & 0x00000001;
        tex = t;
    }

    tex = (abs(uv1.x - 0.5) < 0.5 && abs(uv1.y - 0.5) < 0.5) ? tex : 0;
    return vec3(tex); 
}
float opExtrusion(  vec3 p, float d,  float h )
{

  vec2 w = vec2( d, abs(p.z) - h );
  return min(max(w.x,w.y),0.0) + length(max(w,0.0));
}
vec4 getTexture(sampler2D sampler, vec2 uv){
     vec2 size = textureSize(sampler,0);
     float ratio = size.x/size.y;
     return texture(sampler,clamp(uv*vec2(1.,-1.*ratio),-.5,.5)-.5)*vec4(1,1,1,1*step(abs(uv.y),.5/ratio)*step(abs(uv.x),.5));
}
sampler2D trot(float offset){
    float m = mod(bpm+offset,5);
    if(m<1)return texInercia2026;
    if(m<2)return texInerciaID;
    if(m<3)return texInerciaBW;
    if(m<4)return texInerciaID_t;
    if(m<5)return texInerciaBW_t;
}
vec4 intro(vec2 uv){
  
  float tt= texture(texFFTSmoothed,mix(.1,.3,atan(uv.x,uv.y)/6.28+.5)).r;
   vec3 zz = vec3(1)*step(length(uv)-.3,sqrt(tt))*sqrt(tt);
  uv*=1+exp(-3*fract(bpm*.125));
  vec3 nrnd = hash3d(vec3(floor(uv.xx*50),bpm));
   uv.y+=bpm*.125;

   vec2 id = floor(uv);
     vec3 rnd = hash3d(vec3(id.yy,-1u));
  if(rnd.x<.5)uv*=2; id = floor(uv);
  if(rnd.y<.5)uv*=2; id = floor(uv);
   if(rnd.z<.5)uv*=2; id = floor(uv);
   uv.x += sign(mod(id.y,2)-.5)*bpm*.25;
   id = floor(uv);
    rnd = hash3d(vec3(id,-1u)+rnd);
  uv= fract(uv)-.5;
  vec4 col =vec4(0);
        vec4 txt = getTexture(trot(floor(rnd.x*20)/4+nrnd.x*.5),uv);
  col.rgb = mix(col.rgb,sqrt(txt.rgb),txt.a);
   col=rnd.x<.9? col+dFdx(col)*vec4(-1,1,1,1)+dFdy(col)*vec4(-1,1,1,1):+dFdx(col)*vec4(-1,1,1,1)+dFdy(col)*vec4(-1,1,1,1);
  zz=mix(vec3(.9,.2,.2)*.1,vec3(.2,.9,.23),zz*4);
    col.rgb = mix(col.rgb,zz,zz.g*10);
   return col;
}
float msg(vec3 hp){
  float d = 100.;
  hp*=1.;
  hp.y += sin(hp.x+bpm)*.1;
    hp.x +=.5;
  d=min(d, opExtrusion(hp,.01-.01*font(hp.xy*3-vec2(0,1)*texture(texFFTSmoothed,.1).r*50,_H).x,.02));
   hp.x -=.2;
   d=min(d, opExtrusion(hp,.01-.01*font(hp.xy*3-vec2(0,1)*texture(texFFTSmoothed,.2).r*50,_B).x,.02));
    hp.x -=.2;
   d=min(d, opExtrusion(hp,.01-.01*font(hp.xy*3-vec2(0,1)*texture(texFFTSmoothed,.25).r*50,_D).x,.02));
    hp.x -=.4;
   d=min(d, opExtrusion(hp,.01-.01*font(hp.xy*3-vec2(0,1)*texture(texFFTSmoothed,.33).r*50,_Z).x,.02));
    hp.x -=.2;
   d=min(d, opExtrusion(hp,.01-.01*font(hp.xy*3-vec2(0,1)*texture(texFFTSmoothed,.4).r*50,_0).x,.02));
    hp.x -=.2;
   d=min(d, opExtrusion(hp,.01-.01*font(hp.xy*3-vec2(0,1)*texture(texFFTSmoothed,.5).r*50,_R).x,.02));
    hp.x -=.2;
   d=min(d, opExtrusion(hp,.01-.01*font(hp.xy*3-vec2(0,1)*texture(texFFTSmoothed,.3).r*50,_G).x,.02));
  return d;
  
}
float box(vec3 p,vec3 b){p=abs(p)-b;return length(max(vec3(0),p))+min(0.,max(p.x,max(p.y,p.z)));}
float box2(vec2 p,vec2 b){p=abs(p)-b;return length(max(vec2(0),p))+min(0.,max(p.x,p.y));}
int INERCIA[]={_I,_N,_E,_R,_C,_I,_A,_SPACE};
vec3 tp;
vec2 sdf(vec3 p){
    vec3 hp=p;
  hp=erot(hp,normalize(stepNoise(-bpm,.3)-.5),6.28*exp(-3*fract(bpm)));
    vec2 h;
    h.x = length(hp.xy)-.2;
    h.x = msg(hp);
    h.y= 1;;
  
   tp=p-grid.cell;
  tp.y+=.25;
    vec2 t;
  t.x = box(tp,vec3(.24));
  
 //tp.y -= exp(-3*fract(+texture(texFFTIntegrated,mix(.1,.3,grid.hash.z)).r*.5+grid.hash.y));
  t.y =2.;
  tp=tp.xzy;
 
  t.x = opExtrusion(tp,.001-.001*font(tp.xy*4+.5,int(10*exp(-4*fract(bpm)))+INERCIA[int(grid.cell.x*2-2+grid.cell.z*2)%8]).x,.05);
  h =t.x <h.x ? t:h;
  
   tp=p-grid.cell;
  tp.y+=.35;
  t.x = box(tp,vec3(.24,.1,.24));
  t.y= 6.;
   h =t.x <h.x ? t:h;
    return h;
}
#define q(s) s*sdf(p+s).x
vec3 norm(vec3 p,float ee){vec2 e=vec2(-ee,ee);return normalize(q(e.xyy)+q(e.yxy)+q(e.yyx)+q(e.xxx));}

void main(void)
{
    vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
    uv -= 0.5;
    uv /= vec2(v2Resolution.y / v2Resolution.x, 1);

   stepTime =  stepNoise(bpm*.5+hash3d(uv.xyy).x*.1*abs(uv.y),.3);;
  vec3 col = vec3(0);
  
  
  vec3 ro=vec3(uv,-2)*2;vec3 rd=vec3(0,0,1);
  
  vec3 rp=ro;
 
  vec3 light =vec3(1.,2.,-3.);
  vec2 d;
  float rl=0;;
  float glen=0.;
  vec3 acc=vec3(0);
  for(float i=0;i++<199;){
      
      rp=iso(rp);
    if(glen <=rl){
          doGrid(rp,iso(rd),vec3(.5));
          glen +=grid.d;
        }
        
      d = sdf(rp);
        if(d.y==1){
           acc+=vec3(1.)*exp(-abs(d.x))/120;
           
          }
      if(d.x<.001)break;
      rl=min(rl+d.x,glen);
     rp=ro+rd*rl;
   }
   if(d.x<.001){
      vec3 n = norm(rp,.001); 
      vec3 ld= normalize(light-rp);
      float dif = pow((1+dot(ld,n))/2,2);
       float spc = pow(max(0,dot(reflect(ld,n),rd)),32);
       col = vec3(1.)*dif+spc;
     if(d.y==1){
        col = mix(vec3(.9,.2,.2)*.5,vec3(.2,.9,.2),fract(col+hash3d(floor(tp*500).xxx)+bpm));
       }
       else if(d.y==6){
          col *=.2;
         }
        if(d.y==2 &&d.x<.001){
        set(toBuf(rp),vec3(.2,.4,.9)*.1);
       for(float i=0,im=20;i<im;i++){
         rp=rp+n*cyclicNoise(grid.cell+rp-bpm*.1*vec3(1,0,0)+texture(texFFTIntegrated,.3).r,1.)*.02;
        set(toBuf(rp),vec3(.9,.4,.2)*.1);
       }
   }
 
   }
   col +=get(gl_FragCoord.xy);
    if(mod(bpm,16)<2)col = mix(col,1.-col,7*exp(-7*fract(col+bpm*4)));
   
   uv = erot(uv.xyy,vec3(0,0,1),asin(sin(bpm*4))*.02).xy;
   float dd = box2(uv,vec2(.75,.75/v2Resolution.x*v2Resolution.y));
   dd = smoothstep(fwidth(dd),0.,abs(dd)-.01);
   col = mix(col,vec3(dd),mod(floor(bpm+(uv.x+uv.y)*40),2)*dd);
   for(float i=0;i++<5;){
   vec3 win = stepNoise(i*564+bpm+654654,.3);
   float size = mix(.1,.3,win.z);
    dd = box2(uv+(win.xy-.5),vec2(size,size/v2Resolution.x*v2Resolution.y));
    vec4 ttt =getTexture(texInercia2026,(uv+(win.xy-.5))/size);
      
      dd = smoothstep(fwidth(dd),0.,dd);
   
   col = mix(col,fwidth(col*4),dd);
      
   col= mix(col,ttt.rgb,ttt.a);
   }
  out_color = vec4(col,1.);//+intro(uv);
}