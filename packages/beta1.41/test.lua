for f in io.lines("RASPUI_Rutas.toc") do if f:match("%.lua$") then assert(loadfile(f)) end end
unpack=unpack or table.unpack
math.atan2=math.atan2 or math.atan
local function nop()end
local function widget()
 return setmetatable({Show=function(self)self.visible=true end,Hide=function(self)self.visible=false end,IsShown=function(self)return self.visible end,SetText=function(self,s) self.val=s end,GetText=function(self)return self.val end,CreateTexture=function()return widget()end,CreateFontString=function()return widget()end,SetScript=function(self,k,v)self[k]=v end,GetFrameLevel=function()return 1 end},{__index=function()return nop end})
end
local NS={}
assert(loadfile("HerbData.lua"))("RASPUI_Rutas",NS)
assert(#NS.HerbData.maps==6 and #NS.HerbData.plants==15)
local profiles,raw,stops=0,0,0
for _,m in ipairs(NS.HerbData.maps) do
 for k,p in pairs(m.plants) do
  profiles=profiles+1;raw=raw+p.raw;stops=stops+#p.stops
  local ids={}
  for _,q in ipairs(p.stops)do
   assert(q[1]>0 and q[1]<100 and q[2]>0 and q[2]<100 and not ids[q[3]])
   ids[q[3]]=true
  end
 end
end
assert(profiles==36 and raw==3149 and stops==1903)
print("Coverage",profiles,raw,stops)
local t,x,y,mapid=100,16.6,56.3,1428
local driver,hud,btn,frames=nil,nil,{},{}
UIParent={}
UISpecialFrames={}
function CreateFrame(_,name,parent)
 local o=widget();frames[#frames+1]=o
 if parent==UIParent and not name then hud=o end
 if not parent then driver=o end
 return o
end
C_Map={GetBestMapForUnit=function()return mapid end,GetPlayerMapPosition=function()return {GetXY=function()return x/100,y/100 end}end,GetMapWorldSize=function()return 2929.163,1952.08 end}
function GetServerTime()return t end
function GetPlayerFacing()return 0 end
local Skin={Accent={.93,.67,.39},Muted={.71,.73,.76},Panel=nop,Chrome=nop,Label=widget,Close=widget,Block=widget}
function Skin.Button()
 local w,cap=widget(),widget()
 w.GetFontString=function()return cap end
 w.SetText=function(self,s)cap:SetText(s);btn[s]=function()t=t+20;self:OnClick()end end
 return w
end
NS.Skin=Skin
local miningStops=0
NS.Interface={StopFarm=function()miningStops=miningStops+1 end}
RASPUIShared={modules={},window=widget,cfg={},live={},windows={},white="white",home=nop,enabled=function()return true end,widgets={font=nop}}
local S=RASPUIShared
local legacy={id="legacy",serial=1,rows={"RH1,legacy,1,100,1,RECOGIDA,1,1660,5630,manual"},trial136={events={},links={}}}
RaspuRutasHerbsDB=legacy
assert(loadfile("Routes.lua"))("RASPUI_Rutas",NS)
assert(loadfile("Herbs.lua"))("RASPUI_Rutas",NS)
driver:OnEvent("PLAYER_LOGIN")
assert(RaspuRutasHerbsDB==legacy and #legacy.rows==1)
local function click(s)assert(btn[s],s)()end
local function start()click("Iniciar");driver:OnUpdate(.25)end
start();assert(hud:IsShown() and miningStops==1)
click("Capa · ?")
local function sequence()
 x,y=16.6,56.3;click("Vacío")
 x,y=18.1,50.3;click("Recogida manual")
 x,y=16.6,56.3;click("Vista")
end
sequence();sequence()
assert(legacy.trial136.links["D02 > D01"].n==2)
local rows=#legacy.rows
click("Mapa");click("Felwood")
assert(not S.burningHerbRun and not hud:IsShown())
click("Planta");click("Gromsblood")
mapid=1448
local function coords(m,k,i)
 for _,z in ipairs(NS.HerbData.maps) do if z.id==m then local p=z.plants[k].stops[i or 1];x,y=p[1],p[2];return p[3] end end
end
local a=coords(1448,6,1)
start();assert(hud:IsShown())
click("Capa · ?");click("Vacío")
local b=coords(1448,6,2);click("Recogida manual")
coords(1448,6,1);click("Vista")
local trial=legacy.trials141[1448][6]
assert(trial.links[b.." > "..a].n==1)
assert(#legacy.rows==rows+3 and legacy.rows[#legacy.rows]:find(",1448,1,VISTA,6,",1,true))
assert(legacy.trial136.links["D02 > D01"].n==2)
local amount=0
function GetNumLootItems()return 1 end
function GetLootSlotLink()return "item:8846" end
function GetLootSlotInfo()return nil,nil,1 end
function GetItemCount()return amount end
function GetLootSourceInfo()return "GameObject-0-1-2-3-142145-XYZ" end
C_Timer={After=function(_,f)f()end}
coords(1448,6,3);t=t+20
driver:OnEvent("LOOT_READY");amount=1;driver:OnEvent("LOOT_CLOSED")
assert(legacy.rows[#legacy.rows]:find(",1448,1,RECOGIDA,6,",1,true))
-- Map/plant switches pause and discard pending loot rather than mislabeling.
driver:OnEvent("LOOT_READY");local before=#legacy.rows
click("Mapa");click("Winterspring");click("Planta");click("Icecap")
amount=2;driver:OnEvent("LOOT_CLOSED");assert(#legacy.rows==before)
mapid=1452;coords(1452,8,1);start();assert(hud:IsShown())
mapid=1428;driver:OnUpdate(.3);assert(not hud:IsShown())
mapid=1452;driver:OnUpdate(.3);assert(hud:IsShown())
click("Detener farmeo");assert(not hud:IsShown() and not S.burningHerbRun)
assert(legacy.selected141.map==1452 and legacy.selected141.plant==8)
-- Verify all six dropdown profiles can be selected and navigation can start.
for _,m in ipairs(NS.HerbData.maps) do
 click("Mapa");click(m.name)
 local k
 for i=1,#NS.HerbData.plants do if m.plants[i] then k=i;break end end
 click("Planta");click(NS.HerbData.plants[k].name)
 mapid=m.id;coords(m.id,k,1)
 start();assert(hud:IsShown());S.stopRoutes();assert(not hud:IsShown())
end
print("All six maps, selection, RH1 preservation, RH2, isolated hypothesis, loot, global stop passed")
