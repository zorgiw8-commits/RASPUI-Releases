local LL=RASPUIShared.L or function(key) return key end
if not RASPUIShared.enabled("BiS") then return end
local _ = ...
local S = _G.RASPUIShared
local T,W=S.tools,S.widgets
local call,button,text,rect=T.call,W.button,W.text,W.rect
local C=C_Item or {}
local inv={1,2,3,15,5,9,10,6,7,8,11,12,13,14,16,17,18,18}
local positions={1,2,3,4,5,6,7,10,9,8,11,12,13,14,15,16,17}
local types={"HEAD","NECK","SHOULDER","CLOAK","CHEST","WRIST","HAND","WAIST","LEGS","FEET","FINGER","FINGER","TRINKET","TRINKET","WEAPON","WEAPONOFFHAND","RANGED","RELIC"}
local function accepts(k,t)
 if not t then return false end
 if t=="INVTYPE_"..types[k] then return true end
 if k==5 then return t=="INVTYPE_ROBE" end
 if k==15 then return t=="INVTYPE_2HWEAPON" or t=="INVTYPE_WEAPONMAINHAND" end
 if k==16 then return t=="INVTYPE_WEAPON" or t=="INVTYPE_SHIELD" or t=="INVTYPE_HOLDABLE" end
 if k==17 then return t=="INVTYPE_THROWN" or t=="INVTYPE_RANGEDRIGHT" or t=="INVTYPE_RELIC" end
end
local qualityFallback={[0]={.62,.62,.62},[1]={1,1,1},[2]={.12,1,0},[3]={0,.44,.87},[4]={.64,.21,.93},[5]={1,.5,0},[6]={.9,.8,.5},[7]={0,.8,1}}
-- One color source for borders and item names in every BiS view.
function S.bisQuality(item)
 local _,_,q
 if item then _,_,q=call(C.GetItemInfo or GetItemInfo,item) end
 local col=q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
 if not q and type(item)=="number" then call(C.RequestLoadItemDataByID,item) end
 local fallback=qualityFallback[q] or {.72,.72,.72}
 return col and col.r or fallback[1],col and col.g or fallback[2],col and col.b or fallback[3]
end
local function qualityStyle(rim,name,it)
 local r,g,b=S.bisQuality(it and (it.id or it.link or it.name))
 rim:SetColorTexture(r,g,b,1)
 name:SetTextColor(r,g,b,1)
end
local function kind(id)
 local _,_,_,t=call(C.GetItemInfoInstant or GetItemInfoInstant,id)
 return t
end
-- Snapshot actual gear by inventory slot, keeping enchant/gem links intact.
function S.bisEquippedPlan(spec,unit,source)
 unit=unit or "player"
 local relic=false
 for _,row in ipairs(spec.items or {}) do if row[1]==18 then relic=true break end end
 local set,missing={},0
 for _,pos in ipairs(positions) do
  local id=call(GetInventoryItemID,unit,inv[pos])
  local link=call(GetInventoryItemLink,unit,inv[pos])
  if not id and type(link)=="string" then id=tonumber(link:match("item:(%d+)")) end
  if id then
   if type(link)~="string" then missing=missing+1 link=nil end
   local t=kind(id)
   local k=pos==17 and (t=="INVTYPE_RELIC" or (not t and relic)) and 18 or pos
   local name=call(C.GetItemInfo or GetItemInfo,link or id)
   if not name and type(link)=="string" then name=link:match("%[(.-)%]") end
   set[k]={id=id,name=name or (LL("Objeto").." "..id),source=source or "Equipado",inspected=unit~="player" or nil,link=link,two=t=="INVTYPE_2HWEAPON"}
  end
 end
 return set,missing
end
local labels={STRENGTH="Fuerza",AGILITY="Agilidad",STAMINA="Aguante",INTELLECT="Intelecto",SPIRIT="Espíritu",ARMOR="Armadura",ATTACK_POWER="Poder de ataque",CRIT_RATING="Índice crítico",HIT_RATING="Índice de golpe",DEFENSE_SKILL_RATING="Defensa",DODGE_RATING="Índice de esquiva",HASTE_RATING="Índice de celeridad",MANA_REGENERATION="Maná cada 5 s",SPELL_HEALING_DONE="Sanación",SPELL_DAMAGE_DONE="Daño mágico",ARCANE_DAMAGE="Daño arcano",FIRE_DAMAGE="Daño de fuego",FROST_DAMAGE="Daño de escarcha",HOLY_DAMAGE="Daño sagrado",NATURE_DAMAGE="Daño de naturaleza",SHADOW_DAMAGE="Daño de sombras",HEALTH="Salud",MANA="Maná",BLOCK_VALUE="Valor de bloqueo",RANGED_ATTACK_POWER="Poder de ataque a distancia",FERAL_ATTACK_POWER="Poder de ataque feral",DODGE_PERCENT="Esquiva (%)",PARRY_PERCENT="Parada (%)",BLOCK_PERCENT="Bloqueo (%)",MELEE_HIT_PERCENT="Golpe cuerpo a cuerpo (%)",SPELL_HIT_PERCENT="Golpe con hechizos (%)",RANGED_HIT_PERCENT="Golpe a distancia (%)",MELEE_CRIT_PERCENT="Crítico cuerpo a cuerpo (%)",SPELL_CRIT_PERCENT="Crítico con hechizos (%)",RANGED_CRIT_PERCENT="Crítico a distancia (%)",MELEE_HASTE_PERCENT="Celeridad cuerpo a cuerpo (%)",RANGED_HASTE_PERCENT="Celeridad a distancia (%)",SPELL_HASTE_PERCENT="Celeridad con hechizos (%)",MAIN_HAND_DAMAGE="Daño extra arma principal",OFF_HAND_DAMAGE="Daño extra arma secundaria",RANGED_WEAPON_DAMAGE="Daño extra a distancia",ARCANE_RESISTANCE="Resistencia arcana",FIRE_RESISTANCE="Resistencia al fuego",FROST_RESISTANCE="Resistencia a escarcha",NATURE_RESISTANCE="Resistencia a naturaleza",SHADOW_RESISTANCE="Resistencia a sombras",SPELL_PENETRATION="Penetración de hechizos",HEALTH_REGENERATION="Salud cada 5 s",EXPERTISE_RATING="Índice de pericia",ARMOR_PENETRATION_RATING="Penetración de armadura",BLOCK_RATING="Índice de bloqueo",PARRY_RATING="Índice de parada"}
local aliases={RESISTANCE0_NAME="ARMOR",SPELL_HEALING_DONE="SPELL_HEALING_DONE",HEALING_DONE="SPELL_HEALING_DONE",HEALING_POWER="SPELL_HEALING_DONE",SPELL_DAMAGE_DONE="SPELL_DAMAGE_DONE",SPELL_DAMAGE="SPELL_DAMAGE_DONE",BONUS_ARMOR="ARMOR",ARMOR_NO_MODS="ARMOR",DEFENSE_RATING="DEFENSE_SKILL_RATING",MANA_REGENERATION="MANA_REGENERATION",MANA_REGEN="MANA_REGENERATION",POWER_REGEN0="MANA_REGENERATION",HEALTH_REGEN="HEALTH_REGENERATION",HIT_MELEE_RATING="HIT_RATING",CRIT_MELEE_RATING="CRIT_RATING",HASTE_MELEE_RATING="HASTE_RATING"}
local function normalized(k)
 local key=k:gsub("^ITEM_MOD_",""):gsub("_SHORT$","")
 return aliases[key] or key
end
local function label(k)
 local v=_G["ITEM_MOD_"..k.."_SHORT"] or _G[k]
 if S.locale=="esES" and labels[k] then return labels[k] end
 if type(v)=="string" and v~="" and not v:find("%%") then return v end
 local key="STAT_"..k
 local translated=LL(key)
 if translated~=key then return translated end
 return (k:gsub("_PERCENT$"," (%%)"):gsub("_"," "))
end
local function add(result,k,v) result[k]=(result[k] or 0)+v end
function S.bisSumGear(set,class)
 local result,known,total,unknown,procs={},0,0,0,0
 for k,item in pairs(set) do
  total=total+1
  -- Always query the bare item: the selected enchant is added separately exactly once.
  local stats=item.id and call(C.GetItemStats or GetItemStats,"item:"..item.id)
  if type(stats)=="table" then
   known=known+1
   for raw,v in pairs(stats) do
    if T.safe(v) and type(v)=="number" and v~=0 and not raw:find("SOCKET") then
     local key=normalized(raw)
     if key=="SPELL_POWER" then add(result,"SPELL_DAMAGE_DONE",v) add(result,"SPELL_HEALING_DONE",v)
     else add(result,key,v) end
    end
   end
  end
  local extra,missing,proc=S.bisEnchantStats(item,k,class)
  for key,v in pairs(extra) do add(result,key,v) end
  if missing then unknown=unknown+1 end
  if proc then procs=procs+1 end
 end
 return result,known,total,unknown,procs
end
local function formatStat(k,v)
 local value=string.format("%.2f",v):gsub("0+$",""):gsub("%.$","")
 return value..(k:find("_PERCENT$") and "%" or "")
end
local function change(a,b,k)
 if a==b then return "—" end
 local color=a>b and "|cff57dbcb" or "|cffff796c"
 if k and k:find("_PERCENT$") then return color..string.format("%+.2f",a-b).." pp|r" end
 if b==0 then return color..string.format("%+g",a-b).." "..LL("pts").."|r" end
 return color..string.format("%+.1f%%",100*(a-b)/math.abs(b)).."|r"
end
local function copy(t) local r={} for k,v in pairs(t) do r[k]=v end return r end
function S.buildPlanner(p,slots)
 local f=CreateFrame("Frame",nil,p)
 f:SetPoint("TOPLEFT",200,-96) f:SetSize(727,463)
 f:EnableMouse(true)
 rect(f,0,0,727,463,.056,.061,.071)
 local gear,lines,options={}, {}, {}
 local current,base,selected,player,config,choices,active,offset,first
 local index,draw
 local title=text(f,213,18,298,"|cffe9bb8a"..LL("ATRIBUTOS DEL EQUIPO").."|r",15,true)
 local status=text(f,213,44,297,"",12)
 rect(f,204,69,316,1,.31,.26,.21)
 text(f,213,76,151,LL("Atributo"),12) text(f,365,76,58,LL("Suma"),12) local compare=text(f,420,76,94,LL("vs. equipado"),12)
 for i=1,10 do
  local y=98+(i-1)*23
  if i%2==1 then rect(f,205,y,313,22,.097,.104,.12) end
  lines[i]={text(f,213,y+2,149,"",13),text(f,365,y+2,54,"",13,true),text(f,420,y+2,94,"",13)}
 end
 local hint=text(f,210,331,308,"",12)
 local function showStats(set,preview)
  compare:SetText(preview and LL("vs. selección") or LL("vs. equipado"))
  local a,n,m,u,proc=S.bisSumGear(set,config.class)
  local _,playerClass=UnitClass("player")
  local b,x,y,z=S.bisSumGear(preview and selected or player,preview and config.class or playerClass)
  local valid=n==m and x==y and y>0 and u==0 and z==0
  local keys={}
  for k in pairs(a) do keys[#keys+1]=k end
  if valid then for k in pairs(b) do if not a[k] then keys[#keys+1]=k end end end
  table.sort(keys,function(l,r) return label(l)<label(r) end)
  first=math.max(1,math.min(first or 1,#keys-9))
  title:SetText(preview and "|cff57dbcb"..LL("VISTA PREVIA").."|r" or "|cffe9bb8a"..LL("ATRIBUTOS DEL EQUIPO").."|r")
  status:SetText((n<m or u>0) and ("|cffffba70"..LL("Parcial").."|r · "..n.."/"..m.." "..LL("piezas").." · "..u.." "..LL("enchants sin datos")) or ("|cff57dbcb"..n.."/"..m.." "..LL("piezas").."|r · "..LL("Incluye enchants fijos")))
  for i,row in ipairs(lines) do
   local k=keys[first+i-1]
   row[1]:SetText(k and label(k) or "")
   row[2]:SetText(k and formatStat(k,a[k] or 0) or "")
   row[3]:SetText(k and (valid and change(a[k] or 0,b[k] or 0,k) or "—") or "")
  end
  hint:SetText((#keys>10 and LL("Rueda para más atributos").." · " or "")..(valid and LL("Sin procs, buffs ni sets") or LL("Comparación parcial: faltan datos")))
 end
 f:EnableMouseWheel(true)
 f:SetScript("OnMouseWheel",function(_,d) first=first-d showStats(selected) end)
 local menu=CreateFrame("Frame",nil,f,"BackdropTemplate")
 menu:SetFrameLevel((tonumber((f:GetFrameLevel())) or 1)+8) menu:SetSize(360,416) menu:SetPoint("TOPLEFT",-193,-4) menu:EnableMouse(true)
 menu:SetBackdrop({bgFile=S.white,edgeFile=S.white,edgeSize=1})
 menu:SetBackdropColor(.07,.08,.09,1) menu:SetBackdropBorderColor(.49,.37,.24,1)
 local caption=text(menu,12,9,303,"",15,true)
 button(menu,319,6,30,"X",function() menu:Hide() end)
 menu:Hide()
 local function withItem(k,item)
  if not item then return copy(selected) end
  local set=copy(selected)
  if not item.link and not item.inspected and item.source~="Equipado" and item.enchantID==nil and not item.enchant and base[k] then
   item=copy(item)
   item.enchant=base[k].enchant
  end
  set[k]=item
  if k==15 and (item.two or kind(item.id)=="INVTYPE_2HWEAPON") then set[16]=nil end
  if k==16 and set[15] and (set[15].two or kind(set[15].id)=="INVTYPE_2HWEAPON") then set[15]=nil end
  return set
 end
 local function tip(b,item)
  GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
  if item.id and GameTooltip.SetHyperlink then pcall(GameTooltip.SetHyperlink,GameTooltip,item.link or "item:"..item.id) else GameTooltip:SetText(item.name) end
  local r,g,b=S.bisQuality(item.id or item.link or item.name)
  GameTooltip:AddLine(item.name,r,g,b,true)
  if item.web then
   GameTooltip:AddLine(item.top and LL("Referencia de WOWTBC.GG") or (item.delta~=nil and LL("Variación publicada respecto al BiS de esta lista") or LL("Sin porcentaje publicado")),.8,.85,.86,true)
  end
  if item.source then GameTooltip:AddLine(LL(item.source),1,.8,.55,true) end
  local ench=S.bisEnchantInfo(item,b.k or active or 1,config.class)
  if ench~="" and S.bisCanEnchant(item,b.k or active or 1,config.class) then GameTooltip:AddLine(LL("Encantamiento")..": "..ench,.35,.92,.44,true) end
  GameTooltip:Show()
 end
 local function commit(set)
  local saved={}
  for k,it in pairs(set) do saved[k]=it end
  config.plans[current.slug]=saved
  selected=set first=1 menu:Hide() GameTooltip:Hide() draw()
 end
 local edit=CreateFrame("EditBox",nil,menu,"InputBoxTemplate")
 edit:SetSize(197,24) edit:SetPoint("TOPLEFT",21,-350) edit:SetAutoFocus(false)
 edit:SetMaxLetters(300)
 local message=text(menu,15,381,330,"",12)
 local list
 local function findByName(query)
  local q=query:lower()
  local matches,seen={},{}
  local function add(id,name,link)
   if not id or not name or seen[id] or not name:lower():find(q,1,true) then return end
   local t=kind(id)
   if not accepts(active,t) then return end
   seen[id]=true
   matches[#matches+1]={id=id,name=name,link=link,source="Búsqueda por nombre",two=t=="INVTYPE_2HWEAPON"}
  end
  for name,id in pairs(S.bisIDs or {}) do add(id,name) end
  for _,phases in pairs(S.bisExtra or {}) do
   for _,slots in pairs(phases) do for _,slot in ipairs(slots) do for _,r in ipairs(slot[3]) do add(r[1],r[2]) end end end
  end
  T.walk(0,4,function(a) add(a.itemID,call(C.GetItemInfo or GetItemInfo,a.itemID),a.hyperlink) end)
  for _,it in pairs(player or {}) do add(it.id,it.name,it.link) end
  local name,link=call(C.GetItemInfo or GetItemInfo,query)
  if link then add(tonumber(link:match("item:(%d+)")),name,link) end
  table.sort(matches,function(a,b)
   local x,y=a.name:lower(),b.name:lower()
   if (x==q)~=(y==q) then return x==q end
   if x==y then return a.id<b.id end
   return x<y
  end)
  return matches
 end
 local function custom()
  local s=edit:GetText() or ""
  local id=tonumber(s:match("item:(%d+)") or s:match("^%s*(%d+)%s*$"))
  if not id then
   s=s:match("^%s*(.-)%s*$")
   if #s<2 then message:SetText(LL("Escribe un nombre, ID o enlace.")) return end
   local matches=findByName(s)
   if #matches==0 then
    for name,known in pairs(S.bisIDs or {}) do
     if name:lower()==s:lower() then call(C.RequestLoadItemDataByID,known) edit:SetText(tostring(known)) message:SetText(LL("ID localizado. Pulsa Buscar / añadir para cargarlo.")) return end
    end
    message:SetText(LL("Sin coincidencias conocidas. Usa ID o enlace.")) return
   end
   choices=matches offset=0
   caption:SetText(slots[active].."   •   "..#matches.." "..LL("resultados"))
   message:SetText(LL("Selecciona una coincidencia de la lista."))
   list() return
  end
  if id<=0 or id>2147483647 then message:SetText(LL("ID de objeto no válido.")) return end
  local t=kind(id)
  if t and t~="" and not accepts(active,t) then message:SetText(LL("Ese tipo de objeto no corresponde a esta ranura.")) return end
  local name=call(C.GetItemInfo or GetItemInfo,id)
  if not name or not t or t=="" then
   call(C.RequestLoadItemDataByID,id)
   message:SetText(LL("Sin datos. Revisa el ID o vuelve a pulsar Probar."))
   return
  end
  edit:ClearFocus()
  commit(withItem(active,{id=id,name=name,link=s:find("item:",1,true) and s or nil,source="Objeto personalizado",two=t=="INVTYPE_2HWEAPON"}))
 end
 button(menu,231,350,112,LL("Buscar / añadir"),custom)
 edit:SetScript("OnEnterPressed",custom)
 edit:SetScript("OnEscapePressed",function() edit:ClearFocus() menu:Hide() end)
 menu:SetScript("OnHide",function() edit:ClearFocus() end)
 list=function()
  for i,b in ipairs(options) do
   local it=choices[i+offset]
   b:SetShown(it~=nil)
   if it then
    qualityStyle(b.rim,b.caption,it) b.pic:SetTexture(T.call(C_Item and C_Item.GetItemIconByID or GetItemIcon,it.id) or 134400) b.caption:SetText((it.web and ("#"..(i+offset).."   ") or "")..(call(C.GetItemNameByID,it.id) or it.name)) b.desc:SetText(LL(it.source))
    local d=it.delta
    local value=it.top and "|cffe9bb8aBiS|r" or (it.web and LL("s/d") or "")
    if d~=nil then value=(d<0 and "|cffff796c" or "|cff57dbcb")..string.format("%+g%%",d).."|r" end
    b.diff:SetText(value)
   end
  end
 end
 for i=1,7 do
  local b=CreateFrame("Button",nil,menu)
  b:SetSize(338,41) b:SetPoint("TOPLEFT",11,-36-(i-1)*44)
  rect(b,0,0,338,41,.127,.137,.15)
  b:SetHighlightTexture(S.white) b:GetHighlightTexture():SetVertexColor(.35,.91,.85,.12)
  b.diff=text(b,252,2,78,"",13,true) b.diff:SetJustifyH("RIGHT")
  b.rim=b:CreateTexture(nil,"ARTWORK",nil,-1) b.rim:SetPoint("TOPLEFT",3,-3) b.rim:SetSize(34,34)
  b.pic=b:CreateTexture(nil,"ARTWORK") b.pic:SetPoint("LEFT",4,0) b.pic:SetSize(32,32) b.caption=text(b,41,2,207,"",13,true) b.desc=text(b,41,21,290,"",11)
  b:SetScript("OnEnter",function(self) tip(self,choices[i+offset]) showStats(withItem(active,choices[i+offset]),true) end)
  b:SetScript("OnLeave",function() GameTooltip:Hide() showStats(selected) end)
  b:SetScript("OnClick",function() commit(withItem(active,choices[i+offset])) end)
  options[i]=b
 end
 menu:EnableMouseWheel(true)
 menu:SetScript("OnMouseWheel",function(_,d) offset=math.max(0,math.min(#choices-7,offset-d)) GameTooltip:Hide() list() showStats(selected) end)
 local function open(k)
  GameTooltip:Hide()
  edit:SetText("") message:SetText(LL("Nombre, ID o enlace de cualquier objeto."))
  active=k choices={} offset=0
  local seen={}
  local function add(it)
   if not it or seen[it.id or it.name] then return end
   seen[it.id or it.name]=true choices[#choices+1]=it
  end
  local opts=current.options and current.options[k]
  if opts then
   for j,r in ipairs(opts) do
    local item={id=r[1],name=r[2],source=r[3],delta=r[4],web=true,top=j==1}
    if j==1 and base[k] then item.two=base[k].two item.enchant=base[k].enchant end
    choices[#choices+1]=item seen[item.id]=true
   end
  end
  add(base[k]) add(player[k]) add(selected[k])
  if not current.options then
  for _,spec in ipairs(S.bisLists[config.class]) do
   for _,r in ipairs(spec.items) do
    local j=r[1]
    if j==k or (j>=11 and j<=14 and math.floor((j-11)/2)==math.floor((k-11)/2)) then
     add(index(spec,r))
     if r[6]~="" then add({name=r[6],id=S.bisIDs[r[6]],source="Legendaria".." • "..LL(spec.title)}) end
    end
   end
  end
  end
  T.walk(0,4,function(a)
   if accepts(k,kind(a.itemID)) then
    local name=call(C.GetItemInfo or GetItemInfo,a.itemID)
    if name then add({name=name,id=a.itemID,source="En tus bolsas",two=kind(a.itemID)=="INVTYPE_2HWEAPON"}) end
   end
  end)
  caption:SetText(slots[k].."   •   "..#choices.." "..LL("opciones")..(#choices>7 and "   •   "..LL("Rueda") or ""))
  list() menu:Show() menu:Raise()
 end
 index=function(spec,r)
  local two=false
  if r[1]==15 then
   two=true
   for _,other in ipairs(spec.items) do if other[1]==16 then two=false end end
  end
  return {id=r[7] or S.bisIDs[r[2]],name=r[2],two=two,enchant=r[5],source=LL(spec.title).." • "..r[3]..(r[4]~="" and " • "..r[4] or "")}
 end
 local enchantMenu=CreateFrame("Frame",nil,f,"BackdropTemplate")
 enchantMenu:SetSize(380,164) enchantMenu:SetPoint("CENTER") enchantMenu:SetFrameLevel(f:GetFrameLevel()+14)
 enchantMenu:EnableMouse(true) enchantMenu:SetBackdrop({bgFile=S.white,edgeFile=S.white,edgeSize=1})
 enchantMenu:SetBackdropColor(.07,.08,.09,1) enchantMenu:SetBackdropBorderColor(.49,.37,.24,1) enchantMenu:Hide()
 local enchTitle=text(enchantMenu,12,9,320,"",15,true)
 local enchStatus=text(enchantMenu,12,38,355,"",12)
 local enchEdit=CreateFrame("EditBox",nil,enchantMenu,"InputBoxTemplate")
 enchEdit:SetSize(348,24) enchEdit:SetPoint("TOPLEFT",16,-62) enchEdit:SetAutoFocus(false)
 local enchSlot
 local function assignEnchant(id,name)
  if not selected[enchSlot] then return end
  local it=copy(selected[enchSlot])
  it.enchantID=id it.enchant=name
  commit(withItem(enchSlot,it))
  enchantMenu:Hide()
 end
 local function saveEnchant()
  local id,name=S.bisEnchantSelection(enchEdit:GetText(),enchSlot,selected[enchSlot],config.class)
  if id==nil then enchStatus:SetText(name) return end
  assignEnchant(id,name)
 end
 button(enchantMenu,12,98,113,LL("Recomendado"),function()
  local recommended=base[enchSlot] and base[enchSlot].enchant
  if not recommended or recommended=="" then enchStatus:SetText(LL("Sin recomendación para esta ranura.")) return end
  local id,name=S.bisEnchantSelection(recommended,enchSlot,selected[enchSlot],config.class)
  if id==nil then enchStatus:SetText(name) enchEdit:SetText(recommended) return end
  assignEnchant(id,name)
 end)
 button(enchantMenu,133,98,105,LL("Quitar"),function() assignEnchant(0,LL("Sin encantamiento")) end)
 button(enchantMenu,246,98,120,LL("Aplicar"),saveEnchant)
 button(enchantMenu,338,7,28,"X",function() enchantMenu:Hide() end)
 text(enchantMenu,12,135,355,LL("Nombre exacto o ID de efecto de WoWSims"),12)
 enchEdit:SetScript("OnEnterPressed",saveEnchant)
 enchEdit:SetScript("OnEscapePressed",function() enchantMenu:Hide() end)
 enchantMenu:SetScript("OnHide",function() enchEdit:ClearFocus() end)
 local function showEnchant(k)
  if not selected[k] or not S.bisCanEnchant(selected[k],k,config.class) then return end
  menu:Hide() GameTooltip:Hide()
  enchSlot=k
  local name,id=S.bisEnchantInfo(selected[k],k,config.class)
  enchTitle:SetText(LL("Encantamiento").." · "..slots[k])
  enchStatus:SetText(name~="" and name or LL("Sin encantamiento seleccionado"))
  enchEdit:SetText(id and id>0 and tostring(id) or "")
  enchantMenu:Show() enchantMenu:Raise()
 end
 local function worn()
  player=S.bisEquippedPlan(current)
 end
 for i,pos in ipairs(positions) do
  local right=i>7 and i<=14
  local bottom=i>14
  local x=bottom and (56+(i-15)*210) or (right and 531 or 9)
  local y=bottom and 362 or 7+((i-1)%7)*49
  local b=CreateFrame("Button",nil,f)
  gear[pos]=b
  b:SetSize(187,46) b:SetPoint("TOPLEFT",x,-y)
  rect(b,0,0,187,46,.092,.10,.113)
  local ix=right and 144 or 3
  local tx=right and 6 or 49
  b.rim=b:CreateTexture(nil,"ARTWORK",nil,-1) b.rim:SetPoint("TOPLEFT",ix,-3) b.rim:SetSize(40,40)
  b.icon=b:CreateTexture(nil,"ARTWORK") b.icon:SetPoint("TOPLEFT",ix+2,-5) b.icon:SetSize(36,36) b.icon:SetTexCoord(.07,.93,.07,.93)
  b.slot=text(b,tx,1,132,"",11) b.name=text(b,tx,15,132,"",12,true)
  b.enchant=text(b,tx,31,132,"",10)
  if right then b.slot:SetJustifyH("RIGHT") b.name:SetJustifyH("RIGHT") b.enchant:SetJustifyH("RIGHT") end
  b:SetHighlightTexture(S.white) b:GetHighlightTexture():SetVertexColor(.35,.91,.85,.12)
  b:SetScript("OnEnter",function(self) if selected[self.k] then tip(self,selected[self.k]) end end)
  b:SetScript("OnLeave",function() GameTooltip:Hide() end)
  b:RegisterForClicks("LeftButtonUp","RightButtonUp")
  b:SetScript("OnClick",function(self,mouse) if mouse=="RightButton" then showEnchant(self.k) else enchantMenu:Hide() open(self.k) end end)
 end
 draw=function()
  for pos,b in pairs(gear) do
   local k=pos==17 and ((selected[18] or (not selected[17] and base[18])) and 18 or 17) or pos
   b.k=k
   local it=selected[k]
   local id=it and it.id
   local icon=id and call(C.GetItemIconByID or GetItemIcon,id)
   local _,_,q,lvl
   if id then _,_,q,lvl=call(C.GetItemInfo or GetItemInfo,it.link or id) end
   qualityStyle(b.rim,b.name,it)
   b.icon:SetTexture(icon or (it and 134400 or "Interface/PaperDoll/UI-PaperDoll-Slot-Buttons"))
   b.icon:SetShown(it~=nil) b.rim:SetShown(it~=nil)
   local best=it and base[k] and it.id==base[k].id
   b.slot:SetText((best and "|cff57dbcb" or "|cffe9bb8a")..slots[k]..(lvl and "  "..lvl or "").."|r")
   b.name:SetText(it and ((it.source=="Equipado" or it.inspected) and (call(C.GetItemInfo or GetItemInfo,it.link or it.id) or it.name) or call(C.GetItemNameByID,it.id) or it.name) or (k==16 and selected[15] and selected[15].two and LL("Dos manos") or LL("Sin pieza")))
   local enc=S.bisEnchantInfo(it,k,config.class)
   b.enchant:SetText(S.bisCanEnchant(it,k,config.class) and enc~="" and "|cff70dc82"..enc.."|r" or "")
  end
  showStats(selected)
 end
 button(f,12,422,143,LL("Restaurar BiS"),function() commit(copy(base)) config.plans[current.slug]=nil end)
 text(f,168,426,550,"|cff57dbcb"..LL("Clic: cambiar pieza   •   Clic derecho: encantamiento").."|r",13)
 local pending=false
 f:SetScript("OnUpdate",function(self) if pending then pending=false worn() draw() if menu:IsShown() then list() end end end)
 T.on("GET_ITEM_INFO_RECEIVED",function(_,id,ok)
  if ok and f:IsVisible() and selected then
   for _,it in pairs(selected) do if it.id==id then pending=true return end end
   for _,it in pairs(player) do if it.id==id then pending=true return end end
   if menu:IsShown() then for _,it in ipairs(choices or {}) do if it.id==id then pending=true return end end end
  end
 end)
 return function(db,spec,visible)
  menu:Hide() enchantMenu:Hide() f:SetShown(visible)
  if not visible then return end
  config=db config.plans=config.plans or {}
  current=spec base={}
  for _,r in ipairs(spec.items) do base[r[1]]=index(spec,r) end
  selected=copy(config.plans[spec.slug] or base)
  -- Refresh metadata by ID while keeping manual choices.
  for k,it in pairs(selected) do
   if it.web then
    local old=it
    it=copy(old) selected[k]=it
    it.web=nil it.delta=nil it.top=nil it.source="Selección guardada"
    for j,r in ipairs(spec.options and spec.options[k] or {}) do
     if r[1]==it.id then
      it.web=true it.top=j==1 it.source=r[3] it.delta=r[4] it.name=r[2]
      break
     end
    end
   end
  end
  first=1 worn() draw()
 end
end
