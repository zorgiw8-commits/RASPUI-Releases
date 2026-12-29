assert(loadfile("RASPUI_Trinkets/Main.lua"))
local now,mount,combat,bag,slot,cursor=0,false,false,11122,321,false
local event,task
RASPUIShared={enabled=function()return true end,tools={me={},walk=function(a,b,f) f({itemID=bag}) end}}
function CreateFrame()return {RegisterEvent=function()end,SetScript=function(_,_,cb)event=cb end} end
function GetTime()return now end
function IsMounted()return mount end
function InCombatLockdown()return combat end
function UnitAffectingCombat()return combat end
function UnitOnTaxi()return false end
function GetCursorInfo()return cursor end
function GetInventoryItemID(_,i)if i==14 then return slot end return 222 end
C_Timer={After=function(t,f)task=function() now=now+t f() end end}
C_Item={EquipItemByName=function(id,i)assert(not combat and not cursor and i==14 and id==bag) slot,bag=bag,slot end}
dofile("RASPUI_Trinkets/Mount.lua")
function check(m,c,s,e)
 mount,combat=m,c
 event(nil,e or "PLAYER_MOUNT_DISPLAY_CHANGED")
 for i=1,10 do if not task then break end local f=task task=nil f() end
 assert(slot==s,tostring(slot).." expected "..s)
end
check(true,false,11122)
check(false,true,11122)
check(false,false,321,"PLAYER_REGEN_ENABLED")
check(true,false,11122)
check(true,false,11122,"PLAYER_REGEN_ENABLED")
check(false,false,321)
check(true,false,11122)
slot=555
check(true,false,555,"BAG_UPDATE_DELAYED")
check(false,false,555)
bag=11122
cursor=true check(true,false,555)
cursor=false check(true,false,11122,"CURSOR_CHANGED")
check(false,false,555)
bag=400 check(true,false,555)
print("passed")
