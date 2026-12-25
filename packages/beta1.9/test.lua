for _,v in ipairs(arg) do assert(loadfile(v)) end
local function noop() end
local M={draw=noop,hide=noop,nativeClose=noop,openCompact=noop}
RASPUIShared={enabled=function()return true end,legacy={},Mail=M}
local event
function CreateFrame()return {RegisterEvent=noop,SetScript=function(_,_,f)event=function(e) f(nil,e) end end} end
strlower=string.lower
time=os.time
function GetRealmName()return "Test" end
function UnitName()return "Javi" end
local q,box={},{}
C_Timer={After=function(t,f)if t<6 then assert(t~=0.4) table.insert(q,f) end end}
local function run() for i=1,100 do if #q==0 then return end table.remove(q,1)() end error('loop') end
function GetInboxNumItems() return #box end
function GetInboxHeaderInfo(i)
 local r=box[i]
 return nil,nil,"Test",r[1],r[2],r.cod or 0,10,r[3],true,false,false,true,r.gm
end
function GetInboxItem(i,s)if s<=box[i][3] then return "item",123,0,1 end end
function InboxItemCanDelete(i)return not box[i].lock end
local function update()event('MAIL_INBOX_UPDATE')end
local deleted,bundles=0,0
function DeleteInboxItem(i)
 local r=box[i] assert(r[2]==0 and r[3]==0 and not r.lock and not r.gm and not r.cod and r[1]~='text')
 deleted=deleted+1 table.remove(box,i) update()
end
function TakeInboxMoney(i) box[i][2]=0 update() end
function TakeInboxItem(i,s) box[i][3]=box[i][3]-1 update() end
function AutoLootMailItem(i)
 bundles=bundles+1
 local r=box[i]
 if r.fail then error('unsupported') end
 if r[2]>0 then TakeInboxMoney(i) end
 assert(box[i]==r)
 if r.auto then table.remove(box,i) else r[3]=0 end update()
end
dofile('RASPUI_Mail/Mail/Core.lua')
event('PLAYER_LOGIN')
box={{'text',0,0},{'A',20,2},{'B',15,0},{'C',0,1},{'D',1,3,auto=true},{'E',0,1,lock=true},{'F',0,1,cod=1},{'G',1,0,gm=true}}
event('MAIL_SHOW') run()
M.openAll() run()
assert(deleted==3 and bundles==2 and #box==4 and M.gold==36 and not M.busy)
box={{'Z',12,1}} update() M.takeAllGold() run() assert(#box==1 and M.gold==48)
M.takeOne(M.list[1],M.list[1].items[1]) run() assert(#box==0 and not M.busy)
box={{'X',2,3,fail=true}} update() M.openAll() run() assert(#box==0)
box={{'N',0,1}} update() M.takeOne(M.list[1],M.list[1].items[1]) box[1][2]=5 update() run() assert(deleted==5) 
print("OK")
