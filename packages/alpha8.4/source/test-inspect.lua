local callbacks,frame,seq={},nil,0
local target="GUID-1"
local player=true
local eligible=true
local inRange=true
local combat=false
local gearReady=true
local complete=true
local inspected=0
local cleared=0
function CreateFrame()
 frame={RegisterEvent=function()end,SetScript=function(self,k,v) self[k]=v end}
 return frame
end
C_Timer={After=function(t,f) callbacks[#callbacks+1]={t=t,f=f} end}
function UnitGUID(unit) return unit=="target" and target or "SELF" end
function UnitIsPlayer() return player end
function UnitIsUnit(a,b) return false end
function CanInspect() return eligible end
function CheckInteractDistance() return inRange end
function InCombatLockdown() return combat end
function UnitClass(unit) return "Rogue","ROGUE" end
function UnitName() return "Objetivo" end
function NotifyInspect(unit) assert(unit=="target") inspected=inspected+1 end
function ClearInspectPlayer() cleared=cleared+1 end
function GetInventoryItemID(unit,slot)
 if unit=="player" and slot==1 then return 100 end
 if unit=="target" and gearReady and slot==1 then return 100 end
 if unit=="target" and gearReady and slot==16 then return 101 end
end
function GetInventoryItemLink(unit,slot)
 if unit=="player" and slot==1 then return "|Hitem:100:555:0:0:0|h[Helm]|h" end
 if unit=="target" and gearReady and complete and slot==1 then return "|Hitem:100:777:12:0:0|h[Helm]|h" end
 if unit=="target" and gearReady and slot==16 then return "|Hitem:101:88:0:0:0|h[Sword]|h" end
end
function GetItemInfo(input) return "Item" end
function GetItemInfoInstant(id) return id,nil,nil,id==101 and "INVTYPE_2HWEAPON" or "INVTYPE_HEAD" end
RASPUIShared={enabled=function() return true end,tools={call=function(f,...) if f then return f(...) end end},widgets={},bisIDs={}}
dofile("bis84/RASPUI_BiS/BiS/Planner.lua")
dofile("bis84/RASPUI_BiS/BiS/Inspect.lua")
dofile("bis84/RASPUI_BiS/BiS/Export.lua")
local S=RASPUIShared
local spec={slug="rogue",items={}}
local success,err,missing,plan
local function start()
 success,err,missing,plan=nil,nil,nil,nil
 S.requestBiSInspect(function(class) assert(class=="ROGUE") return spec end,
  function(p,r,m) success=r.name plan=p missing=m end,
  function(msg) err=msg end)
end
local function event(event,guid) frame.OnEvent(frame,event,guid) end
local function retries()
 for attempt=1,5 do
  local q=callbacks callbacks={}
  for _,c in ipairs(q) do if c.t<1 then c.f() end end
 end
end
start();assert(inspected==1 and not success);event("INSPECT_READY","WRONG");assert(not success)
event("INSPECT_READY",target);assert(success=="Objetivo" and missing==0 and plan[1].inspected and plan[15].two and not plan[16])
local gear=S.bisExportItems({inspectName="Objetivo",plans={rogue=plan}},spec,false)
assert(gear[1].enchant==777 and gear[1].gems[1]==12 and gear[16].enchant==88)
print("PASS: target gear and actual target enchants, not player's")
start();target="GUID-2";event("PLAYER_TARGET_CHANGED");assert(err and not success);event("INSPECT_READY",target);assert(not success)
player=false;start();assert(err and not success);player=true
inRange=false;start();assert(err);inRange=true
combat=true;start();assert(err);combat=false
complete=false;start();event("INSPECT_READY",target);retries();assert(success and missing==1)
gear=S.bisExportItems({inspectName="Objetivo",plans={rogue=plan}},spec,false)
assert(gear[1].id==100 and not gear[1].enchant)
print("PASS: cancel, NPC, distance, combat, missing links without borrowing player enchants")
start();for _,c in ipairs(callbacks) do if c.t==6 then c.f() end end;assert(err and not success)
print("PASS: timeout")
