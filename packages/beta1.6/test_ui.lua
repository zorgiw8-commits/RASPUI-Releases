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
GameFontHighlight={}
STANDARD_TEXT_FONT="default"
C_Spell={GetSpellInfo=function(id)return {name="Spell "..id,iconID=id} end}
UnitClass=function()return "Rogue","ROGUE" end
InCombatLockdown=function()return false end
SetRaidTargetIconTexture=function() end
GetRaidTargetIndex=function()return nil end
IsInRaid=function()return false end
IsRaidMarkerActive=function()return false end
UnitExists=function()return false end
local changes,orders=0,0
local R={db={size=30,shape=1,border=true,wrap=7,vertical=false,gx=3,gy=3,x=-114,y=-225,dim=28,timer=true,stacks=true,missing=true,gray=false,all=false,uiFace="Oswald",timeFace="Oswald",stackFace="Oswald Bold",timePos=1,stackPos=2,timeEdge=2,stackEdge=2,timeColor=1,stackColor=2,timeShadow=false,stackShadow=false,stackSize=11,warn=5,font=13,extra={},selected={}},bar=node("Frame")}
R.locked=function()return false end
R.change=function() changes=changes+1 end
R.apply=function() changes=changes+1 end
R.position=function()end
R.discover=function() R.add(999,"Detectado") end
RASPUIShared={Debuffs=R,legacy={},enabled=function()return true end,order=function()orders=orders+1 end,home=function()end}
local function load(n)dofile("RASPUI_Debuffs/Debuffs/"..n..".lua")end
load("Catalog") load("PersonalCatalog") load("Typography") load("Personal") load("Markers") load("Options")
R.fontList() R.load() R.initPersonal() R.initMarkers()
for _,id in ipairs(R.defaults) do R.db.selected[id]=true end
RASPUIShared.cfg={}
RASPUIShared.tools={on=function()end}
dofile("RASPUI_Debuffs/Order.lua")
RASPUIShared.openDebuffs()
for i=1,4 do R.openOptions(i) end
RASPUIShared.openDebuffs()
RASPUIShared.order()
assert(not next(SlashCmdList))
