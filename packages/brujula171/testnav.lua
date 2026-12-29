local frames,labels={},{}
local function mock()
 return setmetatable({SetScript=function(s,k,f)s[k]=f end,SetText=function(s,v)s.text=v end,
 Show=function(s)s.visible=true end,Hide=function(s)s.visible=false end,SetShown=function(s,v)s.visible=v end,
 GetCenter=function()return 100,200 end,GetEffectiveScale=function()return 1 end,
 CreateTexture=function()return mock()end,CreateFontString=function()local o=mock() labels[#labels+1]=o return o end},
 {__index=function()return function()end end})
end
function CreateFrame()local o=mock() frames[#frames+1]=o return o end
local function vec(x,y)return {GetXY=function()return x,y end}end
local pin,px,clamp=nil,.618,false
UIParent=mock()
SlashCmdList={}
UiMapPoint={CreateFromCoordinates=function(id,x,y)return {uiMapID=id,position=vec(x,y)}end}
C_Map={GetBestMapForUnit=function()return 1421 end,GetMapInfo=function()return {name='Silverpine Forest'}end,
 SetUserWaypoint=function(p)pin=p end,GetUserWaypoint=function()return pin end,ClearUserWaypoint=function()pin=nil end,
 GetPlayerMapPosition=function()return vec(px,.452) end,GetWorldPosFromMapPos=function(id,p)local x,y=p:GetXY()return 1,vec(-1000*y,-1000*x)end}
C_SuperTrack={SetSuperTrackedUserWaypoint=function()end,IsSuperTrackingUserWaypoint=function()return true end}
C_Navigation={GetFrame=mock,HasValidScreenPosition=function()return true end,WasClampedToScreen=function()return clamp end}
function GetUnitSpeed()return 17 end
function GetPlayerFacing()return 0 end
math.atan2=math.atan2 or math.atan
assert(loadfile("Brujula.lua"))("RASPUI_Brujula")
local h,a=frames[1],frames[2]
h:OnEvent("PLAYER_LOGIN")
local way=SlashCmdList.RASPU_BRUJULA
way("68.6 45.2 Image of Archmage Modera")
h:OnUpdate(.1)
assert(h.visible and a.visible and labels[1].text=="Image of Archmage Modera")
assert(labels[2].text=="68 yd" and labels[3].text=="0:04")
clamp=true h:OnUpdate(.1) assert(not a.visible)
clamp=false px=.4 h:OnUpdate(.1) assert(not a.visible and labels[2].text=="286 yd")
px=.618 C_Navigation=nil h:OnUpdate(.1) assert(not a.visible and labels[2].text=="68 yd")
way("101 23 bad") assert(pin)
way("clear") assert(not pin and not h.visible)
way("68,6 45,2 Test") assert(pin)
local other=UiMapPoint.CreateFromCoordinates(1421,.1,.1)
pin=other way("clear") assert(pin==other)
print("PASS Brujula")
