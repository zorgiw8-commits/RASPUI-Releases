local frames,packets={},{}
function CreateFrame(kind)
 assert(kind=="Frame")
 local f={RegisterEvent=function()end,SetScript=function(self,k,v) self[k]=v end}
 frames[#frames+1]=f;return f
end
local time,map,qty,source=1000,36,0,"GameObject-0-1-2-3-176584-123"
function GetServerTime() return time end
GetTime=GetServerTime
function GetGuildInfo() return "A",nil,nil,"Realm" end
function GetNumLootItems() return 1 end
function GetLootSlotLink() return "item:13463:" end
function GetLootSourceInfo() return source,1 end
function GetLootSlotInfo() return nil,nil,1 end
function GetItemCount() return qty end
C_Map={GetBestMapForUnit=function()return map end,GetPlayerMapPosition=function()return {GetXY=function()return .42,.31 end}end}
C_Timer={After=function(_,fn) fn() end}
C_ChatInfo={RegisterAddonMessagePrefix=function() return true end,SendAddonMessage=function(p,m,c) assert(c=="GUILD");packets[#packets+1]={p,m,c} end}
SlashCmdList={}
local function boot(saved)
 frames={};RaspuGatherDB=saved
 local n={}
 for _,s in ipairs({"HerbData","GuildHerbs","Herbs"}) do assert(loadfile("RASPUI_Gather/"..s..".lua"))("RASPUI_Gather",n) end
 assert(#frames==2)
 frames[2]:OnEvent("PLAYER_LOGIN")
 return frames[1],frames[2],RaspuGatherDB,n.GuildHerbs
end
local a,f,db,g=boot({rows={"old"},serial=1})
local b,_,other=boot()
local function pick(n)
 f:OnEvent("LOOT_READY");f:OnEvent("LOOT_OPENED");qty=qty+n;f:OnEvent("LOOT_CLOSED")
 a:OnUpdate(1);time=time+5
end
pick(1)
assert(#db.rows==2 and db.rows[1]=="old" and db.rows[2]:find("1428,0,RECOGIDA,1,4200,3100"))
assert(packets[1][2]:match("^L "))
for i=1,2 do b:OnEvent("CHAT_MSG_ADDON",unpack(packets[1])) end
assert(other.network["Realm/A"].count==1)
map=83;pick(1);assert(db.rows[3]:find("1452,0,RECOGIDA"))
pick(0);assert(#db.rows==3)
source="Creature-0-1-2-3-176584-123";pick(1);assert(#db.rows==3)
source=nil;pick(1);assert(#db.rows==3)
C_Spell={GetSpellName=function()return "Herbalism" end}
f:OnEvent("UNIT_SPELLCAST_SUCCEEDED","player","cast",1);pick(1);assert(#db.rows==4)
g.setSharing(false)
a,f,db,g=boot(db)
local sent=#packets
source="GameObject-0-1-2-3-176584-456";pick(1)
assert(#packets==sent and #db.rows==5)
print("PASS: two clients, inventory, zone switch, history, pause")
