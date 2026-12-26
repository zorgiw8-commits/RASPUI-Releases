local buttons,output={},{}
function frameDummy() end
function hooksecurefunc(_,_,fn) use=fn end
C_Container={UseContainerItem=function()end,GetContainerItemID=function() return 16885 end}
assert(loadfile("RASPUI_Pockets/Main.lua"))
local ev,timer,now,dead,cash,items=nil,nil,100,false,1000,1
local frame=setmetatable({},{__index=function() return function() end end})
function frame:SetScript(k,v) if k=="OnEvent" then ev=v elseif k=="OnClick" then table.insert(buttons,v) end end
function frame:SetText(v) output[v]=true end
function CreateFrame() return frame end
function frame:CreateTexture() return frame end
function frame:CreateFontString() return frame end
C_Timer={After=function(t,fn)timer=fn end,NewTicker=function() end}
local P={cfg={enabled=true},rogue=true}
RASPUIShared={enabled=function()return true end,tools={pockets=P,safe=function() return true end,call=function(fn,...) if fn then return fn(...) end end,walk=function(a,b,fn) fn({itemID=12,stackCount=items}) return 1 end}}
function GetTime() return now end
function GetMoney() return cash end
function GetInstanceInfo() return "Blackrock Depths" end
function UnitGUID() return "Creature-0-0-0-0-9499-000" end
function UnitIsDeadOrGhost() return dead end
function GetLootSourceInfo() return UnitGUID(),1 end
function GetNumLootItems() return 1 end
function GetLootSlotLink() return "item:12" end
function GetItemInfo() return nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,125 end
function RASPUIShared.money(n,size) return tostring(n).."@"..size end
dofile('RASPUI_Pockets/BRD.lua')
ev(nil,'PLAYER_ENTERING_WORLD')
local db=P.cfg.brd
P.recordPick({cash=900,before={[12]=1}})
timer()
assert(db.pick.cash==100)
ev(nil,'PLAYER_REGEN_DISABLED')
now=175;dead=true;ev(nil,'UNIT_HEALTH','target')
ev(nil,'PLAYER_REGEN_ENABLED')
ev(nil,'LOOT_READY');ev(nil,'LOOT_OPENED')
cash=21000;items=2
ev(nil,'LOOT_CLOSED');timer();timer()
local r=db.bosses[1]
assert(r.last==75 and r.kills==1 and r.cash==20000 and r.items[12]==1 and db.pick.cash==100)
print('OK')
assert(db.bossTime==75)
now=220;dead=false;ev(nil,"PLAYER_REGEN_DISABLED")
now=265;ev(nil,"PLAYER_REGEN_ENABLED")
now=640;ev(nil,"PLAYER_LEAVING_WORLD")
assert(db.total==540 and db.bossTime==120 and db.total-db.bossTime==420)
now=800;ev(nil,"PLAYER_ENTERING_WORLD");assert(db.total==540)
function GetItemInfo(id) return "Test","item:"..id,nil,nil,nil,nil,nil,nil,nil,nil,125,2,1,2 end
function GetLootSourceInfo() return "Item-1",1 end
use(0,1)
ev(nil,"LOOT_READY");ev(nil,"LOOT_OPENED")
cash=cash+500;items=3
output={}
ev(nil,"LOOT_CLOSED");timer()
assert(db.pick.cash==600 and db.pick.items[12]==1 and r.cash==20000)
assert(output["|cffffffff725@14|r"] and output["|cffffffff20125@14|r"])
assert(output["00:07:00"] and output["00:02:00"])
Auctionator={API={v1={GetAuctionPriceByItemID=function(_,id) return 250 end}}}
output={};buttons[2]()
assert(output["|cffffffff850@14|r"] and output["|cffffffff20250@14|r"])
Auctionator=nil
buttons[2]();output={};buttons[2]()
assert(output["Sin precio AH · se usa vendedor"] and output["|cffffffff725@14|r"])
print("timer/boxes/auction OK")

assert(output["|cffffffff104@10|r /min"] and output["|cffffffff10063@10|r /min"])
