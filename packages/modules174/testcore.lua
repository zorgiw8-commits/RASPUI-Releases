local frames,objects={},{}
local function mock()
 local o={visible=false}
 local methods={
  SetScript=function(s,k,f)s[k]=f end,
  SetSize=function(s,w,h)s.w=w;s.h=h end,
  SetText=function(s,v)s.text=v end,
  GetText=function(s)return rawget(s,"text") or "" end,
  Show=function(s)s.visible=true;if rawget(s,"OnShow") then s:OnShow() end end,
  Hide=function(s)s.visible=false end,
  SetShown=function(s,v)s.visible=v end,
  IsShown=function(s)return s.visible end,
  GetWidth=function(s)return rawget(s,"w") or 1920 end,
  GetHeight=function(s)return rawget(s,"h") or 1080 end,
  GetCenter=function()return 100,200 end,
  GetEffectiveScale=function()return 1 end,
  CreateTexture=function()return mock()end,
  CreateFontString=function()return mock()end,
  GetHighlightTexture=function()return mock()end,
 }
 setmetatable(o,{__index=function(_,k)return methods[k] or function()end end})
 objects[#objects+1]=o
 return o
end
function CreateFrame(kind,id,parent) local f=mock();f.kind=kind;f.parent=parent;frames[#frames+1]=f;if id then _G[id]=f end;return f end
UIParent,Minimap=mock(),mock()
UISpecialFrames={}
SlashCmdList={}
strlower=string.lower
UnitName=function()return "Test" end
C_AddOns={IsAddOnLoaded=function()return false end,GetAddOnInfo=function(id)return id end,GetAddOnMetadata=function()return "2.0.0-beta1.74" end}
RASPUISetupDB={active={GPS=false,Wintersaber=false},profiles={{active={Wintersaber=false}}}}
local S={L=function(x)return x end}
assert(loadfile("RASPUI/Init.lua"))("RASPUI",S)
frames[1]:OnEvent("ADDON_LOADED","RASPUI")
assert(S.enabled("GPS")==false and S.enabled("Vuelos") and S.enabled("Gather") and S.enabled("Crusader"))
assert(S.cfg.active.TigerGang==false and S.cfg.profiles[1].active.TigerGang==false)
assert(loadfile("RASPUI/Hub.lua"))("RASPUI",S)
assert(#S.modules==19)
local names={}
for _,v in ipairs(S.modules) do assert(not names[v[1]]);names[v[1]]=true end
for _,k in ipairs({"GPS","Vuelos","Gather","Crusader"}) do assert(names[k]) end
S.home()
assert(RASPUIHome.h==750)
-- GPS is explicitly off, and its module does not register events or slash handlers.
local count=#frames
assert(loadfile("RASPUI_GPS/GPS.lua"))("RASPUI_GPS")
assert(#frames==count and not SlashCmdList.RASPUI_GPS)
-- Simulate enabling then reloading, preserving the other settings.
S.cfg.active.GPS=true;S.live.GPS=true
local function vec(x,y)return {GetXY=function()return x,y end}end
local pin
C_Map={GetBestMapForUnit=function()return 1421 end,GetMapInfo=function()return {name="Test"}end,
 SetUserWaypoint=function(p)pin=p end,GetUserWaypoint=function()return pin end,ClearUserWaypoint=function()pin=nil end}
C_SuperTrack={SetSuperTrackedUserWaypoint=function()end}
UiMapPoint={CreateFromCoordinates=function(id,x,y)return {uiMapID=id,position=vec(x,y)}end}
assert(loadfile("RASPUI_GPS/GPS.lua"))("RASPUI_GPS")
assert(type(S.openGPS)=="function")
S.openGPS()
assert(RUIGPSOptions.visible)
local edits,buttons={},{}
for _,f in ipairs(frames) do
 if f.parent==RUIGPSOptions and f.kind=="EditBox" then edits[#edits+1]=f end
 if f.parent==RUIGPSOptions and f.kind=="Button" and type(rawget(f,"caption"))=="table" then buttons[f.caption.text]=f end
end
assert(#edits==2)
edits[1]:SetText("68.6 45.2");edits[2]:SetText("Test waypoint")
buttons["Ir al destino"]:OnClick()
assert(pin and not RUIGPSOptions.visible)
S.openGPS()
buttons["Borrar destino"]:OnClick()
assert(not pin)
-- A disabled automatic/collector module must not create frames, timers or hooks.
for _,k in ipairs({"Vuelos","Gather","Crusader"}) do S.live[k]=false end
count=#frames
assert(loadfile("RASPUI_Vuelos/Vuelos.lua"))("RASPUI_Vuelos",{})
assert(loadfile("RASPUI_Crusader/Crusader.lua"))("RASPUI_Crusader",{})
local g={}
for _,f in ipairs({"HerbData","GuildHerbs","Herbs","Visits","Informe"}) do assert(loadfile("RASPUI_Gather/"..f..".lua"))("RASPUI_Gather",g) end
assert(#frames==count and next(g)==nil)
print("PASS core: 19 modules, saved preferences, GPS form, disabled collectors")
