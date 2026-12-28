function GetServerTime()return math.floor(GetTime())end
local frames,now,sounds={},20,0
local proto={}
local function obj() return setmetatable({},{__index=function(t,k) return proto[k] or function() end end}) end
function CreateFrame() local p=obj();frames[#frames+1]=p;return p end
proto.CreateTexture=obj;proto.CreateFontString=obj
function proto:SetScript(k,v)self[k]=v end
function proto:Show()self.visible=true end
function proto:Hide()self.visible=false end
function proto:IsShown()return self.visible end
local mapID=1422
function proto:GetMapID()return mapID end
function proto:SetFrameLevel(n)self.level=n end
function proto:SetPoint(_,c,_,x,y) self.parent=c;self.x=x;self.y=y end
function proto:GetCanvas()return self end
function proto:GetEffectiveScale()return 1 end
function proto:GetFrameLevel()return 1 end
function proto:GetWidth()return 1000 end
function proto:GetHeight()return 600 end
WorldMapFrame=obj();WorldMapFrame:Show()
SlashCmdList={};C_Timer={NewTicker=function(_,fn)tick=fn end}
function GetTime()return now end
function PlaySound(id)assert(id==8959);sounds=sounds+1 end
local units={}
function UnitExists(u)return units[u] end
function UnitIsPlayer()return false end
function UnitIsVisible()return true end
function UnitIsDeadOrGhost(u)return units[u].dead end
function UnitGUID(u)return units[u].guid end
function UnitName(u)return units[u].name end
UIParent=obj();GameTooltip=obj()
local settingsPanel
Settings={RegisterCanvasLayoutCategory=function(p,name)assert(name=="RaspuCrusader");return p end,RegisterAddOnCategory=function(p)settingsPanel=p end}
dofile("RASPUI_Crusader/Crusader.lua")
local f=frames[1]
tick();assert(#frames==16 and settingsPanel==frames[3])
units.nameplate1={dead=true,guid="Creature-0-1-2-3-4494-123"}
f:OnEvent("NAME_PLATE_UNIT_ADDED","nameplate1");assert(sounds==0)
units.nameplate1.dead=false;tick();assert(sounds==1 and frames[2].visible)
now=26;units.target=units.nameplate1;f:OnEvent("PLAYER_TARGET_CHANGED");tick();assert(sounds==1 and not frames[2].visible)
units.mouseover={dead=false,name="Other"};tick();assert(sounds==1)
units.mouseover.name="Scarlet Spellbinder";tick();assert(sounds==2)
SlashCmdList.RASPUCRUSADER("");assert(sounds==3)
WorldMapFrame:Hide();tick();assert(not frames[8].visible)
print("PASS")
f:OnEvent("PLAYER_LOGIN")
units.target=nil;units.mouseover=nil
local function spawn(n)
 units.nameplate1={dead=false,guid="Creature-0-1-2-3-4494-"..n}
 f:OnEvent("NAME_PLATE_UNIT_ADDED","nameplate1")
end
local function kill()
 units.nameplate1.dead=true
 f:OnEvent("UNIT_HEALTH","nameplate1");tick()
 f:OnEvent("NAME_PLATE_UNIT_REMOVED","nameplate1")
 units.nameplate1=nil
end
local db=RaspuCrusaderTimes
f:OnEvent("PLAYER_ENTERING_WORLD");spawn(1);kill()
now=now+290;spawn(2);assert(#db.samples==0 and db.events[#db.events].kind=="avistamiento")
C_Map={GetBestMapForUnit=function()return 1422 end,GetPlayerMapPosition=function(_,u)assert(u~="player");return {GetXY=function()return .554,.3434 end} end}
f:OnEvent("PLAYER_ENTERING_WORLD")
f:OnEvent("NAME_PLATE_UNIT_ADDED","nameplate1")
kill();now=now+315;spawn(3);assert(#db.samples==1 and db.samples[1].seconds==315 and db.samples[1].point==8)
f:OnEvent("NAME_PLATE_UNIT_REMOVED","nameplate1")
now=now+60;spawn(3);assert(#db.samples==1)
frames[5]:OnClick();local n=#db.events
kill();now=now+310;spawn(4);assert(#db.events==n)
frames[4]:OnClick();local before=sounds
now=now+6;spawn(5);assert(sounds==before and not db.enabled)
frames[4]:OnClick();assert(db.enabled and #db.samples==1)
print("PASS respawn")
units.player={guid="Player-1-A"}
units.pet={guid="Pet-1-A"}
local function credit(a,n,id)
 f:OnEvent("PARTY_KILL",a,"Creature-0-1-2-3-"..(id or 4494).."-"..n)
end
f:OnEvent("PLAYER_ENTERING_WORLD",true,false)
assert(db.kills==0)
credit("Player-1-B",1);credit("Player-1-A",1,1111);assert(db.kills==0)
credit("Player-1-A",2);credit("Player-1-A",2);assert(db.kills==1)
credit("Pet-1-A",3);assert(db.kills==2)
issecretvalue=function(v)return v=="Player-1-A"end
credit("Player-1-A",4);assert(db.kills==2);issecretvalue=nil
f:OnEvent("PLAYER_ENTERING_WORLD",false,true);assert(db.kills==2)
frames[4]:OnClick();credit("Player-1-A",5);assert(db.kills==2)
frames[4]:OnClick();frames[7]:OnClick();assert(db.kills==0 and #db.samples==1)
credit("Player-1-A",6);assert(db.kills==1)
f:OnEvent("PLAYER_ENTERING_WORLD",true,false);assert(db.kills==0)
print("PASS kills")
WorldMapFrame:Show();tick()
for i=8,16 do assert(frames[i].visible and frames[i].level>4000) end
assert(math.abs(frames[8].x-549.3)<.01)
mapID=1423;tick();assert(not frames[8].visible)
OpenMapAPI={IsStitched=function()return true end,ArtTopLevel=function()return 5100 end,CanvasFromWorldPos=function(continent,x,y)return x/2,y/2 end}
C_Map.GetWorldPosFromMapPos=function(_,v)return 0,v end
tick();assert(frames[8].visible and frames[8].level>5100 and math.abs(frames[8].x-274.65)<.01)
local child=obj()
WorldMapFrame.GetCanvas=function()error("canvas unavailable")end
WorldMapFrame.ScrollContainer={Child=child}
mapID=1422;OpenMapAPI=nil;tick();assert(frames[8].parent==child and frames[8].visible)
SlashCmdList.RASPUCRUSADER("mapa")
print("PASS map")
