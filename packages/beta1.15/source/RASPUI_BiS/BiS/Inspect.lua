local LL=RASPUIShared.L or function(key) return key end
if not RASPUIShared.enabled("BiS") then return end
local S=RASPUIShared
local T=S.tools
local call=T.call
local pending,events
local function normalInspectOpen()
 return InspectFrame and InspectFrame:IsShown()
end
local function stop(message)
 local req=pending
 if not req then return end
 pending=nil
 if not normalInspectOpen() then call(ClearInspectPlayer) end
 if message then req.fail(message) end
end
function S.cancelBiSInspect(message)
 stop(message)
end
local function stillValid(req)
 return pending==req and call(UnitGUID,"target")==req.guid and not normalInspectOpen()
end
local function read(req,attempt)
 if not stillValid(req) then
  if pending==req then stop(LL("La inspección se ha cancelado.")) end
  return
 end
 local set,missing=S.bisEquippedPlan(req.spec,"target",LL("Objetivo")..": "..req.name)
 if (not next(set) or missing>0) and attempt<5 then
  C_Timer.After(.3,function() read(req,attempt+1) end)
  return
 end
 if not next(set) then stop(LL("No se pudo leer el equipo del objetivo.")) return end
 stop()
 req.done(set,req,missing)
end
local function dispatch(_,event,guid)
 local req=pending
 if not req then return end
 if event=="PLAYER_TARGET_CHANGED" then
  stop(LL("Has cambiado de objetivo. Selecciona al jugador y vuelve a pulsar."))
 elseif event=="INSPECT_READY" and guid==req.guid and not req.ready then
  req.ready=true
  read(req,1)
 end
end
function S.requestBiSInspect(specForClass,done,fail)
 if pending then stop() end
 if not call(UnitIsPlayer,"target") or call(UnitIsUnit,"player","target") then
  fail(LL("Selecciona a otro jugador para inspeccionarlo.")) return
 end
 if call(InCombatLockdown) then fail(LL("Sal del combate para inspeccionar al objetivo.")) return end
 if normalInspectOpen() then fail(LL("Cierra la ventana de inspección de WoW antes de continuar.")) return end
 if not call(CanInspect,"target",false) or (CheckInteractDistance and not call(CheckInteractDistance,"target",1)) then
  fail(LL("El objetivo no se puede inspeccionar. Acércate al jugador.")) return
 end
 local guid=call(UnitGUID,"target")
 local _,class=call(UnitClass,"target")
 local name=call(UnitName,"target") or LL("Jugador")
 local spec=class and specForClass(class)
 if not guid or not spec then fail(LL("La clase del objetivo no está disponible en BiS.")) return end
 if type(NotifyInspect)~="function" or not C_Timer or type(C_Timer.After)~="function" then
  fail(LL("La API de inspección no está disponible.")) return
 end
 if not events then
  local f=CreateFrame("Frame")
  local ok=pcall(function()
   f:RegisterEvent("INSPECT_READY")
   f:RegisterEvent("PLAYER_TARGET_CHANGED")
   f:SetScript("OnEvent",dispatch)
  end)
  if not ok then fail(LL("La API de inspección no está disponible.")) return end
  events=f
 end
 local req={guid=guid,name=name,class=class,spec=spec,done=done,fail=fail}
 pending=req
 local ok=pcall(NotifyInspect,"target")
 if not ok then stop(LL("WoW no ha permitido inspeccionar al objetivo.")) return end
 C_Timer.After(6,function()
  if pending==req then stop(LL("No se han recibido datos del objetivo. Acércate y vuelve a intentar.")) end
 end)
end
