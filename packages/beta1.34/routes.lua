math.atan2=math.atan
local buttons,frames={},{}
local methods={}
function methods:Hide()self.visible=false end
function methods:SetShown(v)self.visible=v end
function methods:IsShown()return self.visible end
local function nothing()end
local function new()
 local o=setmetatable({},{__index=function(t,k)return methods[k] or nothing end})
 frames[#frames+1]=o
 return o
end
methods.CreateTexture=new;methods.CreateFontString=new
function methods:SetScript(k,v)self[k]=v end
function methods:SetText(v)self.s=v;buttons[v]=self end
function methods:GetText()return self.s end
function methods:SetRotation(a) assert(a==a);rot=a end
Minimap={GetFrameLevel=function()return 1 end};CreateFrame=new;C_Timer={After=function(t,f)f()end}
local x,y=.5,.592
C_Map={GetBestMapForUnit=function()return 1428 end,GetPlayerMapPosition=function()return {GetXY=function()return x,y end}end}
function GetPlayerFacing()return 6.28 end
function GetServerTime()return 12345 end
function GetNumLootItems()return 2 end
function GetLootSlotLink(s)return s==1 and 'item:13463' or 'item:13468' end
function GetLootSlotInfo()return nil,nil,1 end
local guid='GameObject-0-1-2-3-176584-ABC'
function GetLootSourceInfo()return guid end
local amt=0
function GetItemCount()return amt end
Auctionator={API={v1={GetAuctionPriceByItemID=function()return 10000 end}}}
UIParent={GetWidth=function()return 1920 end,GetHeight=function()return 1080 end}
UISpecialFrames={};strlower=string.lower;UnitName=function()return "Javi" end
function methods:Show()self.visible=true;if rawget(self,"OnShow") then self:OnShow() end end
function methods:CreateFontString()local b=new();b.owner=self;return b end
function methods:GetHighlightTexture()return self end
function CreateFrame(t,n,parent)local a=new();if n then _G[n]=a end;return a end
local S={L=function(x)return x end}
assert(loadfile("RASPUI/Init.lua"))("RASPUI",S)
frames[1]:OnEvent("ADDON_LOADED","RASPUI")
assert(loadfile("RASPUI/Hub.lua"))("RASPUI",S)
S.cfg.active.Mining=true;S.live.Mining=true
S.openMining=function() S.mined=true end
dofile('RASPUI_Mining/Routes.lua')
dofile('RASPUI_Mining/Herbs.lua')
local f=frames[#frames]
local function click(s)local b=assert(buttons[s],s).owner;b:OnClick() end
local function event(e)f:OnEvent(e) end
event("PLAYER_LOGIN")
assert(#S.modules==15 and S.modules[1][2]=="RaspuRutas")
RASPUIMap:OnClick("LeftButton");click("RaspuRutas");click("Minería");assert(S.mined);S.home();click("RaspuRutas");click("Herboristería");assert(RUIHerbs:IsShown())
click("Iniciar");click("Inicio");assert(RASPUIHome:IsShown() and not RUIHerbs:IsShown())
for i=1,240 do f:OnUpdate(1/240) end
assert(rot and buttons['Dreamfoil  1/3'])
click('RaspuRutas');click('Herboristería');assert(RUIHerbs:IsShown())
click('Dreamfoil · 3');click('Siguiente');click('Vacío');click('Vista')
local rows=RaspuRutasHerbsDB.rows
assert(#rows==2)
event('LOOT_READY');event('LOOT_OPENED');amt=1;event('LOOT_CLOSED')
assert(#rows==3 and rows[3]:find('RECOGIDA,1') and rows[3]:find('1:0:0:1:0'))
event('LOOT_OPENED');event('LOOT_CLOSED');assert(#rows==3)
guid=nil;event('LOOT_OPENED');amt=2;event('LOOT_CLOSED');assert(rows[4]:find('DUDOSO,0'))
click('Pausar');click('Vacío');assert(#rows==4)
for _,r in ipairs(rows) do print(r) end
