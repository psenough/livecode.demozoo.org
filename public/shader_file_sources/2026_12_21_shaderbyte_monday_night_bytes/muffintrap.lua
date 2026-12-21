--[[ Monday night bytes 21.12.2026 by muffintrap ]]--

R=math.random
S=math.sin
C=math.cos
SW=240
SH=136

center={x=SW/2,y=SH/2}
centeroff={x=0,y=0}



trr={}
for i=1,128 do
	table.insert(trr,
		{x=-SW/2+R()*SW,
			y=-SH/2+R()*SH,
			z=R()*50,
			corners=3+math.floor(R()*5),
			rad=R(),
			size=10+R()*30,
			speed=R()
		})
end

function rotate(x,y,z,xrot,yrot,zrot)


end

function project(x,y,z)
	local px=x/z
	local py=y/z
	local fov=5
	return {
			x=(fov*px)+center.x,
			y=(fov*py)+center.y}
end

function r2d(x,y,ox,oy,angle)
	x=x-ox
	y=y-oy
	local px=x*S(angle)-y*C(angle)
	local py=x*C(angle)+y*S(angle)
	return {x=ox+px,y=oy+py}
end

function rpolyb(x,y,size,points,angle,col)
	local ppr=r2d(size/2,0, 0,0,angle)
	local astep=math.pi*2/points
	for i=1,points do
		local p=r2d(size/2,0, 0,0,angle+astep*i)
		line(x+ppr.x,y+ppr.y,x+p.x,y+p.y,col)
		ppr=p
	end
end

function rrectb(x,y,w,h,angle,col)
	local x1=x-w/2
	local y1=y-h/2

	local x2=x1+w
	local y2=y1

	local x3=x2
	local y3=y2+h

	local x4=x1
	local y4=y3

	local ox=x
	local oy=y

	local r1=r2d(x1,y1,ox,oy,angle)
	local r2=r2d(x2,y2,ox,oy,angle)
	local r3=r2d(x3,y3,ox,oy,angle)
	local r4=r2d(x4,y4,ox,oy,angle)
	line(r1.x,r1.y,r2.x,r2.y,col)
	line(r2.x,r2.y,r3.x,r3.y,col)
	line(r3.x,r3.y,r4.x,r4.y,col)
	line(r4.x,r4.y,r1.x,r1.y,col)

end


function TIC()
	cls(0)
	t=time()/120
	print("HI! I LOVE TRASH",120,SH-32,t)
	print("-muffintap",120,SH-16,t)

	for i=0,40 do
		local tt=t+i*0.5
		centeroff.x=(S(tt/20)+C(tt/4))*SW/4
	 centeroff.y=(C(tt/20)+S(tt/2))*SH/4

		rpolyb(
			SW/2+centeroff.x,
			SH/2+centeroff.y,
			12,3,S(tt/15)*math.pi*4,tt+12+i)
	end


	for i,k in ipairs(trr) do
		local p=project(k.x,k.y,k.z)
		local sz=k.size/k.z

		rpolyb(p.x,p.y,sz,
			k.corners,
			k.rad,
			i+t)

		k.rad=k.rad+0.05
		k.z=k.z - k.speed*0.6

		if k.z <0.1 then
			local wsz=1
			k.x=-SW+R()*SW*2
			k.y=-SH+R()*SH*2
			k.z=30
			k.speed=R()
		end
	end


end
