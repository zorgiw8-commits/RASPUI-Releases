local frames={}
local proto={}
local function obj() return setmetatable({},{__index=function(t,k)return proto[k] or function()end end}) end
function CreateFrame(kind,name,parent)
 local o=obj();o.parent=parent;frames[#frames+1]=o
 if name then _G[name]=o end;return o
end
proto.CreateFontString=obj;proto.CreateTexture=obj
function proto:GetParent()return self.parent end
function proto:SetScript(e,f)self[e]=f end
function proto:Show()self.visible=true end
function proto:IsShown()return self.visible==true end
function proto:Hide()self.visible=false end
function proto:SetText(s)self.value=s end
function proto:SetMapID(i)self.id=i end
function proto:GetMapID()return self.id end
function proto:GetCanvas()return self end
function proto:GetEffectiveScale()return 1 end
function proto:GetFrameLevel()return 2 end
function proto:GetWidth()return 1000 end
function proto:GetHeight()return 600 end
function ShowUIPanel(f)f:Show()end
WorldMapFrame=obj();UIParent=obj();UISpecialFrames={}
function GetServerTime()return 1000 end
function GetGuildInfo()return 'G',nil,nil,'Realm' end
function UnitName()return "Javi" end
SlashCmdList={};C_ChatInfo={RegisterAddonMessagePrefix=function()return true end}
C_Map={GetMapInfo=function(id)return {name="Zone"..id} end}
local n={}
for _,file in ipairs({'HerbData','GuildHerbs','Herbs','Informe'}) do
 assert(loadfile('RASPUI_Gather/'..file..'.lua'))('RASPUI_Gather',n)
end
frames[2]:OnEvent('PLAYER_LOGIN')
local function packet(op,num,m,who)
 frames[1]:OnEvent("CHAT_MSG_ADDON","RGHerbLive1",op.." 999-123 "..num.." "..m..",1,0,999,R,1500,6500,0,0","GUILD",who)
end
packet("L",1,1428,"Alice")
packet("L",1,1428,"Alice")
packet("D",2,1428,"Bob")
packet("L",3,1428,"Alice")
packet("L",4,1447,"Alice")
packet("L",5,1447,"Carol")
n.GuildHerbs.record(1428,1,0,999,"RECOGIDA",32,30)
local list=n.report()
assert(#list==4 and list[1].name=="Alice" and list[1].n==3 and #list[1].maps==2)
assert(list[1].maps[1].spots[1].n==2 and #list[1].maps[1].spots==1)
for _,p in ipairs(list)do assert(p.name~="Bob") end
SlashCmdList.RASPUINFORME()
assert(RaspuGatherInforme.visible)
for _,b in ipairs(frames)do if b.entry==list[1] or b.row==1 then b:OnClick();break end end
assert(WorldMapFrame.id==1428 and RaspuGatherZona.visible and frames[#frames].data.n==2)
for _,b in ipairs(frames) do if b.parent==RaspuGatherZona and b.label.value==">" then b:OnClick();break end end
assert(WorldMapFrame.id==1447 and frames[#frames].data.n==1)
assert(#n.GuildHerbs.currentRecords().logs["999-123"]==5)
print("PASS: names, relays, duplicates, maps, all rows preserved")
