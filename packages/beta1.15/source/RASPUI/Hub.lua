local addon,S=...
local L=S.L
local white="Interface/Buttons/WHITE8X8"
local function rect(p,x,y,w,h,r,g,b)
 local t=p:CreateTexture(nil,"BACKGROUND")
 t:SetPoint("TOPLEFT",x,-y) t:SetSize(w,h) t:SetColorTexture(r,g,b,1)
 return t
end
local function font(t,n,b)
 t:SetFont(b and S.bold or S.font,n,"")
end
local function text(p,x,y,w,s,n,b)
 local t=p:CreateFontString(nil,"OVERLAY","GameFontHighlight")
 font(t,n or 13,b) t:SetPoint("TOPLEFT",x,-y) t:SetWidth(w) t:SetJustifyH("LEFT") t:SetWordWrap(false) t:SetText(s)
 return t
end
local function button(p,x,y,w,s,fn)
 local b=CreateFrame("Button",nil,p)
 b:SetPoint("TOPLEFT",x,-y) b:SetSize(w,25)
 rect(b,0,0,w,25,.25,.23,.21)
 b.fill=rect(b,1,1,w-2,23,.135,.142,.159)
 b:SetHighlightTexture(white) b:GetHighlightTexture():SetVertexColor(.93,.67,.39,.2)
 b.caption=text(b,2,4,w-4,s,13) b.caption:SetJustifyH("CENTER")
 b:SetScript("OnClick",fn)
 return b
end
S.widgets={rect=rect,font=font,text=text,button=button}
local entries={
 {"BiS","BiS","Equipo, alternativas y estadísticas." ,"",nil,"RASPUIBiS","INV_Chest_Chain_03"},
 {"Roster","Raid Roster","Banda de 20 o 40, hermandad y reservas." ,"",nil,"RaspuRosterFrame","INV_BannerPVP_02"},
 {"Debuffs","Debuffs y marcas","Objetivo, personales y marcas de banda." ,"",nil,"RaspuRaidDebuffsOptions","Spell_Shadow_CurseOfSargeras"},
 {"Logs","Registro de combate","Grabación, avisos e indicador." ,"",nil,"RaspuRaidLogPanel","INV_Misc_Book_09"},
 {"Farm","Farmeo","Sesiones, botín y precios de subasta." ,"",nil,"RaspuFarmLedger","INV_Misc_Bag_10"},
 {"Mail","Correo","Bandeja, envíos, contactos y subastas." ,"",nil,"RaspuMailPanel","INV_Letter_15"},
 {"Stats","Estadísticas","Búsqueda, categorías y filtros." ,"",nil,"RaspuStatsWindow","INV_Misc_Spyglass_03"}
}
-- One ordered catalog for both the overview and section navigation.
local more={
 {"Pull","Cuenta atrás","Sonido, duración y progreso","","Ability_Warrior_RallyingCry"},
 {"Trinkets","Abalorios","Trinkets, teclas y avisos","","INV_Jewelry_TrinketPVP_01"},
 {"Repair","Reparación","Durabilidad, banco y gastos","","Trade_BlackSmithing"},
 {"Pockets","Robar","Marcas de pícaro en las placas","","INV_Misc_Key_03"},
 {"Journal","Diario de aventuras","Acceso al diario oficial de mazmorras y bandas","","INV_Misc_Book_11"},
 {"Wintersaber","Winterspring TIGER GANG","Aceptar y entregar misiones repetibles","","Ability_Mount_WhiteTiger"}}
for _,v in ipairs(more) do entries[#entries+1]={v[1],v[2],v[3],"",nil,nil,v[5]} end
for _,v in ipairs(entries) do v[2]=L(v[2]) v[3]=L(v[3]) end
S.modules=entries
S.windows={}
function S.window(id,title,w,h)
 local f=CreateFrame("Frame",id,UIParent,"BackdropTemplate")
 f:SetSize(w,h) f:SetFrameStrata("DIALOG") f:SetPoint("CENTER") f:SetClampedToScreen(true)
 f:SetBackdrop({bgFile=S.white,edgeFile=S.white,edgeSize=1})
 f:SetBackdropColor(.056,.061,.071,.99) f:SetBackdropBorderColor(.49,.37,.24,1)
 f:EnableMouse(true) f:SetMovable(true) f:RegisterForDrag("LeftButton")
 f:SetScript("OnDragStart",function() if not InCombatLockdown() then f:StartMoving() end end)
 f:SetScript("OnDragStop",function() f:StopMovingOrSizing() if S.capture then S.capture(id) end end)
 rect(f,1,1,w-2,49,.095,.102,.113)
 rect(f,1,49,w-2,1,.31,.26,.21)
 text(f,16,10,w-155,title,19,true)
 if id~="RASPUIHome" then button(f,w-125,12,76,L("Inicio"),function() f:Hide() S.home() end) end
 button(f,w-43,12,29,"×",function() f:Hide() end)
 f:SetScale(math.min(1,UIParent:GetWidth()/(w+20),UIParent:GetHeight()/(h+60)))
 f:Hide() S.windows[id]=title table.insert(UISpecialFrames,id)
 return f
end
function S.field(p,x,y,w,value,cb)
 local e=CreateFrame("EditBox",nil,p,"BackdropTemplate")
 e:SetPoint("TOPLEFT",x,-y) e:SetSize(w,25) e:SetAutoFocus(false) e:SetFont(S.font,14,"")
 e:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=1}) e:SetBackdropColor(.04,.045,.055,1) e:SetBackdropBorderColor(.28,.29,.31,1)
 e:SetTextInsets(7,6,0,0) e:SetText(value or "")
 e:SetScript("OnEscapePressed",function() e:ClearFocus() end)
 e:SetScript("OnEnterPressed",function() e:ClearFocus() end)
 e:SetScript("OnTextChanged",function() cb(e:GetText()) end) return e
end
local pages={}
function S.page(key,fn)
 pages[key]=fn
end
local home,draw
local function available(key)
 local get=C_AddOns and C_AddOns.GetAddOnInfo or GetAddOnInfo
 if not get then return true end
 local name=get("RASPUI_"..key) return name~=nil
end
local function build()
 local d=S.cfg
 home=S.window("RASPUIHome","",830,624)
 local logo=home:CreateTexture(nil,"ARTWORK") logo:SetTexture("Interface\\AddOns\\RASPUI\\Logo")
 logo:SetPoint("TOPLEFT",12,-4) logo:SetSize(102,42)
 text(home,132,14,100,L("MÓDULOS"),14,true)
 local search=S.field(home,269,12,328,"",function() draw() end)
 local hint=text(search,8,4,300,"|cff979ca5"..L("Buscar módulo o función…").."|r")
 local status=text(home,16,581,454,"")
 local rows={}
 local function open(v)
  if not S.enabled(v[1]) or not d.active[v[1]] then status:SetText(L("Activa el módulo y pulsa Aplicar y recargar.")) return end
  local fn=S["open"..v[1]] or pages[v[1]]
  if not fn then status:SetText(L("Comprueba que %s está cargado en Accesorios."):format("RASPUI_"..v[1])) return end
  home:Hide() fn("")
 end
 for i,v in ipairs(entries) do
  local r=CreateFrame("Button",nil,home) r:SetSize(396,59) rows[i]=r
  rect(r,0,0,396,59,.126,.133,.148)
  r:SetHighlightTexture(white) r:GetHighlightTexture():SetVertexColor(.32,.85,.79,.07)
  local pic=r:CreateTexture(nil,"ARTWORK") pic:SetSize(37,37) pic:SetPoint("LEFT",11,0) pic:SetTexCoord(.07,.93,.07,.93) pic:SetTexture("Interface\\Icons\\"..v[7])
  text(r,60,6,270,v[2],16,true) text(r,60,31,266,"|cffb4bac2"..v[3].."|r",12)
  r:SetScript("OnClick",function() open(v) end)
  local sw=CreateFrame("Button",nil,r) sw:SetPoint("RIGHT",-11,0) sw:SetSize(44,23)
  local function dot(x,size,layer)
   local t=sw:CreateTexture(nil,layer) t:SetSize(size,size) t:SetTexture("Interface\\AddOns\\RASPUI\\Circle")
   t:SetPoint("LEFT",x,0) return t
  end
  r.track={dot(0,22,"BACKGROUND"),rect(sw,11,.5,22,22,1,1,1),dot(22,22,"BACKGROUND")}
  r.knob=dot(3,16,"ARTWORK")
  sw:SetScript("OnClick",function() if not d.active[v[1]] and not available(v[1]) then status:SetText(L("Instala %s con el Updater."):format("RASPUI_"..v[1])) return end d.active[v[1]]=not d.active[v[1]] draw() end)
 end
 draw=function()
  local n,dirty=0,false local q=strlower(search:GetText()) hint:SetShown(q=="")
  for i,v in ipairs(entries) do
   local r=rows[i] local on=d.active[v[1]]==true
   if on~=S.enabled(v[1]) then dirty=true end
   local match=strlower(v[1].." "..v[2].." "..v[3]):find(q,1,true)
   r:SetShown(not not match)
   if match then
    r:ClearAllPoints() r:SetPoint("TOPLEFT",15+404*(n%2),-62-math.floor(n/2)*63) n=n+1
    for _,t in ipairs(r.track) do if on then t:SetVertexColor(.19,.76,.69) else t:SetVertexColor(.32,.34,.37) end end
    r.knob:ClearAllPoints() r.knob:SetPoint("LEFT",on and 25 or 3,0)
   end
  end
  status:SetText(dirty and "|cffe9bb8a"..L("Cambios pendientes de recarga").."|r" or L("Módulos").." ("..n..")   ·   "..UnitName("player").."   ·   2.0.0 Beta 1.15")
 end
 button(home,607,12,145,L("Orden auras"),function() if S.order then S.order() else status:SetText(L("Activa Debuffs y marcas y recarga.")) end end)
 button(home,641,578,173,"|cff57dbcb"..L("Aplicar y recargar").."|r",function() if not InCombatLockdown() then (C_UI and C_UI.Reload or ReloadUI)() end end)
 button(home,493,578,138,L("Perfiles"),function() S.profiles() end)
 home:SetScript("OnShow",draw)
end
function S.home()
 if not home then build() end
 for id in pairs(S.windows) do if id~="RASPUIHome" then _G[id]:Hide() end end
 for _,v in ipairs(entries) do if v[6] and _G[v[6]] then _G[v[6]]:Hide() end end
 home:Show()
end
local function toggleHome() if home and home:IsShown() then home:Hide() else S.home() end end
local m=CreateFrame("Button","RASPUIMap",Minimap)
m:SetSize(34,34) m:SetFrameStrata("HIGH") m:SetNormalTexture("Interface\\AddOns\\RASPUI\\Icon")
m:SetHighlightTexture("Interface/Buttons/ButtonHilight-Square")
m:SetScript("OnEnter",function() GameTooltip:SetOwner(m,"ANCHOR_LEFT") GameTooltip:SetText("RASPUI") GameTooltip:AddLine(L("Clic para abrir   ·   Derecho para mover"),.34,.86,.8) GameTooltip:Show() end)
m:SetScript("OnLeave",function() GameTooltip:Hide() end)
m:RegisterForClicks("LeftButtonUp","RightButtonUp")
m:SetScript("OnClick",function(_,b) if b=="RightButton" then S.edit() else toggleHome() end end)
local function place()
 local a=S.cfg.angle or 3.8 local r=Minimap:GetWidth()/2+4
 m:ClearAllPoints() m:SetPoint("CENTER",Minimap,"CENTER",r*math.cos(a),r*math.sin(a))
end
m:RegisterForDrag("LeftButton")
m:SetScript("OnDragStart",function() m:SetScript("OnUpdate",function()
 local x,y=GetCursorPosition() local a,b=Minimap:GetCenter() local z=Minimap:GetEffectiveScale()
 S.cfg.angle=math.atan2(y/z-b,x/z-a) place()
end) end)
m:SetScript("OnDragStop",function() m:SetScript("OnUpdate",nil) end)
m:RegisterEvent("PLAYER_LOGIN") m:SetScript("OnEvent",place)

pages.Journal=function()
 S.home()
 print("|cff57dbcbRASPUI|r  "..L("Comprueba que %s está cargado en Accesorios."):format("RASPUI_Journal"))
end
