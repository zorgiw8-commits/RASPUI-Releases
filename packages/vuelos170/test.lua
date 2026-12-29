local frames,labels={},{}
local function mock()
 return setmetatable({SetScript=function(s,k,f)s[k]=f end,SetText=function(s,v)s.text=v end,
 SetSize=function(s,w,h)s.w=w s.h=h end,SetShown=function(s,v)s.visible=v end,
 CreateTexture=function()return mock()end,CreateFontString=function()local o=mock() labels[#labels+1]=o return o end},
 {__index=function()return function()end end})
end
function CreateFrame()local o=mock() frames[#frames+1]=o return o end
GameTooltip=mock()
local rank,time,flying,clicks=0,0,false,0
Constants={LegacyConsts={LEGACY_TREE_ADVENTURE_ID=12}}
C_Traits={GetConfigIDByTreeID=function(t)assert(t==12)return 23 end,GetNodeInfo=function(c,n)assert(c==23 and n==110300)return {activeRank=rank} end}
function UnitFactionGroup()return "Alliance" end
function UnitOnTaxi()return flying end
function GetTime()return time end
function GetTaxiMapID()return 1 end
function TaxiNodeGetType(i)return i==1 and "CURRENT" or "REACHABLE" end
function GetNumRoutes(i)return i-1 end
function TaxiGetNodeSlot()return 2 end
function TaxiRequestEarlyLanding()clicks=clicks+1 end
function hooksecurefunc(k,f)Take=f end
C_Timer={After=function()end}
C_TaxiMap={GetAllTaxiNodes=function()return {{slotIndex=1,nodeID=2,name="Stormwind"},{slotIndex=2,nodeID=4,name="Sentinel Hill"},{slotIndex=3,nodeID=5,name="Lakeshire"}} end}
local d={}
assert(loadfile("Times.lua"))("",d)
assert(loadfile("Vuelos.lua"))("",d)
local b,e=frames[2],frames[3]
assert(b.w==25 and b.h==25)
for r=0,1 do
 rank=r
 e.OnEvent()
 Take(2)
 flying=true
 e:OnUpdate(.2)
 print(rank,labels[2].text)
 assert(labels[2].text==(r==0 and "1:18" or "1:05"))
 assert(not b.visible)
 flying=false e:OnUpdate(.2)
end
Take(3) flying=true e:OnUpdate(.2)
assert(b.visible)
b:OnClick() b:OnClick()
assert(clicks==1)
print("OK")