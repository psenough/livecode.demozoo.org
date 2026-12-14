-- <jtruk> Bytejam @ 14/12/2026
-- Greetz:
--  Host: Aldroid
--  DJ: Tina Stormcaller
--  Players: finkel, totetmatt
--   Nayers: merlock, Covenant

local T,M=0,math
local S,C,MIN,MAX,PI=M.sin,M.cos,M.min,M.max,M.pi
local R,TAU=M.random,PI*2
local CAM1={pos={x=0,y=0,z=20},rot={x=0,y=0,z=0}}
local CAM2={pos={x=0,y=0,z=15},rot={x=0,y=0,z=0}}

local TPLS={}
local OBJS={}
local OBJ_TEXT1
local WREATH_R=10

local function newTpl(ps)
	return {ps=ps}
end

local function newObj(tplId,cam,scale)
	return {tplId=tplId,rot={x=0,y=0,z=0},pos={x=0,y=0,z=0},cam=cam,ext={},scale=scale}
end

local function sortFn(a,b)
	return a.z>b.z
end

function BOOT()
	cls()
	local w=print("Merry",0,0,15)
	local ps={}
 for y=0,4 do
		for x=0,w do
			if pix(x,y)>0 then
				ps[#ps+1]={x=x-w/2,y=y-2,z=0}
			end
		end
 end
	TPLS["text1"]=newTpl(ps)

	cls()
	local w=print("Christmas",0,0,15)
	local ps={}
 for y=0,4 do
		for x=0,w do
			if pix(x,y)>0 then
				ps[#ps+1]={x=x-w/2,y=y-2,z=0}
			end
		end
 end
	TPLS["text2"]=newTpl(ps)

	local ps={}
	for i=0,25 do
		local rr=R()*TAU
		local re=R()*TAU
		local p={x=0,y=0,z=.5}
		ps[#ps+1]=rotAll(p,rr,re,0)
	end
	TPLS["bauble"]=newTpl(ps)

	local ps={}
	local nps=1000
	local d=WREATH_R
	local spins=20
	for i=0,nps do
		local r=TAU*i/nps
		local op={x=S(r)*d,y=C(r)*d,z=0}
		local dp={x=1,y=0,z=0}
		local rotP=(TAU*spins)*i/nps
		dp.x,dp.z=rot(dp.x,dp.z,rotP)
		
		ps[#ps+1]=trans(op,dp.x,dp.y,dp.z)
	end

	for i=0,nps do
		local r=TAU*i/nps+.5
		local op={x=S(r)*d,y=C(r)*d,z=0}
		local dp={x=1,y=0,z=0}
		local rotP=(TAU*spins)*i/nps
		dp.x,dp.z=rot(dp.x,dp.z,rotP)
		
		ps[#ps+1]=trans(op,dp.x,dp.y,dp.z)
	end
	TPLS["wreath"]=newTpl(ps)
end

function BDR(y)
	rgb(0,0,0,50+y)
end

function shuffle()
	OBJS={}
	
	local nbb=10
	for i=1,nbb do
		local obj=newObj("bauble",CAM1,1)
		local r=TAU*i/nbb
		local d=WREATH_R
		obj.pos={x=S(r)*d,y=C(r)*d,z=2}
		obj.ext={c=R(1,9)}
		OBJS[#OBJS+1]=obj
	end

	local obj=newObj("wreath",CAM1,1)
	obj.pos={x=0,y=0,z=0}
	obj.ext={c=6}
	OBJS[#OBJS+1]=obj

	local obj=newObj("text1",CAM2,.4)
	obj.pos={x=0,y=-2,z=-8}
	OBJS[#OBJS+1]=obj
	OBJ_TEXT1=#OBJS

	local obj=newObj("text2",CAM2,.4)
	obj.pos={x=0,y=2,z=-8}
	OBJS[#OBJS+1]=obj
	OBJ_TEXT2=#OBJS
end

function TIC()
	cls(0)
	if T%25==0 then
		shuffle()
	end

	CAM1.pos.z=20
	CAM1.rot.y=S(T*0.01)*PI/4
	CAM1.rot.z=S(T*0.015)*PI/8

	OBJS[OBJ_TEXT1].rot={x=S(T*.03)*PI/8,y=0,z=S(T*.007)*PI/20}
	OBJS[OBJ_TEXT2].rot={x=S(T*.02)*PI/8,y=0,z=-S(T*.009)*PI/20}
	OBJS[OBJ_TEXT1].pos.z=-1
	OBJS[OBJ_TEXT2].pos.z=-1

	local tps={}

	for _,obj in pairs(OBJS) do	
		local tpl=TPLS[obj.tplId]
		local rot,pos=obj.rot,obj.pos
		local sc=obj.scale
		for _,p in pairs(tpl.ps) do
			p=scale(p,sc)
			p=rotAll(p,rot.x,rot.y,rot.z)
			p=trans(p,pos.x,pos.y,pos.z)
			p=proj(p,obj.cam)
			p.c=12 
			if obj.ext and obj.ext.c then
				p.c=obj.ext.c
			end
			tps[#tps+1]=p
		end
	end

	table.sort(tps,sortFn)
	
	for _,p in pairs(tps) do
		local sz=MIN(50,MAX(1,30/(p.z)))
		circ(p.x,p.y,sz,p.c)
	end
	
	T=T+1
end

function proj(p,cam)
	local crot=cam.rot
	local cpos=cam.pos
	p=rotAll(p,crot.x,crot.y,crot.z)
	local zD=cpos.z-p.z
	if zD<.00001 then
		zD=.00001
	end
	local zF=100/zD
	return {x=120-(cpos.x-p.x)*zF,y=68-(cpos.y-p.y)*zF,z=zD}
end

function rotAll(p,rX,rY,rZ)
	local x,y,z=p.x,p.y,p.z
	x,y=rot(x,y,rZ)
	x,z=rot(x,z,rY)
	y,z=rot(y,z,rX)
	return {x=x,y=y,z=z}
end

function rot(a,b,r)
	local sr,cr=S(r),C(r)
	return cr*a-sr*b,sr*a+cr*b
end

function scale(p,sc)
	return {x=p.x*sc,y=p.y*sc,z=p.z*sc}
end

function trans(p,x,y,z)
	return {x=p.x+x,y=p.y+y,z=p.z+z}
end

function rgb(i,r,g,b)
	local a=16320+i*3
	poke(a,r)	poke(a+1,g)	poke(a+2,b)
end