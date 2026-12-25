for f in io.popen("find . -name '*.lua'"):lines() do assert(loadfile(f)) end
local function noop()end
local keys,buttons,fields,grid={}, {}, {}, nil
local m={}
function CreateFrame(kind,name)
 local f=setmetatable({z=1,w=200,h=32,cx=960,cy=540,visible=true},{__index=function(_,k)return m[k] or noop end})
 if name then _G[name]=f end
 return f
end
m.CreateTexture=CreateFrame;m.CreateFontString=CreateFrame
function m:GetWidth()return self.w end
function m:GetHeight()return self.h end
function m:GetScale()return self.z end
function m:GetEffectiveScale()return self.z end
function m:SetScale(z)self.z=z end
function m:SetSize(w,h)self.w=w self.h=h end
function m:SetPoint(a,p,b,x,y)if p==UIParent then self.cx=960/self.z+x;self.cy=540/self.z+y end end
function m:GetCenter()return self.cx,self.cy end
function m:GetRight()return 100 end
function m:Hide()self.visible=false end
function m:Show()self.visible=true end
function m:IsShown()return self.visible end
function m:SetText(t)self.txt=t end
function m:GetText()return self.txt end
function m:SetFrameStrata(s)if s=="DIALOG" then grid=self end end
function m:SetScript(k,v)self[k]=v;if k=="OnKeyDown" then keys=self end end
UIParent=CreateFrame();UIParent:SetSize(1920,1080)
InCombatLockdown=noop; IsShiftKeyDown=noop
local R={db={markers={}},personalCfg={},locked=noop,position=noop,apply=noop,layoutMarkers=noop}
local S={enabled=function()return true end,legacy={},Debuffs=R,windows={},widgets={rect=noop,text=CreateFrame},cfg={layout={},snap=true}}
RASPUIShared=S
function S.widgets.button(_,x,y,w,t,cb)local f=CreateFrame();f.caption=CreateFrame();buttons[t]=cb;return f end
function S.field()local f=CreateFrame();fields[#fields+1]=f;return f end
assert(loadfile("RASPUI/Edit.lua"))("RASPUI",S)
dofile("RASPUI_Debuffs/Debuffs/Options.lua")
local panel=CreateFrame()
for i=1,20 do if debug.getupvalue(R.moveWithGrid,i)=="panel" then debug.setupvalue(R.moveWithGrid,i,panel) end end
local opened
R.openOptions=function(page)opened=page;panel:Show() end
for i,k in ipairs({"RUITarget","RUIPersonal","RaspuRaidDebuffsMarkers"}) do
 local f=CreateFrame("Frame",k)
 R.moveWithGrid(k,i)
 assert(grid:IsShown() and not panel:IsShown())
 keys:OnKeyDown("RIGHT");keys:OnKeyDown("DOWN")
 assert(fields[1].txt=="1" and fields[2].txt=="-1")
 fields[1].txt="137";fields[2].txt="-213";fields[2]:OnEnterPressed()
 buttons["+ 5%"]()
 buttons["|cff57dbcbGuardar|r"]()
 local v=S.cfg.layout[k]
 assert(opened==i and panel:IsShown() and not grid:IsShown())
 assert(v.x==137 and v.y==-213 and v.z==1.05)
 R.moveWithGrid(k,i);keys:OnKeyDown("LEFT");buttons.Cancelar()
 assert(S.cfg.layout[k]==v and opened==i)
 print(k,"OK")
end
