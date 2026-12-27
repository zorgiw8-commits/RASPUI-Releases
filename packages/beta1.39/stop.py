from pathlib import Path
import sys
root=Path(sys.argv[1])
def change(name,pairs):
 p=root/name;s=p.read_text()
 for a,b in pairs:
  assert s.count(a)==1,(name,a)
  s=s.replace(a,b)
 p.write_text(s)
change("Routes.lua",[
 ("local S=RASPUIShared","local _,NS=...\nlocal S=RASPUIShared"),
 ("local win\nfunction S.openRoutes()",'''local win
function S.stopRoutes()
 if S.stopHerbs then S.stopHerbs() end
 if NS and NS.Interface and NS.Interface.StopFarm then NS.Interface.StopFarm() end
 if win then win:Hide() end
 print("|cffe96b6bRutas: farmeo detenido.|r")
end
function S.openRoutes()'''),
 ('"Rutas",448,154','"Rutas",448,194'),
 ('  choice(230,"Herboristería","openHerbs")','''  choice(230,"Herboristería","openHerbs")
  local stop=W.button(win,17,139,414,"Detener farmeo",S.stopRoutes)
  stop.fill:SetColorTexture(.28,.11,.12,1)
  stop.caption:SetTextColor(1,.78,.78)'''),
])
change("Herbs.lua",[
 ('local start\nstart=button','''local start
local function setRunning(active)
 resetTrial()
 run=not not active;S.burningHerbRun=run
 start.caption:SetText(run and "Pausar" or "Continuar")
 if not run then pending=nil;zone=false;hud:Hide() end
 status:SetText(run and "Registro activo en Burning" or "Registro en pausa")
end
S.stopHerbs=function()
 setRunning(false)
 panel:Hide()
end
start=button'''),
 (''' resetTrial();run=not run;S.burningHerbRun=run;start.caption:SetText(run and "Pausar" or "Continuar")
 if not run then hud:Hide() end
 status:SetText(run and "Registro activo en Burning" or "Registro en pausa")''',' setRunning(not run)'),
])
change("Interface.lua",[
 ('local function SetMasterEnabled(enabled)','local function SetMasterEnabled(enabled,quiet)'),
 ('  Print(DB.enabled and "Enabled." or "Disabled. Open Rutas to enable.")','  if not quiet then Print(DB.enabled and "Enabled." or "Disabled. Open Rutas to enable.") end'),
 ('''f.closeFarmButton:SetScript("OnClick",function()
  GameTooltip:Hide()
  NS.Interface.CloseFarm()
end)''','''-- Explicit global stop: retain timers, saved preferences and recorded loot.
function NS.Interface.StopFarm()
  if not DB then return end
  SetMasterEnabled(false,true)
  NS.Interface.CloseFarm()
  SetStandaloneMode(false)
  if NS.hideCompass then NS.hideCompass() end
end
f.closeFarmButton:SetScript("OnClick",function()
  GameTooltip:Hide()
  NS.Interface.CloseFarm()
end)'''),
])
change("Bridge.lua",[
 ('''function N.release(frame)
 if active==frame then panel:Hide();active=nil;icon=nil end
end''','''function N.hideCompass()
 panel:Hide();active=nil;icon=nil
end
function N.release(frame)
 if active==frame then N.hideCompass() end
end'''),
])
change("WorldMap.lua",[
 ('''function W:ClearPreview()
  requestedFarm, previewFarm, previewProfile=nil,nil,nil
  RefreshAttached()
end''','''function W:ClearPreview()
  requestedFarm, previewFarm, previewProfile=nil,nil,nil
  if farmHighlight then farmHighlight:Hide() end
  RefreshAttached()
end'''),
])
change("RASPUI_Rutas.toc",[("2.0.0-beta1.38","2.0.0-beta1.39")])
