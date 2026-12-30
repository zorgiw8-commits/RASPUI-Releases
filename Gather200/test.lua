local frames,packets={},{}
local function noop() end
local function surface()
 local p={textures={},IsVisible=function()return true end,GetSize=function()return 1000,700 end,GetWidth=function()return 160 end,GetHeight=function()return 160 end,GetZoom=function()return 0 end}
 function p:CreateTexture()
  local t={SetPoint=noop,ClearAllPoints=noop,SetSize=noop,SetVertexColor=noop,Show=function(s)s.show=true end,Hide=function(s)s.show=false end,SetTexture=function(s,id)s.id=id end}
  table.insert(self.textures,t);return t
 end
 function p:count()
  local n=0
  for _,t in ipairs(self.textures) do if t.show then n=n+1 end end
  return n
 end
 return p
end
function CreateFrame()
 local f={RegisterEvent=noop,SetScript=function(s,k,v)s[k]=v end}
 table.insert(frames,f);return f
end
local zone=9999
local guild="Test"
function GetGuildInfo() return guild end
function GetRealmName() return "Test" end
function UnitName()return "Test" end
function GetServerTime()return 10000 end
function GetTime()return 100 end
C_ChatInfo={RegisterAddonMessagePrefix=function()return true end,SendAddonMessage=function(p,m,ch)assert(ch=="GUILD");if m:sub(1,2)=="L " then packets[#packets+1]=m end end}
local mode=182
function GetProfessions()return 1 end
function GetProfessionInfo()return "test",nil,nil,nil,nil,nil,mode end
local qty=0
C_Item={GetItemIconByID=function(i)return i end,GetItemCount=function()return qty end}
C_Map={GetBestMapForUnit=function()return zone end,GetMapWorldSize=function()return 4000,3000 end,GetPlayerMapPosition=function()return {GetXY=function()return .5,.5 end} end}
function GetNumLootItems()return 1 end
function GetLootSlotLink()return "item:2447" end
function GetLootSlotInfo()return nil,nil,1 end
function GetLootSourceInfo()return "GameObject-0-1-2-3-1618-ABC",1 end
C_Timer={After=function(t,f)f()end}
SlashCmdList={}
local function start(db)
 RaspuGatherDB=db
 frames={}
 Minimap=surface(); WorldMapFrame=surface()
 WorldMapFrame.GetCanvas=function(s)return s end
 WorldMapFrame.GetMapID=function()return zone end
 local N={}
 for _,f in ipairs({"HerbData","Resources","Atlas","GuildHerbs","Herbs","Pins"}) do
  assert(loadfile("RASPUI_Gather/"..f..".lua"))("RASPUI_Gather",N)
 end
 assert(#N.HerbData.plants==30)
 local n=0
 for _,s in pairs(N.Atlas) do for i=1,#s,12 do
  local code=tonumber(s:sub(i+8,i+11));assert(N.Ore[code] or N.Herb[code]);n=n+1
 end end
 assert(n==32655)
 for i=2,3 do frames[i]:OnEvent("PLAYER_LOGIN") end
 return N
end
local function tick()frames[3]:OnUpdate(1.1)end
start()
frames[2]:OnEvent("LOOT_READY");qty=1;frames[2]:OnEvent("LOOT_CLOSED")
frames[1]:OnUpdate(1);assert(#packets==1)
local N=start()
local function receive()frames[1]:OnEvent("CHAT_MSG_ADDON","RGHerbLive1",packets[1],"GUILD","Test");tick()end
receive();receive()
assert(WorldMapFrame:count()==1 and Minimap:count()==1)
assert(WorldMapFrame.textures[1].id==2447 and Minimap.textures[1].id:find("Ring"))
start(RaspuGatherDB);tick();assert(WorldMapFrame:count()==1)
guild="Other";tick();assert(WorldMapFrame:count()==0)
zone=1452;tick();assert(WorldMapFrame:count()>0)
mode=186;tick();assert(WorldMapFrame:count()>0)
mode=0;tick();assert(WorldMapFrame:count()==0 and Minimap:count()==0)
print("PASS: standalone, 32655 nodes, loot, guild transfer, duplicate, reload, isolation, profession filters")
