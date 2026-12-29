local path='RASPUI_Wintersaber/'
for line in io.lines(path..'RASPUI_Wintersaber.toc') do if line:match('lua$') then assert(loadfile(path..line)) end end
local T={cfg={autoGloves=true},inWinter=function() return winter end}
RASPUIShared={tigerGang=T,enabled=function()return true end}
function CreateFrame() return {RegisterEvent=function()end,SetScript=function(_,_,fn)event=fn end} end
local t=1
function GetTime()return t end
function GetCursorInfo() if cursor then return 'item',cursor.itemID end end
function IsMounted()return mounted end
function InCombatLockdown()return combat end
function UnitIsDeadOrGhost()return false end
UnitOnTaxi=UnitIsDeadOrGhost
local hand={itemID=12,g='A',hyperlink='a'}
local bags={{itemID=12,g='B',hyperlink='a'},{itemID=284266,isBound=true}}
function GetInventoryItemID()return hand.itemID end
function GetInventoryItemLink()return hand.hyperlink end
ItemLocation={CreateFromEquipmentSlot=function()return hand end,CreateFromBagAndSlot=function(_,b,n)return bags[n]end}
C_Item={GetItemGUID=function(l)return l.g end}
C_Container={GetContainerNumSlots=function(b)return b==0 and 2 or 0 end,GetContainerItemInfo=function(b,n)return bags[n] end,PickupContainerItem=function(b,n)cursor=bags[n] pos=n end}
function EquipCursorItem(s)assert(s==10)bags[pos],hand,cursor=hand,cursor,nil end
local timers={}
C_Timer={After=function(d,f)table.insert(timers,function()t=t+d f()end)end}
local function run()
 for i=1,20 do if #timers==0 then return end table.remove(timers,1)() end error('loop') end
dofile(path..'Gloves.lua')
local function check(id)T.updateHands() run() assert(hand.itemID==id) end
mounted=true check(12) winter=true check(284266) combat=true mounted=false check(284266) combat=false check(12) assert(hand.g=='A')
mounted=true check(284266) winter=false check(12) winter=true check(284266) T.cfg.autoGloves=false check(12)
T.cfg.autoGloves=true bags[2].isBound=false check(12)
print('Gloves OK')
function UnitGUID()return 'Creature-0-0-0-0-10618-1' end
function IsShiftKeyDown()return false end
function GetQuestID()return 5201 end
function GetNumQuestChoices()return 0 end
function GetQuestReward()reward=true end
function AcceptQuest()accepted=true end
C_GossipInfo={GetAvailableQuests=function()return {{questID=5201}}end,SelectAvailableQuest=function()event(nil,'QUEST_DETAIL')end}
dofile(path..'Main.lua')
event(nil,'QUEST_COMPLETE') assert(reward) event(nil,'QUEST_TURNED_IN',5201) run() assert(accepted)
print('Rivern OK')
local function noop()end
local function frame()
 return setmetatable({SetScript=function(self,k,f) self[k]=f end,CreateTexture=frame,CreateFontString=frame},{__index=function()return noop end})
end
local frames={}
function CreateFrame()local f=frame() frames[#frames+1]=f return f end
local sent=0
C_ChatInfo={RegisterAddonMessagePrefix=noop,SendAddonMessage=noop,SendChatMessage=function()sent=sent+1 end}
T.cfg={ekoArrow=true,ekoChat=true} T.place=noop
function IsInGroup()return true end
function IsInRaid()return false end
C_Map={GetBestMapForUnit=function()return 1452 end,GetPlayerMapPosition=function()return {x=.5,y=.5} end,GetWorldPosFromMapPos=function(m,p)return 1,p end}
function CreateVector2D(x,y)return {x=x*1000,y=y*1000} end
function GetNumSubgroupMembers()return 1 end
function UnitFullName()return "Other" end
GetUnitName=UnitFullName
function GetServerTime()return 100 end
local a,b='Creature-0-0-0-0-99-AAA','Creature-0-0-0-0-99-BBB'
function GetNumLootItems()return 1 end
function GetLootSlotLink()return '|Hitem:12431:0' end
function GetLootSourceInfo()return src,1,extra,1 end
dofile(path..'EkoArrow.lua') dofile(path..'Echo.lua')
local e=frames[1].OnEvent
local function remote(id)e(nil,'CHAT_MSG_ADDON','FWEko1','D|100|1452|500000|500000|'..id,'PARTY','Other')end
local function take(id,n,m)
 src=id extra=m e(nil,'LOOT_READY')
 frames[3].OnEvent(nil,'CHAT_MSG_LOOT',GetLootSlotLink(),'Me',nil,nil,nil,nil,nil,nil,nil,nil,0,UnitGUID())
 e(nil,'LOOT_CLOSED') assert(sent==n,'chat count '..sent)
end
remote(a) take(a,0) take(b,1)
e(nil,'PLAYER_ENTERING_WORLD') remote(a) take(a,2,b)
e(nil,'PLAYER_ENTERING_WORLD') T.cfg.ekoArrow=false remote(a) take(a,2) take(b,3)
print('Chat OK')
