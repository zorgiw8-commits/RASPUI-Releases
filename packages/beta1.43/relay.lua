local peers,now,current={},1800000000,nil
function GetServerTime()return now end
function GetGuildInfo() return current.guild end
function GetRealmName()return "Realm" end
function CreateFrame()
 current.f={RegisterEvent=function()end,SetScript=function(self,k,v)self[k]=v end}
 return current.f
end
local bus={}
C_ChatInfo={RegisterAddonMessagePrefix=function()return true end,SendAddonMessage=function(p,s,c)
 assert(#s<255 and c=="GUILD")
 table.insert(bus,{p,s,c,current.guild})
end}
local function make(db)
 local p={db=db or {},guild="guild",on=true}
 peers[#peers+1]=p;current=p
 assert(loadfile("HerbData.lua"))("R",p)
 assert(loadfile("GuildHerbs.lua"))("R",p)
 p.g=p.GuildHerbs;p.g.init(p.db,function()end)
 if not db then assert(p.g.label()=="Compartir con hermandad");p.g.toggle() end
 return p
end
local function run(n)
 for i=1,n do
  now=now+1
  for _,p in ipairs(peers)do if p.on then current=p;p.f:OnUpdate(1) end end
  for _,m in ipairs(bus)do for _,p in ipairs(peers)do if p.on and p.guild==m[4] then
   current=p
   for j=1,2 do p.f:OnEvent("CHAT_MSG_ADDON",m[1],m[2],m[3]) end
  end end end
  bus={}
 end
end
local function total(p)
 local n=0;p.g.each(function(m,k,l,t,e,x,y,a,b) assert(m==1428 and k==1 and l==3 and x==16.7 and y==56.5);n=n+1 end);return n
end
local mew=make()
for i=1,32 do mew.g.record(1428,1,3,now,i%2==0 and "VACIO" or "RECOGIDA",16.7,56.5) end
run(45)
local diego=make();local other=make();run(9);assert(total(diego)>0 and total(diego)<32)
diego.on=false;run(65);assert(total(other)==32)
mew.on=false
local relay=make(diego.db);run(70);assert(total(relay)==32)
other.on=false
local javi=make();run(65);assert(total(javi)==32)
other.on=true;mew.on=true;run(120);assert(total(javi)==32 and total(mew)==0)
current=javi;javi.g.toggle();run(5);assert(total(javi)==0)
current=javi;javi.g.toggle();assert(total(javi)==32)
javi.guild="other";run(2);assert(total(javi)==0)
print("PASS relay, interrupted sync, saved data, duplicate paths, opt-out, guild isolation")
