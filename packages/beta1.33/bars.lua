local N,rows,now={},{},1000
function GetServerTime()return now end
local m={}
local function nothing()end
function CreateFrame(kind)
 local f=setmetatable({},{__index=function(_,k)return m[k] or nothing end})
 if kind=="StatusBar" then rows[#rows+1]=f end
 return f
end
m.CreateTexture=CreateFrame;m.CreateFontString=CreateFrame
function m:SetScript(k,v)self[k]=v end
function m:SetText(s)self.text=s end
function m:IsMouseOver()return true end
function m:GetCenter()return 1,2 end
UIParent=CreateFrame()
for _,file in ipairs({'RouteData','Core','Bars'}) do assert(loadfile('RASPUI_Mining/'..file..'.lua'))('RASPUI_Mining',N) end
N.Core.Initialize()
local p=N.RouteData.routes.burning
N.showBars(p)
for i,n in ipairs({'Oeste','Sur','Norte'}) do assert(rows[i].name.text==n) end
local r=rows[2]
r:OnMouseDown('LeftButton');r:OnDragStart();r:OnDragStop();r:OnMouseUp('LeftButton')
assert(not N.Core.Remaining('bs2'))
r:OnMouseDown('RightButton');r:OnMouseUp('RightButton')
local t=N.Core.Cooldown('bs2')
assert(N.Core.Remaining('bs2')==t and RaspuPersonalDB.pools.bs2.emptiedBy=='other')
assert(not N.Core.Remaining('bs1') and not N.Core.Remaining('bs3'))
print(t,r.value.text)
now=now+t-1;N.showBars(p);assert(r.value.text=='0:01')
now=now+1;N.showBars(p);assert(r.value.text=='READY')
r:OnMouseDown('RightButton');N.showBars(N.RouteData.gorge);r:OnMouseUp('RightButton');assert(not N.Core.Remaining('mid'))
print('PASS')
