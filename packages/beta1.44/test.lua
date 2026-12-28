local guild=nil
function GetGuildInfo() return guild,nil,nil,"Realm" end
function GetServerTime() return 1000 end
local f={RegisterEvent=function()end,SetScript=function(self,k,v) self[k]=v end}
function CreateFrame() return f end
local sent=0
C_ChatInfo={RegisterAddonMessagePrefix=function()return true end,SendAddonMessage=function(p,m,c) assert(c=="GUILD");sent=sent+1 end}
local db={}
local function boot()
 local n={HerbData={maps={{id=1,plants={true}}}}}
 assert(loadfile("RASPUI_Gather/GuildHerbs.lua"))("RASPUI_Gather",n)
 n.GuildHerbs.init(db,function()end)
 return n.GuildHerbs
end
local g=boot()
f:OnUpdate(1);assert(sent==0)
guild="A";f:OnUpdate(1);assert(sent==1 and db.network["Realm/A"].on)
g.record(1,1,1,999,"VISTA",12,34,12,34);f:OnUpdate(1);assert(sent==2)
g.toggle();g=boot();f:OnUpdate(2);assert(sent==2 and not db.network["Realm/A"].on)
guild="B";f:OnUpdate(1);assert(sent==3)
guild="A";f:OnUpdate(1);assert(sent==3)
g.toggle();f:OnUpdate(1);assert(sent==4)
print("PASS")
