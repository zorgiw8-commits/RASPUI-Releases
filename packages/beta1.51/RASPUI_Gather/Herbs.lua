local _,N=...
local G=N.GuildHerbs
local items,objects={},{}
for i,p in ipairs(N.HerbData.plants) do items[p.item]=i;objects[p.object]=i end
local aliases={[36]=1428,[83]=1452,[76]=1447,[78]=1449}
local db,pending,last,cast
local function inventory(id)
 return (C_Item and C_Item.GetItemCount or GetItemCount)(id,false)
end
local function location()
 local m=C_Map.GetBestMapForUnit("player")
 if not m or m<=0 then return end
 local pos=C_Map.GetPlayerMapPosition(m,"player")
 if not pos then return end
 local x,y=pos:GetXY()
 if x>=0 and y>=0 and x<=1 and y<=1 and x+y>0 then return aliases[m] or m,x*100,y*100 end
end
local function spell(unit,_,id)
 if unit~="player" then return end
 local name=(C_Spell and C_Spell.GetSpellName or GetSpellInfo)(id)
 if name=="Herbalism" or name=="Herb Gathering" or name=="Herboristería" or name=="Recolectar hierbas" then
  cast=GetTime()
  if pending then pending.cast=true end
 end
end
local function source(slot)
 local sources={GetLootSourceInfo(slot)}
 local obj,guid
 for j=1,#sources,2 do
  local s=sources[j]
  if type(s)=="string" then
   if not s:find("^GameObject%-") then return false end
   local id=tonumber(s:match("^GameObject%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
   if id and id>0 and not objects[id] then return false end
   if guid and guid~=s then return false end
   obj,guid=objects[id],s
  end
 end
 return obj,guid
end
local function capture()
 if pending or not db then return end
 local m,x,y=location()
 if not m then return end
 local p={m=m,x=x,y=y,t=GetServerTime(),cast=cast and GetTime()-cast<2,slots={}}
 for i=1,GetNumLootItems() do
  local id=tonumber((GetLootSlotLink(i) or ""):match("item:(%d+)"))
  if items[id] then
   local ok,k,guid=pcall(source,i)
   if ok and k==false then return end
   if ok and k then
    if p.guid and p.guid~=guid then return end
    p.k,p.guid=k,guid
   end
   local _,_,q=GetLootSlotInfo(i)
   p.slots[#p.slots+1]={id=id,before=inventory(id),n=q or 1}
  end
 end
 if #p.slots>0 then pending=p end
end
local function settle(p)
 if p.done then return end
 local k=p.k
 if not k and p.cast and #p.slots==1 then k=items[p.slots[1].id] end
 if not k then return end
 local loot,found={},false
 for i=1,#N.HerbData.plants do loot[i]=0 end
 for _,s in ipairs(p.slots) do
  local n=math.min(s.n,inventory(s.id)-s.before)
  if n>0 then found=true;loot[items[s.id]]=n end
 end
 if not found then return end
 p.done=true
 if last and last.m==p.m and last.k==k and math.abs(p.t-last.t)<3 and math.abs(p.x-last.x)<.08 and math.abs(p.y-last.y)<.08 then return end
 p.k=k;last=p
 db.serial=db.serial+1
 db.rows[#db.rows+1]=table.concat({"RH2",db.id,db.serial,p.t,p.m,0,"RECOGIDA",k,math.floor(p.x*100+.5),math.floor(p.y*100+.5),table.concat(loot,":"),k},",")
 G.record(p.m,k,0,p.t,"RECOGIDA",p.x,p.y)
end
local f=CreateFrame("Frame")
for _,e in ipairs({"PLAYER_LOGIN","LOOT_READY","LOOT_OPENED","LOOT_CLOSED","UNIT_SPELLCAST_SUCCEEDED"}) do f:RegisterEvent(e) end
f:SetScript("OnEvent",function(_,e,...)
 if e=="PLAYER_LOGIN" then
  RaspuGatherDB=RaspuGatherDB or {}
  db=RaspuGatherDB
  db.id=db.id or GetServerTime().."-"..math.random(100000,999999)
  db.rows=db.rows or {};db.serial=db.serial or #db.rows
  G.init(db,function() end)
  SLASH_RASPUGATHER1="/raspugather"
  SlashCmdList.RASPUGATHER=function(arg)
   if arg=="pausar" then G.setSharing(false) elseif arg=="activar" then G.setSharing(true) end
   print("Gather · "..#db.rows.." registros · "..G.label())
  end
 elseif e=="UNIT_SPELLCAST_SUCCEEDED" then pcall(spell,...)
 elseif e=="LOOT_CLOSED" then
  local p=pending;pending=nil;cast=nil
  if p then
   C_Timer.After(.35,function() pcall(settle,p) end)
   C_Timer.After(1,function() pcall(settle,p) end)
  end
 else pcall(capture) end
end)
