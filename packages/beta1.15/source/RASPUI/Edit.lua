local _,S=...
local L=S.L
local W=S.widgets
local R=S.Debuffs
local handles,lines,seen={}, {},{}
local active,focus,pad,grid,bar,snap,step,coord,hold,drag,editX,editY
local names={RaspuiGuideSettings=L("Ajustes del diario"),RaspuiGuideRunLog=L("Partidas"),RaspuiGuideRunTracker=L("Seguimiento"),RaspuiGuideFavourites=L("Favoritos"),RaspuiGuideModeChooser=L("Aventura"),RaspuiGuideExportFrame=L("Personaje"),RaspuiGuideProgressExportFrame=L("Exportar"),RaspuiGuideProgressImportFrame=L("Importar"),RaspuRaidDebuffsOptions=L("Debuffs"),RaspuFarmLedger=L("Registro"),RaspuStatsWindow=L("Estadísticas"),RaspuRosterFrame=L("Raid Roster"),RaspuRaidLogPanel=L("Registro de combate"),RaspuMailPanel=L("Correo"),RASPUICompactMail=L("Buzón"),RASPUIBiS=L("Equipo"),RASPUIFarmResetPrompt=L("Sesión")}
local hud={RaspuFarmFrame=L("Farmeo"),RASPUIRepair=L("Reparación"),RASPUIPull=L("Cuenta atrás"),RASPUITrinkets=L("Abalorios"),RASPUIFlash=L("Aviso"),RaspuRaidDebuffsMarkers=L("Marcas"),RUITarget=L("Objetivo"),RUIPersonal=L("Personales"),RUILogBadge=L("Registro"),RUILogNotice=L("Mensaje"),RUIClock=L("Profesiones")}
local function scale() return UIParent:GetEffectiveScale() end
local function round(x) return math.floor(x+.5) end
local function pos(f)
 local x,y=f:GetCenter()
 if x then return round(x*f:GetEffectiveScale()-UIParent:GetWidth()*scale()/2),round(y*f:GetEffectiveScale()-UIParent:GetHeight()*scale()/2) end
end
local function set(f,x,y)
 local z=f:GetEffectiveScale()
 f:ClearAllPoints() f:SetPoint("CENTER",UIParent,"CENTER",x/z,y/z)
end
local function apply(k)
 local f=_G[k] local v=S.cfg.layout[k]
 if not f or not v or InCombatLockdown() then return end
 if (k=="RUITarget" or k=="RUIPersonal") and R.locked() then return end
 if v.z then f:SetScale(v.z) end
 local x,y=v.x/scale(),v.y/scale()
 if k=="RUITarget" or k=="RUIPersonal" then
  local d=k=="RUITarget" and R.db or R.personalCfg
  d.x=x-f:GetWidth()*f:GetScale()/2 d.y=y+f:GetHeight()*f:GetScale()/2
  R.position() R.apply()
 elseif k=="RaspuRaidDebuffsMarkers" then R.db.markers.x=x/f:GetScale() R.db.markers.y=y/f:GetScale() set(f,v.x,v.y)
 else
  if k=="RASPUITrinkets" and S.tools.me then S.tools.me.tx=x/f:GetScale() S.tools.me.ty=y/f:GetScale() end
  set(f,v.x,v.y)
 end
end
function S.capture(k)
 local f=_G[k] local x,y=pos(f)
 if x then S.cfg.layout[k]={x=x,y=y,z=f:GetScale()} end
end
local function attach(k)
 local f=_G[k]
 if not f or seen[f] or InCombatLockdown() then return end
 seen[f]=true
 if not hud[k] then
  f:HookScript("OnShow",function() apply(k) end)
 end
 if f:IsMovable() then f:HookScript("OnDragStop",function() S.capture(k) end) end
 apply(k)
end
local function scan()
 for _,t in ipairs({names,S.windows,hud}) do for k in pairs(t) do attach(k) end end
end
local function draw()
 local n=0 local w,h=UIParent:GetWidth(),UIParent:GetHeight() local z=scale()
 for j=1,2 do
  local max=math.floor((j==1 and w or h)*z/(2*step))
  for i=-max,max do
   n=n+1 local t=lines[n] or grid:CreateTexture(nil,"ARTWORK") lines[n]=t
   t:ClearAllPoints() t:SetColorTexture(.26,.9,.85,i==0 and .85 or .16)
   t:SetSize(j==1 and 1/z or w,j==2 and 1/z or h)
   t:SetPoint("CENTER",j==1 and i*step/z or 0,j==2 and i*step/z or 0) t:Show()
  end
 end
 for i=n+1,#lines do lines[i]:Hide() end
 bar.spacing.caption:SetText(step.." px") bar.snap.caption:SetText(snap and L("Ajustar  ·  Sí") or L("Ajustar  ·  No"))
end
local function selectHandle(h)
 focus=h
 pad:ClearAllPoints()
 local right=h:GetRight() or 0
 if right+78<UIParent:GetWidth() then pad:SetPoint("LEFT",h,"RIGHT",0,0) else pad:SetPoint("RIGHT",h,"LEFT",0,0) end
 pad:Show()
 coord:SetText(h.label.."   "..round(h.z*100).."%")
 if not editX:HasFocus() then editX:SetText(tostring(h.x)) end
 if not editY:HasFocus() then editY:SetText(tostring(h.y)) end
end
local function move(x,y,free)
 local h=focus if not h then return end
 local a=free and snap and step or 1
 h.x=round(x/a)*a h.y=round(y/a)*a
 set(h,h.x,h.y) h.x,h.y=pos(h) selectHandle(h)
end
local function nudge(x,y)
 if focus then local n=IsShiftKeyDown() and 10 or 1 move(focus.x+x*n,focus.y+y*n) end
end
local function start() if focus then local x,y=GetCursorPosition() drag={focus.x-x,focus.y-y} end end
local function stop() drag=nil hold=nil end
local afterEdit
local function finish(save)
 if not active then return end
 active=false stop() pad:Hide() grid:Hide() bar:Hide()
 if save then S.cfg.step=step S.cfg.snap=snap end
 for k,h in pairs(handles) do
  if h:IsShown() then
   h:Hide()
   if save and not InCombatLockdown() then S.cfg.layout[k]={x=h.x,y=h.y,z=h.z} apply(k) end
  end
 end
 focus=nil
 local done=afterEdit afterEdit=nil
 if done then done(save and not InCombatLockdown()) end
end
local function build()
 grid=CreateFrame("Frame",nil,UIParent) grid:SetAllPoints() grid:SetFrameStrata("DIALOG")
 pad=CreateFrame("Frame",nil,UIParent) pad:SetSize(75,75) pad:SetFrameStrata("TOOLTIP") pad:SetFrameLevel(400) pad:SetClampedToScreen(true) pad:EnableMouse(true)
 for _,v in ipairs({{-1,0},{1,0},{0,1},{0,-1},{0,0}}) do
  local x,y=v[1],v[2]
  local b=W.button(pad,25+x*25,25-y*25,25,"",nil)
  if x==0 and y==0 then
   b.caption:SetText("|cff57dbcb+|r") b:SetScript("OnMouseDown",start)
  else
   for i=0,4 do
    local t=b:CreateTexture(nil,"ARTWORK") t:SetColorTexture(.34,.86,.8,1)
    t:SetSize(x==0 and i*2+1 or 1,y==0 and i*2+1 or 1) t:SetPoint("CENTER",x*(2-i),y*(2-i))
   end
   b:SetScript("OnMouseDown",function() nudge(x,y) hold={x,y,GetTime()+.34} end)
  end
  b:SetScript("OnMouseUp",stop)
 end
 bar=CreateFrame("Frame",nil,UIParent) bar:SetSize(790,70) bar:SetFrameStrata("TOOLTIP") bar:SetFrameLevel(500) bar:SetPoint("BOTTOM",0,16)
 bar:SetScale(math.min(1,UIParent:GetWidth()/800)) bar:EnableMouse(true)
 W.rect(bar,0,0,790,70,.06,.065,.076)
 coord=W.text(bar,12,8,186,L("Selecciona un elemento"),14,true)
 W.text(bar,12,40,20,"X") W.text(bar,110,40,20,"Y")
 editX=S.field(bar,32,36,68,"",function() end) editY=S.field(bar,130,36,68,"",function() end)
 for _,e in ipairs({editX,editY}) do e:SetScript("OnEnterPressed",function() e:ClearFocus() if focus then move(tonumber(editX:GetText()) or focus.x,tonumber(editY:GetText()) or focus.y) end end) end
 bar.spacing=W.button(bar,214,7,72,"",function() step=step>=128 and 8 or step*2 draw() end)
 bar.snap=W.button(bar,292,7,108,"",function() snap=not snap draw() end)
 for i,d in ipairs({-.05,.05}) do W.button(bar,342+i*64,7,58,i==1 and "− 5%" or "+ 5%",function()
  if focus then local h=focus h.z=math.max(.4,math.min(2,h.z+d)) h:SetSize(h.w*h.z,h.height*h.z) move(h.x,h.y) end
 end) end
 W.button(bar,536,7,80,L("Restaurar"),function() if focus then local h=focus h.z=h.base.z h:SetSize(h.w*h.z,h.height*h.z) move(h.base.x,h.base.y) end end)
 W.button(bar,622,7,76,L("Cancelar"),function() finish(false) end)
 W.button(bar,704,7,76,"|cff57dbcb"..L("Guardar").."|r",function() finish(true) end)
 W.text(bar,214,40,562,L("Arrastra para mover   ·   Flechas 1 px   ·   Mayús 10 px   ·   Intro para aplicar X/Y"),13)
 bar:EnableKeyboard(true) bar:SetPropagateKeyboardInput(true)
 bar:SetScript("OnKeyDown",function(_,key)
  local v=({UP={0,1},DOWN={0,-1},LEFT={-1,0},RIGHT={1,0}})[key]
  bar:SetPropagateKeyboardInput(not v and key~="ESCAPE")
  if key=="ESCAPE" then finish(false) elseif v then nudge(v[1],v[2]) end
 end)
 bar:SetScript("OnUpdate",function()
  if drag then local x,y=GetCursorPosition() move(x+drag[1],y+drag[2],true)
  elseif hold then if GetTime()>hold[3] then nudge(hold[1],hold[2]) hold[3]=GetTime()+.065 end
  elseif focus and not focus:IsMouseOver() and not pad:IsMouseOver() then pad:Hide() end
 end)
end
function S.editDebuffBar(key,done)
 if key=="RUITarget" or key=="RUIPersonal" or key=="RaspuRaidDebuffsMarkers" then
  return S.edit(key,done)
 end
end
function S.edit(only,done)
 if active then finish(false) if not only then return end end
 if only and not _G[only] then return end
 if InCombatLockdown() then return end
 scan() if not grid then build() end
 active=true step=S.cfg.step or 32 snap=S.cfg.snap==true grid:Show() bar:Show() pad:Hide() draw()
 coord:SetText(L("Selecciona un elemento"))
 S.cfg.defaults=S.cfg.defaults or {}
 afterEdit=done
 local groups=only and {{[only]=hud[only] or names[only] or (only=="RASPUIChiefAlert" and "High Chief Winterfall" or only)}} or {names,S.windows,hud}
 for _,group in ipairs(groups) do for k,label in pairs(group) do
  local f=_G[k]
  if f and (only or hud[k] or f:IsShown()) then
   local x,y=pos(f)
   if x then
    local h=handles[k]
    if not h then
     h=CreateFrame("Button",nil,UIParent,"BackdropTemplate") handles[k]=h
     h:SetFrameStrata("TOOLTIP") h:SetClampedToScreen(true)
     h:SetBackdrop({bgFile=S.white,edgeFile=S.white,edgeSize=1}) h:SetBackdropColor(.04,.23,.23,.45) h:SetBackdropBorderColor(.3,.86,.8,1)
     local t=h:CreateFontString(nil,"OVERLAY") t:SetFont(S.bold,13,"OUTLINE") t:SetText(label) t:SetPoint("CENTER")
     h:SetScript("OnEnter",function() if not drag and not hold then selectHandle(h) end end)
     h:SetScript("OnMouseDown",function(_,key)
      selectHandle(h)
      if key=="RightButton" then h.z=h.base.z h:SetSize(h.w*h.z,h.height*h.z) move(h.base.x,h.base.y) else start() end
     end) h:SetScript("OnMouseUp",stop)
    end
    h:SetFrameLevel(hud[k] and 300 or 200)
    h.x=x h.y=y h.z=f:GetScale() h.w=f:GetWidth() h.height=f:GetHeight() h.label=label
    S.cfg.defaults[k]=S.cfg.defaults[k] or {x=x,y=y,z=h.z} h.base=S.cfg.defaults[k]
    h:SetSize(math.max(14,h.w*h.z),math.max(14,h.height*h.z)) set(h,x,y) h:Show() if only then selectHandle(h) end
   end
  end
 end end
 return true
end
local profiles
function S.profiles()
 if not profiles then
  profiles=S.window("RUIProfiles",L("Perfiles del personaje"),488,195)
  for i=1,3 do
   local y=60+(i-1)*42
   W.text(profiles,18,y,130,L("Perfil").." "..i,15)
   W.button(profiles,163,y,130,L("Guardar"),function(b) S.cfg.profiles[i]=CopyTable({active=S.cfg.active,layout=S.cfg.layout,step=S.cfg.step,snap=S.cfg.snap}) b.caption:SetText(L("Guardado")) end)
   W.button(profiles,300,y,165,L("Cargar y recargar"),function() if S.cfg.profiles[i] and not InCombatLockdown() then local p=CopyTable(S.cfg.profiles[i]) S.cfg.active=p.active S.cfg.layout=p.layout S.cfg.step=p.step S.cfg.snap=p.snap ReloadUI() end end)
  end
 end
 profiles:Show()
end

local ev=CreateFrame("Frame") ev:RegisterEvent("PLAYER_REGEN_DISABLED") ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent",function(_,e)
 if e=="PLAYER_REGEN_DISABLED" then finish(false) return end
 C_Timer.NewTicker(1,scan)
 -- Restore saved positions after login without entering edit mode.
 C_Timer.After(.7,scan)
end)

S.editTigerChief=function(done) return S.edit("RASPUIChiefAlert",done) end
