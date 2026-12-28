local _,N=...
local G={}
N.GuildHerbs=G
local api=C_ChatInfo or _G
local prefix="RGHerbLive1"
local registered=false
local zones={}
for _,m in ipairs(N.HerbData.maps) do zones[m.id]=m.plants end
local root,key,state,changed,previous
local queue,sending,requests={}, {}, {}
local timer,heartbeat,dirty,refreshAfter=0,0,false,0
local live,latest
local function guild()
 local name,_,_,realm=GetGuildInfo("player")
 if name then return (realm and realm~="" and realm or GetRealmName()).."/"..name end
end
local function active() return registered and state and state.on end
local function add(msg)
 if #queue<240 and not sending[msg] then queue[#queue+1]=msg;sending[msg]=true end
end
local function advertise()
 for id,list in pairs(state.logs) do
  if #list>0 then add("H "..state.id.." "..id.." "..#list) end
 end
end
local function refresh()
 local k=guild()
 if k==key then return end
 key=k;state=k and root[k] or nil;latest={};if live then pcall(live,"reset") end
 if key and registered and not state then
  state={id=GetServerTime().."-"..math.random(100000,999999),logs={},count=0,on=true}
  root[key]=state
 end
 queue={};sending={};requests={};heartbeat=0;dirty=true;refreshAfter=0
end
function G.init(db,fn,onLive)
 live=onLive;latest={};previous=db.guild143
 db.network=db.network or {};root=db.network;changed=fn
 local ok,v=pcall(api.RegisterAddonMessagePrefix,prefix)
 registered=ok and v~=false
 refresh()
end
function G.label()
 if not registered then return "Sin canal de hermandad" end
 if not key then return "Sin hermandad" end
 if not active() then return "Sincronización pausada" end
 return "Compartiendo · "..state.count.." recibidos"
end
function G.setSharing(on)
 if not root or not registered then return end
 refresh()
 if not key then return end
 state.on=on
 queue={};sending={};requests={};heartbeat=0;dirty=true;refreshAfter=0
end
local function parse(row)
 local m,k,l,t,e,x,y,a,b=row:match("^(%d+),(%d+),(%d+),(%d+),([PRV]),(%d+),(%d+),(%d+),(%d+)$")
 if not m then return end
 m,k,l,t,x,y,a,b=tonumber(m),tonumber(k),tonumber(l),tonumber(t),tonumber(x),tonumber(y),tonumber(a),tonumber(b)
 if m>0 and m<100000 and N.HerbData.plants[k] and l<=30 and t>0 and t<=GetServerTime()+120 and x<=10000 and y<=10000 and a<=10000 and b<=10000 then
  return m,k,l,t,e,x/100,y/100,a/100,b/100
 end
end
local codes={RECOGIDA="R",VISTA="P",VACIO="V"}
local function coord(x) return math.floor((x or 0)*100+.5) end
function G.record(m,k,l,t,event,x,y,a,b)
 refresh()
 if not active() or guild()~=key or not codes[event] then return end
 local row=table.concat({m,k,l,t,codes[event],coord(x),coord(y),coord(a),coord(b)},",")
 if not parse(row) then return end
 local id=state.id
 local list=state.logs[id] or {};state.logs[id]=list
 list[#list+1]=row
 pcall(G.credit,state,id,#list,UnitName and UnitName("player"))
 -- Prioritize current events even during replay. Gaps are filled by Q/D.
 local packet="L "..id.." "..#list.." "..row
 table.insert(queue,1,packet);sending[packet]=true
end
function G.each(fn)
 if not active() then return end
 local archive=previous and previous[key]
 if archive and archive.on then
  for id,list in pairs(archive.logs) do
   if id~=archive.id then for _,row in ipairs(list) do fn(parse(row)) end end
  end
 end
 for id,list in pairs(state.logs) do
  if id~=state.id then
   for _,row in ipairs(list) do fn(parse(row)) end
  end
 end
end
local function valid(id) return id and #id<=22 and id:match("^%d+%-%d+$") end
local function receive(msg,sender)
 if type(msg)~="string" or #msg>150 or not active() or guild()~=key then return end
 if msg=="?" then advertise();return end
 local op,to,id,num=msg:match("^([HQ]) (%S+) (%S+) (%d+)$")
 if op and valid(to) and valid(id) then
  local list=state.logs[id] or {}
  local n=tonumber(num)
  if op=="H" and to~=state.id and id~=state.id and n>#list then
   if (requests[id] or 0)<=GetServerTime() then
    add("Q "..to.." "..id.." "..(#list+1));requests[id]=GetServerTime()+8
   end
  elseif op=="Q" and to==state.id and n>=1 and n<=#list then
   for i=n,math.min(n+11,#list) do add("D "..id.." "..i.." "..list[i]) end
   if n+11<#list then add("H "..state.id.." "..id.." "..#list) end
  end
  return
 end
 local origin,seq,row=msg:match("^[LD] (%S+) (%d+) (%S+)$")
 if not valid(origin) or origin==state.id then return end
 local list=state.logs[origin] or {}
 local n=tonumber(seq)
 if n<=#list or n>10000000 then return end
 local m,k,l,t,e,x,y=parse(row)
 if not m then return end
 if live and msg:sub(1,1)=="L" and l>0 and t>=GetServerTime()-30 and t<=GetServerTime()+2 and n>(latest[origin] or 0) then
  latest[origin]=n
  pcall(live,m,k,l,t,e,x,y)
 end
 if n~=#list+1 then
  if (requests[origin] or 0)<=GetServerTime() then add("?");requests[origin]=GetServerTime()+8 end
  return
 end
 list[#list+1]=row;state.logs[origin]=list
 if msg:sub(1,1)=="L" then pcall(G.credit,state,origin,n,sender) end
 state.count=state.count+1;dirty=true;requests[origin]=nil
end
local f=CreateFrame("Frame")
f:RegisterEvent("CHAT_MSG_ADDON")
f:SetScript("OnEvent",function(_,_,p,msg,ch,sender)
 if p==prefix and ch=="GUILD" then pcall(receive,msg,sender) end
end)
f:SetScript("OnUpdate",function(_,dt)
 if not root then return end
 timer=timer+dt
 if timer<.45 then return end
 heartbeat=heartbeat-timer;timer=0
 refresh()
 if dirty and GetServerTime()>=refreshAfter then dirty=false;refreshAfter=GetServerTime()+4;changed() end
 if not active() then return end
 if heartbeat<=0 then add("?");advertise();heartbeat=90+math.random(0,20) end
 local msg=table.remove(queue,1)
 if msg then sending[msg]=nil;pcall(api.SendAddonMessage,prefix,msg,"GUILD") end
end)

function G.credit(s,id,n,name)
 if not name or type(name)~="string" or name=="" then return end
 s.byCharacter=s.byCharacter or {}
 local a=s.byCharacter[id] or {};s.byCharacter[id]=a
 a[n]=name
end
function G.currentRecords()
 if root then refresh() end
 return state
end
