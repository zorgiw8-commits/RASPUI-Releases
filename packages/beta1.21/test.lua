local handler,combat,ctrl,shift,cursor,attached=nil,false,false,false,nil,{}
local M={open=true,sending=function()return false end,say=function()end}
RASPUIShared={Mail=M,legacy={},enabled=function()return true end}
C_Timer={After=function(_,fn)fn()end}
function CreateFrame()return {RegisterEvent=function()end,SetScript=function(_,_,fn)handler=fn end} end
function InCombatLockdown()return combat end
function IsControlKeyDown()return ctrl end
function IsAltKeyDown()return false end
function IsShiftKeyDown()return shift end
MailFrame={IsVisible=function()return true end}
SendMailFrame=MailFrame
function GetSendMailItem(i)return attached[i] end
function GetCursorInfo()if cursor then return "item",cursor end end
function ClickSendMailItemButton(i)attached[i]=cursor;cursor=nil end
local ids={10620,10620,3858,12365,999}
C_Container={
 GetContainerNumSlots=function(b)return b==0 and #ids or 0 end,
 GetContainerItemInfo=function(b,s)if b==0 then return {itemID=ids[s]} end end,
 PickupContainerItem=function(b,s)assert(b==0);cursor=ids[s] end
}
local frames={}
local function original()return "original" end
local function frame(name)
 local b={GetName=function()return name end,IsObjectType=function(_,k)return k=="Button" end,
 GetScript=function(self)return self.click end,SetScript=function(self,_,fn)self.click=fn end,
 click=original,idx=#frames+1}
 frames[b.idx]=b
 return b
end
function EnumerateFrames(prev)return frames[prev and prev.idx+1 or 1]end
function issecretvalue(x)return x=="secret" end
local meter=frame({kind="FontString"})
local invalid=frame(5)
local hidden=frame("secret")
local bad=frame(nil);bad.GetName=function()error("unavailable")end
local other=frame("Other");other.GetSlotID=true;other.GetBagID=true
local regular=frame("ContainerFrame1Item1")
local combined=frame("ContainerFrameCombinedBagsItem2")
local elv=frame("ElvUI_ContainerFrameBag0Slot1")
local anonymous=frame(nil)
for _,b in ipairs({regular,combined,anonymous}) do
 b.GetBagID=function()return 0 end
 b.GetSlotID=function()return 1 end
end
ContainerFrame1={Items={regular,anonymous}}
ContainerFrame1Item1=regular
ContainerFrameCombinedBagsItem2=combined
ElvUI_ContainerFrameBag0Slot1=elv
function EnumerateFrames() error("global scan") end
dofile("RASPUI_Mail/Mail/BulkAttach.lua")
combat=true;handler(nil,"MAIL_SHOW");assert(regular.click==original)
combat=false;handler(nil,"PLAYER_REGEN_ENABLED")
local wrapper=regular.click
for i=1,105 do handler(nil,"BAG_UPDATE_DELAYED") end
assert(regular.click==wrapper)
for _,b in ipairs({meter,invalid,hidden,bad,other}) do assert(b.click==original) end
for _,b in ipairs({regular,combined,elv,anonymous}) do
 assert(b.click~=original and b:click("RightButton")=="original" and b:click("LeftButton")=="original")
 ctrl=true;attached={}
 b:click("LeftButton",true);b:click("LeftButton",false)
 assert(#attached==2 and attached[1]==10620 and attached[2]==10620)
 attached={};shift=true;b:click("LeftButton")
 assert(#attached==4 and attached[3]==3858 and attached[4]==12365)
 ctrl=false;shift=false
end
regular.GetName=function()return {}end
ctrl=true;attached={};regular:click("LeftButton");assert(#attached==2)
M.open=false;handler(nil,"MAIL_CLOSED")
for _,b in ipairs(frames)do assert(b.click==original)end
local checked=0
regular.GetScript=function(self) checked=checked+1 return self.click end
M.open=true
for i=1,500 do handler(nil,"PLAYER_REGEN_ENABLED");handler(nil,"BAG_UPDATE_DELAYED") end
assert(checked==0)
handler(nil,"MAIL_SHOW")
assert(regular.click~=original)
handler(nil,"PLAYER_ENTERING_WORLD")
assert(regular.click==original)
print("PASS: damage meter, 105 scans, bag clicks and restore")
