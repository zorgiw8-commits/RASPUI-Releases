local now,combat,heading,x,y,map,zone,active,angle
local folder="RASPUI_Mining/"
for f in io.lines(folder.."RASPUI_Mining.toc") do if f:match("%.lua$") then assert(loadfile(folder..f)) end end
local function noop() end
local widgets={}
local methods={}
function CreateFrame(_,name)
 local f=setmetatable({scripts={},shown=true},{__index=function(_,k)return methods[k] or noop end})
 if name then _G[name]=f end
 widgets[#widgets+1]=f;return f
end
methods.CreateTexture=CreateFrame;methods.CreateFontString=CreateFrame
function methods:SetScript(k,v)self.scripts[k]=v end
methods.HookScript=methods.SetScript
function methods:Show()self.shown=true end
function methods:Hide()if self.shown and self.scripts.OnHide then self.scripts.OnHide(self) end;self.shown=false end
function methods:IsShown()return self.shown end
function methods:SetRotation(a)angle=a end
UIParent=CreateFrame()
DEFAULT_CHAT_FRAME=CreateFrame()
math.atan2=math.atan2 or math.atan
atan2=math.atan2
GetTime=function()return now end
GetServerTime=GetTime
GetUnitSpeed=function()return 14.5 end
GetPlayerFacing=function()return heading end
InCombatLockdown=function()return combat end
UnitAffectingCombat=InCombatLockdown
C_Map={GetBestMapForUnit=function()return map end,GetMapInfo=noop,GetMapWorldSize=function()return 5000,3333 end,GetPlayerMapPosition=function(id)if id==map then return {GetXY=function()return x/100,y/100 end} end end}
local function trial(original,v)
 widgets={};TMBMinerNavigationFrame=nil;TMBMinerDB=nil;RaspuPersonalDB=nil
 zone,map,x,y=(table.unpack or unpack)(v)
 now=1000;heading=0;combat=false
 local N={AddPanelLock=function()return noop end,CreateRouteSelector=CreateFrame}
 local function load(name)assert(loadfile(folder..name..".lua"))("RASPUI_Mining",N)end
 load("Bridge")
 N.Skin={Panel=noop,Button=CreateFrame,Close=CreateFrame,Chrome=noop,Compass=CreateFrame,NavWait=function(f) if N.release then N.release(f) end end,NavTravel=function(f,a,b,_,_,_,xx,yy)
 active={xx,yy};if N.detach then N.detach(f,a,b) end
 end}
 load("RouteData");load("Core")
 local db=N.Core.Initialize()
 N.Core.SelectedFarm=function()return zone end
 db.selectedFarm=zone
 for _,f in ipairs({"Corridor","RoutePlanner","Navigation","AzMixedRoute","AzNavigation","UngoroNavigation","BurningNavigation","BadlandsNavigation"}) do load(f) end
 if v[5] then N.AzNavigation:SetProfile(v[5]) end
 local route={}
 local prev
 for i=1,36 do
  combat=not original and i>1
  now=now+3
  heading=i%2
  if arg[1] and i==5 and zone=="gorge" then N.Core.Deplete("north","me",2) end
  if arg[1] and i==9 and zone=="gorge" then N.Core.Deplete("mid","me",6) end
  if arg[1] and i==14 and zone=="gorge" then N.Core.Deplete("south","me",5) end
  if arg[1] and i==17 then now=now+200 end
  active=nil;angle=nil
  for _,w in ipairs(widgets) do if w.shown and w.scripts.OnUpdate then w.scripts.OnUpdate(w,.3) end end
  if active then
   assert(angle and (original or RUIMiningCompass.shown))
   if i==2 then assert(math.abs(angle-prev-1)<.00001) end
   prev=angle
   route[#route+1]=table.concat(active,",")..string.format("/%.5f@%d",angle,i)
   if i%2==0 then x,y=(table.unpack or unpack)(active) end
  end
 end
 return table.concat(route,";"),#route
end
for _,v in ipairs({{"gorge",1452,58,76},{"azshara",1447,57,38},{"azshara",1447,57,38,"mixed"},{"ungoro",1449,41,40},{"burning",1428,42,38},{"badlands",1418,51,55},{"elwynn",1429,45,58},{"mulgore",1412,44,55}}) do
 local a,n=trial(true,v)
 local b,m=trial(false,v)
 print(v[1],v[5],n,m,a==b,a:sub(1,70))
 assert(a==b and n>0)
end
