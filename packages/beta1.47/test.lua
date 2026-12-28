local db,frames,list,combat,calls={},{},{},false,0
local function noop()end
local proto={SetScript=function(self,k,v)self[k]=v end,Show=function(self)self.shown=true end,Hide=function(self)self.shown=false end}
local function obj()return setmetatable({},{__index=function(_,k)return proto[k] or noop end})end
proto.CreateTexture=obj
function CreateFrame()local f=obj();frames[#frames+1]=f;return f end
UIParent={GetHeight=function()return 1080 end}
function InCombatLockdown()return combat end
C_Minimap={GetNumTrackingTypes=function()return #list end,GetTrackingInfo=function(i)return list[i] end,
SetTracking=function(i,on)assert(on);calls=calls+1;for j,v in ipairs(list)do v.active=j==i end end}
local n={Core={DB=function()return db end,Print=error}}
assert(loadfile("RASPUI_Rutas/Utilities.lua"))("RASPUI_Rutas",n)
local a,b=frames[1],frames[2]
local function check(x,y)
 n.Utilities.Refresh()
 assert(a.shown==x and b.shown==y)
end
check(false,false)
local m,h={spellID=2580},{spellID=2383}
list={m};check(true,false);assert(a.rx==0 and a.ry==270)
a:OnClick();check(false,false)
list={h};check(false,true);b:OnClick();check(false,false)
list={h,m};h.active=false;m.active=false;check(true,true);assert(a.rx==-21 and b.rx==21)
b:OnClick();check(true,false);assert(a.rx==0)
a:OnClick();check(false,true);assert(calls==4)
combat=true;check(false,false);b:OnClick();assert(calls==4)
combat=false;check(false,true)
db.findMineralsReminder=false;check(false,false)
db.findMineralsReminder=true
C_Minimap.GetTrackingInfo=function(i)return i==1 and "Find Herbs" or "Find Minerals",123,i==1 end
check(true,false)
print("PASS professions")
