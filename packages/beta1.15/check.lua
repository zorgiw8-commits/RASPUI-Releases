local ref
local function test(lang,expected,mail,apply)
unpack=unpack or table.unpack
strlower=string.lower
UISpecialFrames={}
SlashCmdList={}
local nodes,events={},{}
local methods={}
local mt={__index=function(t,k) return methods[k] or function() end end}
local function node(kind,name,parent)
 local o=setmetatable({kind=kind,name=name,parent=parent,children={},shown=true,id=#nodes+1,scripts={},width=0,height=0,text=""},mt)
 nodes[#nodes+1]=o
 if parent then parent.children[#parent.children+1]=o end
 if name then _G[name]=o end
 return o
end
function methods:SetScript(k,v)self.scripts[k]=v end
function methods:GetScript(k)return self.scripts[k] end
function methods:CreateTexture()return node("Texture",nil,self) end
function methods:CreateFontString()return node("FontString",nil,self) end
function methods:SetText(v)self.text=tostring(v or "");if type(self.caption)=="table" then self.caption:SetText(v) end;local f=self.scripts.OnTextChanged;if f then f(self) end end
function methods:GetText()return self.text end
function methods:SetFontString(f) self.caption=f end
function methods:SetFont(f,size,flags)self.font=f;return true end
function methods:GetFont()return self.font end
function methods:SetPoint(...)self.point={...} end
function methods:SetSize(w,h)self.width=w;self.height=h end
function methods:SetWidth(w)self.width=w end
function methods:SetHeight(h)self.height=h end
function methods:GetWidth()return self.width end
function methods:GetHeight()return self.height end
function methods:GetName()return self.name end
function methods:GetFrameLevel()return 1 end
function methods:GetEffectiveScale()return 1 end
function methods:GetCenter()return 500,400 end
function methods:GetLeft()return 400 end
function methods:GetTop()return 400 end
function methods:IsShown()return self.shown end
function methods:IsVisible()return self.shown and (not rawget(self,"parent") or self.parent:IsVisible()) end
function methods:Show()self:SetShown(true)end
function methods:Hide()self:SetShown(false)end
function methods:SetShown(v)
 local old=self.shown self.shown=not not v
 if old~=self.shown then local f=self.scripts[v and "OnShow" or "OnHide"];if f then f(self) end end
end
function methods:GetHighlightTexture()
 if not self.highlight or type(self.highlight)=="function" then self.highlight=node("Texture",nil,self) end
 return self.highlight
end
function methods:RegisterEvent(e)events[e]=self end
function methods:ClearFocus()end
function methods:SetColorTexture(...)self.rgb={...} end
function methods:SetVertexColor(...)self.rgb={...} end
function methods:SetTextColor(...)self.rgb={...} end
function methods:SetTexture(t)self.texture=t end
function methods:SetFontObject()end
function methods:Click()local f=self.scripts.OnClick;assert(f,"no click");f(self)end
CreateFrame=function(kind,name,parent) return node(kind,name,parent) end
UIParent=node("Frame","UIParent") UIParent:SetSize(1920,1080)
Minimap=node("Frame","Minimap")
UnitName=function()return "Test" end
InCombatLockdown=function()return false end
local edited,opened=false,nil
local S={cfg={active={}},enabled=function()return true end,edit=function()edited=true end}
GetLocale=function()return lang end
STANDARD_TEXT_FONT='game-native'
S.font='normal' S.bold='bold'
for path in io.lines("RASPUI/RASPUI.toc") do
 if path=="Locale.lua" or path:match("^Languages/") then assert(loadfile("RASPUI/"..path))("RASPUI",S) end
end
assert(S.locale==expected)
assert(S.L("Correo")==mail and S.L("Aplicar y recargar")==apply)
assert(S.L("unknown")=="unknown")
assert((S.font=='game-native')==(expected=='ruRU' or expected=='koKR' or expected=='zhCN' or expected=='zhTW'))
RASPUIShared=S
assert(loadfile("RASPUI/Hub.lua"))("RASPUI",S)
assert(#S.modules==13)
local options={Pull=true,Trinkets=true,Pockets=true,Repair=true}
for _,row in ipairs(S.modules) do
 local k=row[1]
 S.cfg.active[k]=true
 local fn=function()opened=k end
 if options[k] then S.page(k,fn) else S["open"..k]=fn end
end
local click=RASPUIMap.scripts.OnClick
click(RASPUIMap,"RightButton") assert(edited)
click(RASPUIMap,"LeftButton") assert(RASPUIHome:IsShown())
click(RASPUIMap,"LeftButton") assert(not RASPUIHome:IsShown())
local i=0
for _,o in ipairs(nodes) do
 if o.kind=="Button" and o.width==396 then
  S.home()
  i=i+1 opened=nil o:Click()
  assert(opened==S.modules[i][1] and not RASPUIHome:IsShown())
 end
end
assert(i==13 and not next(SlashCmdList))
assert(S.modules[6][2]==mail)

local slots={[1]={100,4,"Epic helm",123},[11]={101,3,"Blue ring",0},[12]={102,2,"Green ring",0},[13]={103,5,"Legendary trinket",0},[16]={104,4,"Two-handed sword",77},[18]={105,1,"Relic",0}}
local ids={}
for _,v in pairs(slots) do ids[v[1]]=v end
function GetInventoryItemID(unit,slot) return slots[slot] and slots[slot][1] end
function GetInventoryItemLink(unit,slot) local v=slots[slot]; if v then return ("|Hitem:%d:%d:0:0:0:0|h[%s]|h"):format(v[1],v[4],v[3]) end end
function GetItemInfo(input) local id=type(input)=="number" and input or tonumber(input:match("item:(%d+)")); local v=ids[id]; if v then return v[3],"item:"..id,v[2],75 end end
function GetItemInfoInstant(id) return id,nil,nil,id==104 and "INVTYPE_2HWEAPON" or id==105 and "INVTYPE_RELIC" or "INVTYPE_FINGER" end
ITEM_QUALITY_COLORS={[4]={r=.64,g=.21,b=.93},[3]={r=0,g=.44,b=.87},[2]={r=.12,g=1,b=0},[5]={r=1,g=.5,b=0},[1]={r=1,g=1,b=1}}
RASPUIShared={enabled=function() return true end,tools={call=function(f,...) if f then return f(...) end end},widgets={},bisIDs={}}
RASPUIShared.L=S.L
function UnitClass()return 'Rogue','ROGUE' end
dofile("RASPUI_BiS/BiS/Enchants.lua")
dofile("RASPUI_BiS/BiS/Planner.lua")
dofile("RASPUI_BiS/BiS/Export.lua")
local S=RASPUIShared
local spec={slug="test",items={{18,"Relic","","","","",105}}}
local plan=S.bisEquippedPlan(spec)
assert(plan[1].id==100 and plan[1].link:find("100:123",1,true))
assert(plan[11].id==101 and plan[12].id==102 and plan[13].id==103)
assert(plan[15].two and not plan[16] and plan[18].id==105 and not plan[17])
local r,g,b=S.bisQuality(100)
assert(r==.64 and g==.21 and b==.93)
r,g,b=S.bisQuality(101)
assert(r==0 and g==.44 and b==.87)
r,g,b=S.bisQuality(103)
assert(r==1 and g==.5 and b==0)
local worn=S.bisExportItems({plans={test=plan}},spec,false)
assert(worn[1].id==100 and worn[16].id==104 and worn[18].id==105 and not worn[17])
local json=S.bisGearJSON(worn)
assert(json:find('"id":100',1,true) and json:find('"id":105',1,true))
if ref then assert(json==ref) else ref=json end
print("PASS",lang,i)

end
test("esES","esES","Correo","Aplicar y recargar")
test("enUS","enUS","Mail","Apply and reload")
test("frFR","frFR","Courrier","Appliquer et recharger")
test("deDE","deDE","Post","Übernehmen & neu laden")
test("itIT","itIT","Posta","Applica e ricarica")
test("ptBR","ptBR","Correio","Aplicar e recarregar")
test("ruRU","ruRU","Почта","Применить и обновить")
test("koKR","koKR","우편","적용 및 새로고침")
test("zhCN","zhCN","邮件","应用并重载")
test("zhTW","zhTW","郵件","套用並重載")
test("enGB","enUS","Mail","Apply and reload")
test("esMX","esES","Correo","Aplicar y recargar")
test("ptPT","ptBR","Correio","Aplicar e recarregar")
test("xxXX","enUS","Mail","Apply and reload")
