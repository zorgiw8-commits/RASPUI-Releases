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
