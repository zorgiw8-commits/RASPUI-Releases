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
 assert(RaspuRutasDB.step==j%#r.path+1)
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
