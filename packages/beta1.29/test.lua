local ns={}
assert(loadfile("RASPUI_Mining/Data.lua"))("RaspuRutas",ns)
assert(#ns.routes==11)
local widgets={}
local methods={}
local function mock()
 return setmetatable({scripts={},shown=true},{__index=function(_,k)return methods[k] or function()end end})
end
function CreateFrame() local t=mock();table.insert(widgets,t);return t end
methods.CreateTexture=mock;methods.CreateFontString=mock;methods.CreateLine=mock
local angle,caption
function methods:SetRotation(v)angle=v end
function methods:SetText(v) if v=="N arriba" then caption=v end end
function methods:GetCenter() if self==UIParent then return 400,400 end return 620,430 end
function methods:SetScript(k,v)self.scripts[k]=v end
function methods:Show()self.shown=true end
function methods:Hide()self.shown=false end
function methods:IsShown()return self.shown end
function methods:GetScrollChild()return self end
function methods:GetWidth()return 1000 end
function methods:GetHeight()return 667 end
WorldMapFrame=mock();WorldMapFrame.ScrollContainer=mock()
local id,pt
function methods:GetMapID()return id end
C_Map={GetBestMapForUnit=function()return id end,GetPlayerMapPosition=function()return {GetXY=function()return pt[1]/100,pt[2]/100 end} end}
GetPlayerFacing=function()return 0 end
GetServerTime=function()return 100 end
math.atan2=math.atan2 or math.atan
SlashCmdList={}
assert(loadfile("RASPUI_Mining/Planner.lua"))("RASPUI_Mining",ns)
assert(loadfile("RASPUI_Mining/Routes.lua"))("RaspuRutas",ns)
local f=widgets[1]
UIParent=mock()
assert(loadfile("RASPUI_Mining/Compass.lua"))("RASPUI_Mining",ns)
local compass=widgets[#widgets]
local state={}
ns.showRoutes(state)
local RaspuRutasDB=state.routes
local count=0
for i,r in ipairs(ns.routes) do
 widgets[i+2].scripts.OnClick()
 assert(RaspuRutasDB.route==i)
 id=r.maps[1]
 for j,p in ipairs(r.path) do
 pt=p; f.scripts.OnUpdate(f,.25);assert(not ns.error,ns.error)
 assert(r.path[RaspuRutasDB.step])
 count=count+1
 end
 if r.delay>0 then
 pt=r.pins[1];f.scripts.OnUpdate(f,.25);widgets[19].scripts.OnClick()
 assert(RaspuRutasDB.ends[pt[3]]==100+r.delay)
 end
end
print('OK',count)
ns.hideRoutes()
assert(not f.shown)
ns.showRoutes(state)
assert(f.shown and state.routes.route==11)
assert(not SlashCmdList.RASPURUTAS)
time=os.time
local buttons={}
RASPUIShared={enabled=function(k)return k=="Mining" end,window=mock, widgets={text=mock,rect=mock,button=function(_,_,_,_,title,cb)
 buttons[title]=cb
 local t=mock()
 t.caption=mock()
 return t
end}}
assert(loadfile("RASPUI_Mining/Route.lua"))("RASPUI_Mining",ns)
assert(loadfile("RASPUI_Mining/Mining.lua"))("RASPUI_Mining",ns)
local event=widgets[#widgets]
event.scripts.OnEvent(event,"PLAYER_LOGIN")
RASPUIShared.openMining()
assert(not f.shown)
buttons["Rutas de minería  ·  11 recorridos"]()
assert(f.shown and not RASPUIMiningDB.run)
RASPUIShared.openMining()
assert(not f.shown)
print("Hub OK")
id=1452
pt={59,78}
local hidden={}
issecretvalue=function(v)return v==hidden end
GetUnitSpeed=function()return hidden end
GetPlayerFacing=function()return .3 end
buttons.Iniciar()
assert(compass.shown and angle)
local first=angle
GetPlayerFacing=function()return 1.3 end
event.scripts.OnUpdate(event,.3)
assert(math.abs(angle-first+1)<.00001)
compass.scripts.OnDragStart()
compass.scripts.OnDragStop()
assert(RASPUIMiningDB.compass.x==220 and RASPUIMiningDB.compass.y==30)
local normal=C_Map.GetPlayerMapPosition
C_Map.GetPlayerMapPosition=function()error("position unavailable")end
event.scripts.OnUpdate(event,.3)
assert(not compass.shown)
C_Map.GetPlayerMapPosition=normal
GetPlayerFacing=function()return hidden end
event.scripts.OnUpdate(event,.3)
assert(compass.shown and caption=="N arriba")
buttons["Rutas de minería  ·  11 recorridos"]()
widgets[4].scripts.OnClick()
GetPlayerFacing=function()return .5 end
f.scripts.OnUpdate(f,.25)
assert(compass.shown)
C_Map.GetPlayerMapPosition=function()return {GetXY=function()return hidden,hidden end}end
f.scripts.OnUpdate(f,.25)
assert(not compass.shown)
C_Map.GetPlayerMapPosition=normal
f.scripts.OnUpdate(f,.25)
assert(compass.shown and not ns.error)
f.scripts.OnHide()
assert(not compass.shown)
print("Compass, drag, restricted values and recovery OK")
local function plan(n,ends) return ns.newPlan(n,ends or {}) end
local function run(q,a,b,t,cmd) return ns.guide(q,a,b,t or 1000,q.r.scale,cmd) end
local function arrive(q,t)
 local p=q.path[q.idx]
 return run(q,p[1],p[2],t)
end
local s=plan(1)
assert(run(s,42,38)==1)
ns.mark(s,"bs3",1001,42,38)
assert(run(s,42,38,1002)==3)
ns.mark(s,"bs1",1003,23,55)
assert(run(s,23,55,1004)==6)
assert(s.ends.bs3==1216)
s=plan(1)
assert(run(s,55.8,61)==9)
s=plan(2)
assert(run(s,58,76)==1)
local trail={}
for j=1,46 do
 trail[#trail+1]=s.idx
 arrive(s,1000+5*j)
end
print("caves",table.concat(trail,","))
assert(table.concat(trail,","):find("3,4,5,4,3,6,7",1,true))
assert(table.concat(trail,","):find("12,23,24,16",1,true))
ns.mark(s,"south",1400,52.5,89)
assert(run(s,52.5,89,1401)==21)
s=plan(3)
assert(run(s,57,38)==1)
ns.mark(s,"az4",1000,61.85,32.07)
run(s,61.85,32.07,1001)
assert(s.key~="az4")
s=plan(4)
assert(run(s,41,52)==21)
arrive(s,1030)
assert(s.idx==20)
ns.mark(s,"ug2",1031,25.9,62)
run(s,25.9,62,1032)
assert(s.key~="ug2")
s=plan(5)
assert(run(s,60,30)==14)
ns.mark(s,"az4",1001,62,36)
arrive(s,1002)
assert(s.idx==17)
local cliff=false
for j=1,24 do
 if s.idx==12 then
  assert(arrive(s,1100)==13)
  assert(arrive(s,1101)==13)
  assert(arrive(s,1103)==14)
  cliff=true;break
 end
 arrive(s,1002+j)
end
assert(cliff)
s=plan(8)
run(s,62.3,48.2)
assert(s.idx==2)
run(s,62.6,52.7)
assert(s.idx==2)
s=plan(9)
assert(run(s,40,80)==2 and s.hold)
assert(run(s,39,81)==2)
assert(run(s,39,81,1010,"next")==3)
s=plan(10)
assert(run(s,33,64)==23 and s.hold)
GetNumLootItems=function() return 1 end
GetLootSlotLink=function()return "item:10620:" end
GetLootSourceInfo=function()return "Creature-0-1-2-3-175404-abc" end
assert(not ns.miningLoot(2))
GetLootSourceInfo=function()return "GameObject-0-1-2-3-12345-abc" end
assert(not ns.miningLoot(2))
GetLootSourceInfo=function()return "GameObject-0-1-2-3-175404-abc" end
assert(ns.miningLoot(2))
buttons["Rutas de minería  ·  11 recorridos"]()
widgets[3].scripts.OnClick()
id=1428;pt={41.8,44.9}
event.scripts.OnEvent(event,"LOOT_OPENED")
assert(RASPUIMiningDB.routes.ends.bs3==315)
for n=1,11 do
 local q=plan(n)
 run(q,50,50)
 local visited={}
 for j=1,500 do
  assert(q.path[q.idx])
  visited[q.idx]=true
  if q.hold then local a=q.path[q.idx%#q.path+1];run(q,a[1],a[2],1000+10*j) else arrive(q,1000+10*j) end
 end
 local distinct=0
 for _ in pairs(visited) do distinct=distinct+1 end
 print(n,distinct)
 assert(distinct>=3)
 if n==3 then assert(visited[13] and visited[4] and visited[20]) end
 if n==4 then assert(visited[21] and visited[15] and (visited[7] or visited[8])) end
 if n>=8 then assert(distinct==#q.path) end
end
print("Navigation scenarios OK")

local cooldown=plan(2,{north=1010,mid=1300,south=1300})
cooldown.visit=10
cooldown.scouted=true
local i,note=run(cooldown,61,79.6,1000)
assert(i==2 and note)
assert(run(cooldown,61,79.6,1011)==3)
print("Cooldown expiry OK")

local function checkReturn(timers,expected,checked)
 local q=plan(2,timers)
 q.checkedNW=checked
 ns.mark(q,"south",1000,52.5,89)
 run(q,52.5,89,1001)
 assert(table.concat(q.queue,",")==expected,table.concat(q.queue,","))
end
local east="21,20,18,17,14,13,7,6,2"
checkReturn({},"21,20,18,17,16,27")
checkReturn({mid=1160,north=1090},east)
checkReturn({mid=1160},"21,20,18,17,14,13,9,8",true)
checkReturn({mid=1160},"21,20,18,17,24,23,12")
print("Return choices OK")
for _,n in ipairs({6,7,11}) do
 widgets[n+2].scripts.OnClick()
 id=ns.routes[n].maps[1];pt={50,50}
 f.scripts.OnUpdate(f,.25)
 assert(not ns.error and not compass.shown)
 widgets[18].scripts.OnClick()
 f.scripts.OnUpdate(f,.25)
 assert(not ns.error and compass.shown)
end
print("Map and optional guide OK")
InCombatLockdown=function()return true end
UnitAffectingCombat=function()return true end
GetUnitSpeed=function()error("restricted")end
id=1452
widgets[4].scripts.OnClick()
pt={58,76}
GetPlayerFacing=function()return 0 end
f.scripts.OnUpdate(f,.25)
local before=angle
GetPlayerFacing=function()return 1 end
f.scripts.OnUpdate(f,.25)
assert(compass.shown and math.abs(angle-before+1)<.00001)
before=angle
pt={58.6,76}
f.scripts.OnUpdate(f,.25)
assert(compass.shown and math.abs(angle-before)>.01 and not ns.error)
print("Combat: turning and moving with speed unavailable OK")
