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
print("PASS",i)
