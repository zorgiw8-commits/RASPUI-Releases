for line in io.lines("RASPUI_Debuffs.toc") do
 if line:match("%.lua$") then assert(loadfile(line)) end
end
local function noop() end
local m={SetScript=function(s,k,f)s[k]=f end,SetScale=function(s,v)s.scale=v end,
GetScale=function(s)return s.scale end,GetEffectiveScale=function(s)return s.scale*.8 end,
GetWidth=function(s)return s.w end,GetHeight=function(s)return s.h end,
GetCenter=function(s)return s.cx,s.cy end,
SetPoint=function(s,k,p,rel,x,y)s.point=k;s.x=x;s.y=y end}
function CreateFrame() return setmetatable({scale=1,w=250,h=40},{__index=function(_,k)return m[k] or noop end}) end
UIParent=CreateFrame();UIParent.w=1920;UIParent.h=1080
local saved={layout={}}
local function loadDB()
 RASPUIShared={enabled=function()return true end,legacy={},Debuffs={},cfg=saved}
 dofile("Debuffs/Core.lua")
 return RASPUIShared.Debuffs
end
local R=loadDB()
local keys={"RUITarget","RUIPersonal","RaspuRaidDebuffsMarkers"}
for i,k in ipairs(keys) do
 local f=R.bar
 local old={x=-100,y=-32}
 R.placeBar(k,f,old,"TOPLEFT")
 assert(f.x==-100 and f.y==-32)
 saved.layout[k]={x=99,y=123,z=1}
 f.scale=1.25;f.cx=768+50*i;f.cy=432-20*i
 R.apply=noop
 if i==1 then f:OnDragStop() else R.saveBar(k,f) end
end
R=loadDB()
for i,k in ipairs(keys) do
 local f=CreateFrame()
 R.placeBar(k,f,{x=20,y=80},"TOPLEFT")
 assert(f.scale==1.25 and f.x==50*i and f.y==-20*i and f.point=="CENTER")
 saved.layout[k]={x=40,y=-60,z=.5}
 R.placeBar(k,f,{},"CENTER")
 assert(f.x==100 and f.y==-150)
 R.setBarOrigin(k,f,-62.5,-225)
 assert(saved.layout[k].x==0)
end
print("PASS: syntax, old positions, overwrite, reload, 3 bars, scale, grid, recenter")
