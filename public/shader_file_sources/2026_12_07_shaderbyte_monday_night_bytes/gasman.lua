-- hello from gasman!!!
-- today's idea: use the fibonacci
-- spiral algorithm for equally
-- distributing points on a sphere
-- (as used on a previous jam and the
-- fireworks in The One That Got Away)
-- as a displacement map for a higher
-- resolution sphere.
-- I think that'll give me something
-- close to a las-ball... will it?
-- we'll see...

for i=0,11 do
 poke(16320+i*3,192*i/11)
 poke(16321+i*3,64*i/11)
 poke(16322+i*3,64*i/11)
end
-- WHY IS IT GREEN
for i=12,15 do
 poke(16320+i*3,64*(i-12)/4)
 poke(16321+i*3,192*(i-12)/4)
 poke(16322+i*3,64*(i-12)/4)
end


sin=math.sin
cos=math.cos
pi=math.pi
sqrt=math.sqrt

-- https://stackoverflow.com/questions/9600801/evenly-distributing-n-points-on-a-sphere
sphc={}
phi=pi*(sqrt(5)-1) -- golden angle
samples=30
for i=0,samples-1 do
 y=1-(i/(samples-1))*2
 r=sqrt(1-y*y)
 th=phi*i
 x=cos(th)*r
 z=sin(th)*r
 sphc[i+1]={x,y,z}
end

-- ok, what now?
-- I want to increase radius where
-- points are close to one of the
-- control points.
-- my math n00b brain thinks that
-- a dot product might be good for this

-- yeah, that works I think

sphv={}
for i=0,pi,0.1 do
 r=sin(i)
 y=cos(i)
 for j=0,pi*2,0.1 do
  x=r*cos(j)
  z=r*sin(j)
  dp=-99999

  for k=1,#sphc do
   c=sphc[k]
   dpk=c[1]*x+c[2]*y+c[3]*z
   dpk=dpk^3
   dp=math.max(dp,dpk)
  end
  
  rd=dp

  table.insert(sphv,{
   x*rd,
   y*rd,
   z*rd,
   0
  })
 end
end

for y=1,1.7,.1 do
 r=(y-1)^2
 for k=0,4 do
  table.insert(sphv,{
   r*cos(k*2*pi/5),
   y,
   r*sin(k*2*pi/5),
   1
  })
 end
end

function key(v1,v2)
 return v1[3]<v2[3]
end

function TIC()
 t=time()
 cls()

 for sy=68,135 do
  y=sy-67.5
  for sx=0,239 do
   x=sx-119.5
   tx=x*1/(1+y)
   ty=y*1/(1+(y/40))
   clr=(((tx//1)~(ty//1))%16)*.75
   pix(sx,sy,clr)
  end
 end
 

 tc=t/323
 clr=(sin(tc)+1)*6
 
 print("raspberry",0,0,clr)
 print("jam",220,0,12-clr)

 ry=t/1234
 rx=t/2345
 
 -- I think I need to z-sort these
 -- vertices
 
 sv={}

 for i=1,#sphv do
  v=sphv[i]
  x0=v[1]
  y0=v[2]*cos(rx)+v[3]*sin(rx)
  z0=v[3]*cos(rx)-v[2]*sin(rx)
  x=x0*cos(ry)+z0*sin(ry)
  y=y0
  z=z0*cos(ry)-x0*sin(ry)
  
  sx=119.5+x*50
  sy=67.5+y*50
  -- that's why it's green.
  -- I didn't copy the colour item here
  table.insert(sv,{sx,sy,z,v[4]})
 end
  
 table.sort(sv,key)
 
 for i=1,#sv do
  v=sv[i]
  if v[4]==0 then
   clr=math.max(v[3]+.5,0)*11/1.5
   clr=math.min(11,clr)
   circ(v[1],v[2],4,clr)
  else
   clr=math.max(v[3]+.5,0)*4/2.2
   clr=math.min(4,clr)
   circ(v[1],v[2],4,12+clr)
  end
 end

end
