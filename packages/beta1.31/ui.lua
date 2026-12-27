local function noop() end
local objects,methods={},{}
local function obj(kind,name,parent)
 local o=setmetatable({scripts={},shown=true,kind=kind,id=name,owner=parent,events={}},{__index=function(_,k) return methods[k] or (k:match("^[A-Z]") and noop) end})
 if name then _G[name]=o end
 objects[#objects+1]=o
 return o
end
CreateFrame=obj
CreateFont=function(n)return obj("Font",n)end
function methods:CreateTexture()return obj("Texture",nil,self) end
methods.CreateFontString=methods.CreateTexture
methods.GetNormalTexture=methods.CreateTexture
methods.GetHighlightTexture=methods.CreateTexture
methods.GetCheckedTexture=methods.CreateTexture
function methods:SetScript(k,v)self.scripts[k]=v end
function methods:HookScript(k,v)local old=self.scripts[k];self.scripts[k]=function(...) if old then old(...) end;v(...) end end
function methods:RegisterEvent(k)self.events[k]=true end
function methods:GetFont()return "Oswald",13,"" end
function methods:GetName()return self.id end
function methods:GetWidth()return self.width or 1920 end
function methods:GetHeight()return self.height or 1080 end
function methods:SetSize(w,h)self.width=w;self.height=h end
function methods:GetScale()return 1 end
methods.GetEffectiveScale=methods.GetScale;methods.GetFrameLevel=methods.GetScale
function methods:GetStringWidth()return 120 end
function methods:GetStringHeight()return 15 end
function methods:GetLeft()return 400 end
function methods:GetRight()return 1020 end
function methods:GetBottom()return 200 end
function methods:GetTop()return 738 end
function methods:GetCenter()return 700,430 end
function methods:SetFontString(f)self.label=f end
function methods:GetFontString()return self.label end
function methods:SetText(t)self.text=t end
function methods:Show()if not self.shown then self.shown=true;if self.scripts.OnShow then self.scripts.OnShow(self) end end end
function methods:Hide()if self.shown then self.shown=false;if self.scripts.OnHide then self.scripts.OnHide(self) end end end
function methods:SetShown(v)if v then self:Show() else self:Hide() end end
function methods:IsShown()return self.shown end
methods.IsVisible=methods.IsShown
UIParent=obj("Frame");Minimap=obj("Frame");UISpecialFrames={};DEFAULT_CHAT_FRAME=obj("Frame")
GameTooltip=obj("Frame");GameTooltip_Hide=noop
GetServerTime=function()return 1000 end;GetTime=GetServerTime
GetInventoryItemLink=noop;GetItemCount=function()return 0 end;UnitAura=noop
C_Map={GetBestMapForUnit=function()return 1452 end,GetMapInfo=noop,GetPlayerMapPosition=noop}
C_Timer={After=noop};GetCVar=noop;InCombatLockdown=function()return false end
RASPUIShared={white="white",font="Oswald",bold="Oswald Bold",L=function(k)return k end}
assert(loadfile("RASPUI/Hub.lua"))("RASPUI",RASPUIShared)
local N={Minimap={UpdateRange=noop,UpdatePins=noop,SetEnabled=noop}}
for _,file in ipairs({"Bridge","RouteData","Core","Gathering","GoldTracker","Bars","Interface"}) do
 assert(loadfile("RASPUI_Mining/"..file..".lua"))("RASPUI_Mining",N)
end
for _,o in ipairs(objects) do if o.events.ADDON_LOADED then o.scripts.OnEvent(o,"ADDON_LOADED","RASPUI_Mining") end end
local function click(name)
 for _,o in ipairs(objects) do
 if o.scripts.OnClick and (o.text==name or o.caption and o.caption.text==name) then o.scripts.OnClick(o,"LeftButton");return end end
 error(name)
end
RASPUIShared.openMining()
assert(RUIMining.shown and RASPUIShared.windows.RUIMining)
click("Ajustes");assert(TMBMinerOptions.shown);click("Ajustes");assert(not TMBMinerOptions.shown)
click("Montura");click("Rutas")
click("Winterspring – Darkwhisper Gorge");click("Iniciar ruta")
assert(not RUIMining.shown and N.Core.SelectedFarm()=="gorge" and RUIMiningRespawns.shown)
RASPUIShared.openMining();click("Sesión");assert(TMBMinerFrame.shown)
click("Rutas");assert(not TMBMinerFrame.shown)
click("Ayuda");assert(TMBMinerHelp.shown);click("Ayuda")
click("Registro de oro");assert(TMBStandaloneGold.shown)
print("RASPUI Hub + Mining UI OK")
RASPUIShared.openMining()
local count=#objects
for i=1,3 do click("Montura");click("Rutas");click("Ajustes");click("Ajustes") end
assert(#objects==count,"widgets leaked on tab change")
local routes=0
for _,o in ipairs(objects) do if o.kind=="Button" and o.width==588 then routes=routes+1 end end
assert(routes==10, routes)
click("Azshara – Agua y tierra");click("Iniciar ruta")
assert(N.Core.SelectedFarm()=="azshara")
print("Ten routes and repeat opens OK")
