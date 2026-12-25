local LL=RASPUIShared.L or function(key) return key end
if not RASPUIShared.enabled("BiS") then return end
local _ = ...
local S = _G.RASPUIShared
local T,W=S.tools,S.widgets
local text,button,rect=W.text,W.button,W.rect
local classes={{"WARRIOR","Guerrero"},{"PALADIN","Paladín"},{"HUNTER","Cazador"},{"ROGUE","Pícaro"},{"PRIEST","Sacerdote"},{"SHAMAN","Chamán"},{"MAGE","Mago"},{"WARLOCK","Brujo"},{"DRUID","Druida"}}
local colors={WARRIOR="c79c6e",PALADIN="f58cba",HUNTER="abd473",ROGUE="fff569",PRIEST="ffffff",SHAMAN="0070de",MAGE="69ccf0",WARLOCK="9482c9",DRUID="ff7d0a"}
local function colored(class,label)
 local c=RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
 local hex=c and c.r and string.format("%02x%02x%02x",math.floor(c.r*255+.5),math.floor(c.g*255+.5),math.floor(c.b*255+.5)) or colors[class]
 return "|cff"..hex..label.."|r"
end
local upperNames={WARRIOR="GUERRERO",PALADIN="PALADÍN",HUNTER="CAZADOR",ROGUE="PÍCARO",PRIEST="SACERDOTE",SHAMAN="CHAMÁN",MAGE="MAGO",WARLOCK="BRUJO",DRUID="DRUIDA"}
local slots={"Cabeza","Cuello","Hombros","Espalda","Pecho","Muñecas","Manos","Cintura","Piernas","Pies","Anillo 1","Anillo 2","Abalorio 1","Abalorio 2","Arma","Secundaria","A distancia","Reliquia"}
for _,entry in ipairs(classes) do
 local native=LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[entry[1]]
 if native and S.locale~="esES" then
  entry[2]=native
  upperNames[entry[1]]=(strupper or string.upper)(native)
 end
end
local keys={"HEAD","NECK","SHOULDER","CLOAK","CHEST","WRIST","HAND","WAIST","LEGS","FEET","FINGER","FINGER","TRINKET","TRINKET","WEAPONMAINHAND","WEAPONOFFHAND","RANGED","RELIC"}
for i,key in ipairs(keys) do
 local label=_G["INVTYPE_"..key]
 if S.locale~="esES" then slots[i]=(type(label)=="string" and label or key)..(i>=11 and i<=14 and (" "..((i-11)%2+1)) or "") end
end
local frame,db,heading,count,filter,progress,empty,targetButton,returnButton,sourceText
local planner,toggle,help,phaseButton
local headers={}
local tabs,nav,rows={},{},{}
local gold,mint="|cffe9bb8a","|cff57dbcb"
local function selectButton(b,on)
 if on then b.fill:SetColorTexture(.09,.30,.29,1) else b.fill:SetColorTexture(.135,.142,.159,1) end
end
local function tooltip(b)
 local r=b.entry
 GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
 local red,green,blue=S.bisQuality(r[7] or S.bisIDs[r[2]] or r[2])
 GameTooltip:SetText(r[2],red,green,blue)
 GameTooltip:AddLine(b.origin,1,1,1,true)
 if r[5]~="" and S.bisCanEnchant({id=r[7] or S.bisIDs[r[2]]},r[1],db.class) then GameTooltip:AddLine(r[5],.34,.86,.8,true) end
 if r[6]~="" then GameTooltip:AddLine(LL("Legendaria").." • "..r[6],1,.5,.1,true) end
 GameTooltip:AddLine(b.equipped and LL("Equipada") or LL("Clic para marcar o desmarcar"),.76,.78,.82)
 GameTooltip:Show()
end
local function refresh()
 GameTooltip:Hide()
 local list=S.bisLists[db.class]
 local spec,phase=S.bisPhase(list[db.index],db)
 if db.inspectName and db.class==db.inspectClass and not db.inspectApplied[spec.slug] then
  local plan={}
  for k,it in pairs(db.inspectPlan) do plan[k]=it end
  db.plans[spec.slug]=plan
  db.inspectApplied[spec.slug]=true
 end
 returnButton:SetShown(db.inspectName~=nil)
 sourceText:SetShown(db.inspectName==nil)
 phaseButton.caption:SetText(phase.."   >")
 for _,c in ipairs(classes) do
  selectButton(nav[c[1]],db.class==c[1])
  if db.class==c[1] then heading:SetText("BiS   "..colored(c[1],upperNames[c[1]])) end
 end
 for i,b in ipairs(tabs) do
  b:SetShown(list[i]~=nil)
  if list[i] then b.caption:SetText(LL(list[i].title)) selectButton(b,i==db.index) end
 end
 local worn={}
 local show=not db.listView
 for _,h in ipairs(headers) do h:SetShown(not show) end
 planner(db,spec,show)
 toggle.caption:SetText(show and LL("Ver lista") or LL("Ver equipo"))
 if S.bisSync and spec.options and S.bisUpdated and S.bisUpdated[db.phase] then
  help:SetText(LL("Último cambio").."   •   "..S.bisSync.."     |cff57dbcb"..LL("# Posición en la lista   •   s/d sin porcentaje").."|r")
 else
 help:SetText(show and LL("Pasa el ratón por una opción para comparar sus atributos. La selección no cambia tu equipo real.") or LL("Clic para marcar una pieza   •   Pasa el ratón para ver el origen completo y el encantamiento."))
 end
 if db.inspectName then
  help:SetText(LL("Objetivo")..": "..db.inspectName.." · "..LL("Selección temporal · Tus listas originales no cambian."))
 end
 for i=1,18 do
  local link=T.call(GetInventoryItemLink,"player",i)
  local name=type(link)=="string" and link:match("%[(.-)%]")
  local id=T.call(GetInventoryItemID,"player",i)
  name=id and ("id"..id) or name
  if name then worn[name]=(worn[name] or 0)+1 end
 end
 local n,done,total=0,0,#spec.items
 for _,r in ipairs(spec.items) do
  local name=r[2]
  local key=spec.slug..":"..r[1]..":"..name
  local id=r[7] or S.bisIDs[name]
  local token=id and ("id"..id) or name
  if not worn[token] then token=name end
  local equipped=(worn[token] or 0)>0
  if equipped then worn[token]=worn[token]-1 end
  local ok=equipped or db.checked[key]
  if ok then done=done+1 end
  if not db.missing or not ok then
   n=n+1
   local b=rows[n]
   b.key,b.entry,b.equipped=key,r,equipped
   b.origin=r[3]..(r[4]~="" and "  •  "..r[4] or "")
   b.slot:SetText(gold..slots[r[1]].."|r")
   b.name:SetText((id and T.call(C_Item and C_Item.GetItemNameByID,id)) or name)
   b.name:SetTextColor(S.bisQuality(id or name))
   b.enchant:SetText(id and S.bisCanEnchant({id=id},r[1],db.class) and r[5]~="" and "|cff70dc82"..r[5].."|r" or "")
   b.source:SetText(b.origin)
   b.mark:SetText(equipped and mint..LL("Puesto").."|r" or ok and mint..LL("Listo").."|r" or "|cff9da4b0[   ]|r")
   b:SetShown(not show)
  end
 end
 for i=n+1,#rows do rows[i]:Hide() end
 empty:SetShown(not show and n==0)
 count:SetText(mint..done.." / "..total.."|r "..LL("piezas"))
 progress:SetWidth(math.max(1,164*done/total)) progress:SetShown(done>0)
 filter.caption:SetText((not show and db.missing) and LL("Ver todas") or LL("Solo pendientes"))
end
local function build()
 local p=CreateFrame("Frame","RASPUIBiS",UIParent,"BackdropTemplate")
 frame=p
 p:Hide() p:SetSize(930,606) p:SetFrameStrata("DIALOG") p:SetClampedToScreen(true)
 p:SetMovable(true) p:EnableMouse(true) p:RegisterForDrag("LeftButton")
 p:SetScript("OnDragStart",p.StartMoving) p:SetScript("OnDragStop",p.StopMovingOrSizing)
 p:SetPoint("CENTER") table.insert(UISpecialFrames,"RASPUIBiS")
 p:SetBackdrop({bgFile=S.white,edgeFile=S.white,edgeSize=1})
 p:SetBackdropColor(.056,.061,.071,1) p:SetBackdropBorderColor(.49,.37,.24,1)
 rect(p,1,1,197,604,.082,.086,.096) rect(p,198,1,1,604,.31,.26,.21)
 rect(p,199,1,730,92,.091,.099,.111) rect(p,199,93,121,2,.29,.76,.71)
 rect(p,1,561,928,1,.31,.26,.21)
 -- Use the original RASPUI brand artwork from the required core addon.
 local logo=p:CreateTexture(nil,"ARTWORK")
 logo:SetTexture("Interface\\AddOns\\RASPUI\\Logo")
 logo:SetSize(164,82)
 logo:SetPoint("TOPLEFT",p,"TOPLEFT",17,-5.5)
 heading=text(p,220,12,630,"",22,true)
 button(p,888,12,28,"X",function() p:Hide() end)
 button(p,17,105,164,"<  "..LL("Panel principal"),S.home)
 for i,c in ipairs(classes) do
  nav[c[1]]=button(p,17,145+(i-1)*26,164,colored(c[1],c[2]),function()
   db.class=c[1] db.index=db.last[c[1]] or 1 refresh()
  end)
 end
 count=text(p,17,385,164,"",17,true)
 rect(p,17,416,164,4,.2,.22,.23)
 progress=rect(p,17,416,164,4,.29,.76,.71)
 filter=button(p,17,429,164,LL("Solo pendientes"),function() db.missing=not db.listView or not db.missing db.listView=true refresh() end)
 button(p,17,460,164,LL("Cargar mi equipo"),function()
  S.cancelBiSInspect()
  targetButton.caption:SetText(LL("Cargar equipo del target"))
  if db.inspectName then db=T.me.bis end
  local _,class=UnitClass("player")
  if not S.bisLists[class] then T.say(LL("Esta clase no está disponible en BiS.")) return end
  db.class=class
  db.index=db.last[class] or 1
  if not S.bisLists[class][db.index] then db.index=1 end
  local spec=S.bisPhase(S.bisLists[class][db.index],db)
  local equipped=S.bisEquippedPlan(spec)
  if not next(equipped) then T.say(LL("No se pudo leer el equipo actual.")) return end
  db.plans=db.plans or {}
  db.plans[spec.slug]=equipped
  db.listView=false
  refresh()
 end)
 targetButton=button(p,17,491,164,LL("Cargar equipo del target"),function()
  targetButton.caption:SetText(LL("Inspeccionando..."))
  local function fail(message)
   targetButton.caption:SetText(LL("Cargar equipo del target"))
   T.say(message)
  end
  S.requestBiSInspect(function(class)
   local list=S.bisLists[class]
   if not list then return end
   local idx=db.class==class and db.index or (T.me.bis.last[class] or 1)
   if not list[idx] then idx=1 end
   local tmp={class=class,phase=db.phase}
   return S.bisPhase(list[idx],tmp)
  end,function(plan,req,missing)
   targetButton.caption:SetText(LL("Cargar equipo del target"))
   local previous=db
   local last={}
   for k,v in pairs(T.me.bis.last or {}) do last[k]=v end
   local idx=previous.class==req.class and previous.index or (last[req.class] or 1)
   if not S.bisLists[req.class][idx] then idx=1 end
   db={class=req.class,index=idx,last=last,checked={},plans={},phase=previous.phase,
       inspectName=req.name,inspectClass=req.class,inspectPlan=plan,inspectApplied={}}
   db.listView=false
   refresh()
   if missing>0 then T.say(LL("Importado el equipo de").." "..req.name..". "..missing.." "..LL("piezas sin enlace completo; no se han inventado sus encantamientos.")) end
  end,fail)
 end)
 button(p,17,522,164,LL("Exportar a WoWSims"),function()
  local spec=S.bisPhase(S.bisLists[db.class][db.index],db)
  S.openBiSExport(p,db,spec)
 end)
 for i=1,4 do
  tabs[i]=button(p,216+(i-1)*175,55,169,"",function() db.index=i db.last[db.class]=i refresh() end)
 end
 for _,v in ipairs({{10,LL("RANURA")},{100,LL("OBJETO")},{358,LL("ORIGEN")},{642,LL("ESTADO")}}) do
  headers[#headers+1]=text(p,216+v[1],102,85,gold..v[2].."|r",12)
 end
 empty=text(p,222,160,658,mint..LL("¡Lista completa! Ya tienes todas las piezas.").."|r",17,true)
 for i=1,17 do
  local b=CreateFrame("Button",nil,p)
  rows[i]=b b:SetSize(694,24) b:SetPoint("TOPLEFT",216,-124-(i-1)*25)
  local shade=i%2==1 and .107 or .083
  rect(b,0,0,694,24,shade,shade+.008,shade+.023)
  b:SetHighlightTexture(S.white) b:GetHighlightTexture():SetVertexColor(.35,.91,.85,.12)
  b.slot=text(b,10,3,87,"",13) b.name=text(b,100,0,255,"",12,true) b.enchant=text(b,100,12,255,"",10)
  b.source=text(b,358,3,280,"",13) b.mark=text(b,642,3,51,"",12)
  b:SetScript("OnEnter",tooltip) b:SetScript("OnLeave",function() GameTooltip:Hide() end)
  b:SetScript("OnClick",function(self)
   if self.equipped then return end
   db.checked[self.key]=not db.checked[self.key] or nil
   refresh()
  end)
 end
 sourceText=text(p,17,576,165,gold.."WOWTBC.GG|r",12)
 returnButton=button(p,17,570,164,LL("Volver a mi BiS"),function()
  S.cancelBiSInspect()
  targetButton.caption:SetText(LL("Cargar equipo del target"))
  db=T.me.bis
  refresh()
 end)
 planner=S.buildPlanner(p,slots)
 phaseButton=button(p,577,12,161,"T1",function() S.bisPhase(S.bisLists[db.class][db.index],db,true) refresh() end)
 toggle=button(p,747,12,130,LL("Ver lista"),function() db.listView=not db.listView refresh() end)
 help=text(p,220,575,689,LL("Clic para marcar una pieza   •   Pasa el ratón para ver el origen completo y el encantamiento."),13)
 p:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
 p:SetScript("OnEvent",function(_,event,id,ok)
  if not p:IsShown() then return end
  if event=="PLAYER_EQUIPMENT_CHANGED" then refresh()
  elseif event=="GET_ITEM_INFO_RECEIVED" and ok then
   for _,b in ipairs(rows) do
    local entry=b.entry
    if b:IsShown() and entry and (entry[7] or S.bisIDs[entry[2]])==id then b.name:SetText(T.call(C_Item and C_Item.GetItemNameByID,id) or entry[2]) b.name:SetTextColor(S.bisQuality(id)) end
   end
  end
 end)
 p:RegisterEvent("GET_ITEM_INFO_RECEIVED")
 p:SetScript("OnHide",function() S.cancelBiSInspect() targetButton.caption:SetText(LL("Cargar equipo del target")) GameTooltip:Hide() end)
end
function S.openBiS()
 if not T.me then return end
 if frame and frame:IsShown() then frame:Hide() return end
 local _,class=UnitClass("player")
 T.me.bis=T.me.bis or {class=class,index=1,last={},checked={}}
 db=T.me.bis
 db.last=db.last or {} db.checked=db.checked or {}
 if not S.bisLists[db.class] then db.class="ROGUE" end
 if not S.bisLists[db.class][db.index] then db.index=1 end
 if not frame then build() end
 if RASPUIHome then RASPUIHome:Hide() end
 if RASPUITools then RASPUITools:Hide() end
 frame:SetScale(math.min((S.db.scale or 100)/100,UIParent:GetWidth()/948,UIParent:GetHeight()/624))
 refresh() frame:Show() frame:Raise()
end



local ranks={}
local function indexRank(id,phase,label,n)
 if not id then return end
 ranks[id]=ranks[id] or {}
 local byPhase=ranks[id] byPhase[phase]=byPhase[phase] or {}
 local list=byPhase[phase] list[label]=math.min(list[label] or 999,n)
end
local function phaseKey(s)
 if not s or s=="tier1" or s=="phase1" or s=="t1" or s=="1" or s=="tier-1" or s=="phase-1" then return "T1" end
 return s
end
for _,c in ipairs(classes) do
 for _,spec in ipairs(S.bisLists[c[1]] or {}) do
  local label=c[2].." · "..LL(spec.title)
  local main=false
  for phase,list in pairs(S.bisExtra[spec.slug] or {}) do
   local k=phaseKey(phase) if k=="T1" then main=true end
   for _,slot in ipairs(list) do for n,r in ipairs(slot[3]) do indexRank(r[1],k,label,n) end end
  end
  if not main then for _,r in ipairs(spec.items) do indexRank(r[7] or S.bisIDs[r[2]],"T1",label,1) end end
 end
end
function S.journalRank(id)
 local db=T.me and T.me.bis
 local _,class=UnitClass("player")
 class=db and db.class or class
 local spec=(S.bisLists[class] or {})[db and db.index or 1]
 local phase=phaseKey(db and db.phase)
 for _,c in ipairs(classes) do
  if c[1]==class and spec then
   local label=c[2].." · "..LL(spec.title)
   local list=ranks[id] and ranks[id][phase]
   return list and list[label],label,phase
  end
 end
end
function S.bisTip(t,id)
 local byPhase=ranks[id] if not byPhase then return end
 local k=phaseKey(T.me and T.me.bis and T.me.bis.phase)
 if not byPhase[k] then
  for _,phase in ipairs({"T1","pre-raid","pre-raid-realistic"}) do if byPhase[phase] then k=phase break end end
 end
 local list=byPhase[k] if not list then return end
 local sorted={} for label,n in pairs(list) do sorted[#sorted+1]={label,n} end
 table.sort(sorted,function(a,b) if a[2]==b[2] then return a[1]<b[1] end return a[2]<b[2] end)
 t:AddLine("RASPUI    ·    BiS    "..k,.34,.86,.8)
 for _,v in ipairs(sorted) do t:AddDoubleLine(v[1],"#"..v[2],.9,.92,.94,1,.76,.45) end
end
