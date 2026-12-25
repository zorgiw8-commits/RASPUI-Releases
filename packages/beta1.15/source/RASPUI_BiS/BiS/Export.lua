local LL=RASPUIShared.L or function(key) return key end
if not RASPUIShared.enabled("BiS") then return end
local S=RASPUIShared
local T,W=S.tools,S.widgets
local inv={1,2,3,15,5,9,10,6,7,8,11,12,13,14,16,17,18}
local function readLink(link)
 if type(link)~="string" then return nil end
 local data=link:match("item:([%d:]+)")
 if not data then return nil end
 local fields={}
 for field in (data..":"):gmatch("([^:]*):") do fields[#fields+1]=tonumber(field) or 0 end
 local id=fields[1]
 if not id or id<=0 then return nil end
 return {id=id,enchant=fields[2] or 0,gems={fields[3] or 0,fields[4] or 0,fields[5] or 0,fields[6] or 0},link=link}
end
function S.bisExportItems(db,spec,equipped)
 local gear,missing,missingEnchants={},{},{}
 local _,playerClass=UnitClass("player")
 local plan=db.plans and db.plans[spec.slug]
 local base={}
 local offhand=false
 for _,r in ipairs(spec.items) do if r[1]==16 then offhand=true end end
 for _,r in ipairs(spec.items) do base[r[1]]={id=r[7] or S.bisIDs[r[2]],name=r[2],enchant=r[5],two=r[1]==15 and not offhand} end
 for k,slot in ipairs(inv) do
  local link=T.call(GetInventoryItemLink,"player",slot)
  local worn=readLink(link)
  if equipped then
   local entry=worn or (T.call(GetInventoryItemID,"player",slot) and {id=T.call(GetInventoryItemID,"player",slot)})
   if entry then
    local enc,id,_,unknown=S.bisEnchantInfo({id=entry.id,link=link,source="Equipado"},k,playerClass)
    entry.enchant=id
    if unknown then missingEnchants[#missingEnchants+1]=enc end
   end
   gear[slot]=entry
  else
   local idx=k==17 and (((plan or base)[18]) and 18 or 17) or k
   local it=(plan or base)[idx]
   if it then
    if not tonumber(it.id) then missing[#missing+1]=it.name or tostring(idx)
    else
     local fromLink=readLink(it.link)
     local entry=fromLink and fromLink.id==it.id and fromLink or {id=it.id}
     local enchantName,enchantID,_,unknown=S.bisEnchantInfo(it,idx,db.class)
     entry.enchant=nil
     if enchantID~=nil then entry.enchant=enchantID
     elseif unknown then missingEnchants[#missingEnchants+1]=enchantName end
     gear[slot]=entry
    end
   end
  end
 end
 return gear,missing,missingEnchants
end
-- EquipmentSpec JSON is embedded in the simulator's IndividualSimSettings player.
-- The official addon API is preferred for character metadata and link parsing.
function S.bisGearJSON(gear)
 local items={}
 for i,slot in ipairs(inv) do
  local item=gear[slot]
  if not item then items[i]="{}"
  else
   local fields={string.format('"id":%d',item.id)}
   if item.enchant and item.enchant>0 then fields[#fields+1]=string.format('"enchant":%d',item.enchant) end
   items[i]="{"..table.concat(fields,",").."}"
  end
 end
 return '{"player":{"equipment":{"items":['..table.concat(items,",")..']}}}'
end
local win,exportDB,exportSpec,reset
function S.openBiSExport(parent,db,spec)
 exportDB,exportSpec=db,spec
 if win then reset() win:Show() return end
 local w=CreateFrame("Frame",nil,parent,"BackdropTemplate")
 win=w
 w:SetSize(610,310) w:SetPoint("CENTER") w:SetFrameLevel(parent:GetFrameLevel()+15)
 w:EnableMouse(true) w:SetBackdrop({bgFile=S.white,edgeFile=S.white,edgeSize=1})
 w:SetBackdropColor(.056,.061,.071,1) w:SetBackdropBorderColor(.49,.37,.24,1)
 W.text(w,16,10,540,LL("Exportar a WoWSims"),20,true)
 W.button(w,570,10,28,"X",function() w:Hide() end)
 local note=W.text(w,16,82,578,LL("Elige qué equipo quieres simular."),13)
 note:SetWordWrap(true)
 local box=CreateFrame("EditBox",nil,w,"InputBoxTemplate")
 box:SetPoint("TOPLEFT",18,-125) box:SetSize(572,28) box:SetAutoFocus(false)
 box:SetScript("OnEscapePressed",function() box:ClearFocus() end)
 box:SetScript("OnEditFocusGained",function(self) self:HighlightText() end)
 local instructions=W.text(w,16,165,578,"",13) instructions:SetWordWrap(true)
 local function generate(equipped)
  local gear,missing,missingEnchants=S.bisExportItems(exportDB,exportSpec,equipped)
  if #missing>0 then note:SetText(LL("Faltan IDs de objetos")..": "..table.concat(missing,", ")) box:SetText("") return end
  local _,class=UnitClass("player")
  local ace=LibStub and LibStub("AceAddon-3.0",true)
  local exporter=ace and ace:GetAddon("WowSimsExporter",true)
  if #missingEnchants==0 and exporter and type(exporter.ExportGear)=="function" and (equipped or (not exportDB.inspectName and class==exportDB.class)) then
   local ok,result=pcall(exporter.ExportGear,exporter,gear)
   if ok and result then w:Hide() return end
  end
  box:SetText(S.bisGearJSON(gear)) box:SetFocus() box:HighlightText()
  note:SetText(equipped and LL("Equipo actual preparado.") or (exportDB.inspectName and LL("Selección del objetivo preparada")..": "..exportDB.inspectName or LL("Selección BiS preparada.")))
  if #missingEnchants>0 then
   note:SetText(LL("Faltan IDs de").." "..#missingEnchants.." "..LL("encantamientos; selección exportada sin ellos."))
  end
  instructions:SetText(LL("Ctrl+C · Abre el simulador de la especialización que corresponda en wowsims.com/forever, elige Import > JSON y pega el equipo. Configura talentos, raza y encantamientos que falten. Para exportar también el personaje usa WoWSims Exporter actualizado."))
 end
 W.button(w,16,44,280,LL("Mi equipo equipado"),function() generate(true) end)
 W.button(w,310,44,280,LL("Equipo BiS seleccionado"),function() generate(false) end)
 W.button(w,16,264,180,LL("Seleccionar texto"),function() box:SetFocus() box:HighlightText() end)
 W.button(w,414,264,180,LL("Cerrar"),function() w:Hide() end)
 reset=function() box:SetText("") note:SetText(LL("Elige qué equipo quieres simular.")) instructions:SetText("") end
 w:Show()
end
