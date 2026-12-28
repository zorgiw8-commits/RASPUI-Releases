local frames,now,sounds={},20,0
local proto={}
local function obj() return setmetatable({},{__index=function(t,k) return proto[k] or function() end end}) end
function CreateFrame() local p=obj();frames[#frames+1]=p;return p end
proto.CreateTexture=obj;proto.CreateFontString=obj
function proto:SetScript(k,v)self[k]=v end
function proto:Show()self.visible=true end
function proto:Hide()self.visible=false end
function proto:IsShown()return self.visible end
function proto:GetMapID()return 1422 end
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
dofile("RASPUI_Crusader/Crusader.lua")
local f=frames[1]
tick();assert(#frames==11)
units.nameplate1={dead=true,guid="Creature-0-1-2-3-4494-123"}
f:OnEvent("NAME_PLATE_UNIT_ADDED","nameplate1");assert(sounds==0)
units.nameplate1.dead=false;tick();assert(sounds==1 and frames[2].visible)
now=26;units.target=units.nameplate1;f:OnEvent("PLAYER_TARGET_CHANGED");tick();assert(sounds==1 and not frames[2].visible)
units.mouseover={dead=false,name="Other"};tick();assert(sounds==1)
units.mouseover.name="Scarlet Spellbinder";tick();assert(sounds==2)
SlashCmdList.RASPUCRUSADER("");assert(sounds==3)
WorldMapFrame:Hide();tick();assert(not frames[3].visible)
print("PASS")
