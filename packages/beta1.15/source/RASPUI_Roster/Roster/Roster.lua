local LL=RASPUIShared.L or function(key) return key end
if not RASPUIShared.enabled("Roster") then return end
local addon = ...
local S = _G.RASPUIShared
if S.legacy.Roster then return end
local ui=S.widgets
local colors={WARRIOR={.78,.61,.43},DRUID={1,.49,.04},PRIEST={1,1,1},ROGUE={1,.96,.41},PALADIN={.96,.55,.73},SHAMAN={0,.44,.87},MAGE={.41,.8,.94},WARLOCK={.58,.51,.79},HUNTER={.67,.83,.45}}
local roles={TANK='T',HEALER='+',DAMAGER='D'}
local f=CreateFrame('Frame','RaspuRosterFrame',UIParent,'BackdropTemplate'); f:SetSize(1190,570); f:SetPoint('CENTER'); f:SetFrameStrata('DIALOG'); f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag('LeftButton'); f:SetScript('OnDragStart',f.StartMoving); f:SetScript('OnDragStop',f.StopMovingOrSizing); f:SetClampedToScreen(true)
f:SetBackdrop({bgFile=S.white,edgeFile=S.white,edgeSize=1})
f:SetBackdropColor(.056,.061,.071,1)
f:SetBackdropBorderColor(.49,.37,.24,1)
f:Hide()
table.insert(UISpecialFrames,"RaspuRosterFrame")
local readableFont=S.font
local function label(parent,value,x,y)
 local t=ui.text(parent,x,-y,260,value,13)
 t:SetTextColor(.91,.73,.54)
 return t
end
ui.rect(f,1,1,1188,62,.091,.099,.111)
ui.rect(f,1,63,1188,1,.42,.33,.23)
ui.rect(f,1,63,285,2,.29,.76,.71)
ui.rect(f,1,66,286,465,.082,.086,.096)
ui.text(f,16,6,350,"|cff57dbcbRASPUI|r    "..LL("Raid Roster").."",21,true)
ui.button(f,935,12,182,"<  "..LL("Panel principal"),function() S.home() end)
ui.button(f,1142,12,30,"X",function() f:Hide() end)
local status=label(f,'',16,-36); status:SetWidth(700); local slots={}; local headings={}; local modeButton; local db; local dragging; local refresh; local refreshGuild; local guildRows={}; local guildMembers={}; local offset=0; local search; local guildStatus
local function button(parent,title,x,y,w,fn)
 local b=ui.button(parent,x,-y,w,title,fn)
 b.SetText=function(self,value) self.caption:SetText(value) end
 return b
end
local edit=CreateFrame('Frame',nil,f,'BackdropTemplate'); edit:SetSize(330,210); edit:SetPoint('CENTER'); edit:SetFrameLevel(f:GetFrameLevel()+20); edit:SetBackdrop({bgFile=S.white,edgeFile=S.white,edgeSize=1}); edit:SetBackdropColor(.06,.07,.09,1); edit:EnableMouse(true); edit:Hide()
local et=label(edit,LL("Editar jugador"),12,-12); local selected; local erole; local eclass
local function field(title,y) label(edit,title,12,y); local e=CreateFrame('EditBox',nil,edit,'InputBoxTemplate'); e:SetSize(190,24); e:SetPoint('TOPLEFT',125,y+5); e:SetAutoFocus(false); return e end
local en=field(LL("Nombre"),-42); local ei=field(LL("ilvl (manual)"),-72); local es=field(LL("Spec"),-102)
local rb=button(edit,LL("Rol"),12,-132,145,function(self) erole=({TANK='HEALER',HEALER='DAMAGER',DAMAGER='TANK',UNKNOWN='TANK'})[erole]; self:SetText((type(_G[erole])=="string" and _G[erole]) or erole) end)
local classes={'WARRIOR','DRUID','PRIEST','ROGUE','PALADIN','SHAMAN','MAGE','WARLOCK','HUNTER'}
local cb=button(edit,LL("Clase"),168,-132,145,function(self) for i,v in ipairs(classes) do if v==eclass then eclass=classes[i%#classes+1]; break end end; self:SetText((LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[eclass]) or eclass) end)
local function openEdit(i) selected=i; local p=db.slots[i] or {name='',class='WARRIOR',role='DAMAGER'}; en:SetText(p.name); ei:SetText(p.ilvl and tostring(p.ilvl) or ''); es:SetText(p.spec or ''); erole=p.role or 'UNKNOWN'; eclass=p.class; rb:SetText((type(_G[erole])=="string" and _G[erole]) or erole); cb:SetText((LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[eclass]) or eclass); edit:Show() end
button(edit,LL("Guardar"),12,-169,95,function() local n=en:GetText():match('^%s*(.-)%s*$'); if n=='' or n:find('[|%c]') then return end
 for i,p in pairs(db.slots) do
  if i~=selected and p.name:lower()==n:lower() then print("RASPUI • "..LL("Ese jugador ya está asignado.")) return end
 end
  local raw=ei:GetText(); local il=tonumber(raw); if raw~='' and (not il or il<0) then print('RASPUI • '..LL("ilvl no válido")); return end; db.slots[selected]={name=n,class=eclass,role=erole,ilvl=il,spec=es:GetText()}; edit:Hide(); refresh() end)
button(edit,LL("Quitar"),116,-169,90,function() db.slots[selected]=nil; edit:Hide(); refresh() end)
button(edit,LL("Cancelar"),215,-169,100,function() edit:Hide() end)
local ghost=f:CreateFontString(nil,'OVERLAY','GameFontHighlightLarge'); ghost:Hide()
local function cursor() local x,y=GetCursorPosition(); local s=UIParent:GetEffectiveScale(); return x/s,y/s end
f:SetScript('OnUpdate',function() if dragging then local x,y=cursor(); ghost:ClearAllPoints(); ghost:SetPoint('CENTER',UIParent,'BOTTOMLEFT',x,y+18) end end)
local function drop()
 local source=dragging
 dragging=nil
 ghost:Hide()
 if not source or not db or not f:IsShown() then return end
 local px,py=GetCursorPosition()
 local scale=f:GetEffectiveScale()
 local left,bottom,width,height=f:GetRect()
 if type(source)=='number' and left and bottom and height and scale and scale>0 then
  local x,y=px/scale-left, bottom+height-py/scale
  if x>=12 and x<=280 and y>=72 and y<=500 then db.slots[source]=nil; refresh(); return end
 end
 for i,buttonFrame in ipairs(slots) do
  if buttonFrame:IsVisible() then
   local scale=buttonFrame:GetEffectiveScale()
   local left,bottom,width,height=buttonFrame:GetRect()
   if left and bottom and width and height and scale and scale>0 then
    local x,y=px/scale,py/scale
    if x>=left and x<=left+width and y>=bottom and y<=bottom+height then
     local old,player
     if type(source)=='number' then old=source; player=db.slots[old]
     elseif type(source)=='table' then
      player=source
      for j=1,50 do if db.slots[j] and db.slots[j].name==source.name then old=j; player=db.slots[j]; break end end
     end
     if player then
      if old then
       if old~=i then db.slots[old],db.slots[i]=db.slots[i],player end
      elseif not db.slots[i] then db.slots[i]=player
      else
       local free
       for j=41,50 do if not db.slots[j] then free=j; break end end
       if free then db.slots[free]=db.slots[i]; db.slots[i]=player
       else print('RASPUI • '..LL("no hay espacio en reservas; mueve primero al jugador.")) end
      end
     end
     break
    end
   end
  end
 end
 refresh()
end
f:SetScript('OnHide',function() dragging=nil; ghost:Hide(); edit:Hide(); if search then search:ClearFocus() end end)
for i=1,50 do local group=math.floor((i-1)/5); local r=(i-1)%5; local x,y
if i<=40 then x=300+(group%4)*220; y=-91-r*34-math.floor(group/4)*195 else x=300+((i-41)%5)*174; y=-481-math.floor((i-41)/5)*30 end
local b=CreateFrame('Button',nil,f); b:SetSize(i<=40 and 210 or 168,i<=40 and 32 or 28); b:SetPoint('TOPLEFT',x,y); b:RegisterForClicks('LeftButtonUp','RightButtonUp'); b:RegisterForDrag('LeftButton'); b.bg=b:CreateTexture(nil,'BACKGROUND'); b.bg:SetAllPoints(); b.name=label(b,'',7,-5); b.name:SetFont(readableFont,13,''); b.name:SetWidth(i<=40 and 196 or 154); if i>40 then b.name:SetFont(readableFont,11,''); end; b.name:SetJustifyH('LEFT'); b.info=label(b,'',7,-18); b.info:SetFont(readableFont,i<=40 and 12 or 10,''); b.info:SetWidth(i<=40 and 196 or 154); b.info:SetJustifyH('LEFT'); b:SetScript('OnDragStart',function() if db.slots[i] and not edit:IsShown() then dragging=i; ghost:SetText(db.slots[i].name); ghost:Show() end end); b:SetScript('OnDragStop',drop); b:SetScript('OnClick',function(_,key) if key=='RightButton' or not db.slots[i] then openEdit(i) end end); slots[i]=b end
local rename=CreateFrame('EditBox',nil,f,'InputBoxTemplate'); rename:SetSize(200,24); rename:SetAutoFocus(false); rename:Hide()
local editingGroup
local function finishRename(save)
 if save and editingGroup then local v=rename:GetText():match('^%s*(.-)%s*$'); db.groupNames[editingGroup]=v~='' and v or nil end
 rename:ClearFocus(); rename:Hide(); editingGroup=nil; refresh()
end
rename:SetScript('OnEnterPressed',function() finishRename(true) end)
rename:SetScript('OnEscapePressed',function() finishRename(false) end)
for g=1,8 do
 local h=CreateFrame('Button',nil,f); h:SetSize(210,19); h:SetPoint('TOPLEFT',300+((g-1)%4)*220,-72-math.floor((g-1)/4)*195)
 h.text=label(h,LL("GRUPO").." "..g,0,-2); h.text:SetWidth(210); h.text:SetJustifyH('LEFT'); headings[g]=h
 h:SetScript('OnDoubleClick',function() editingGroup=g; rename:ClearAllPoints(); rename:SetPoint('TOPLEFT',h,'TOPLEFT',4,3); rename:SetFrameLevel(h:GetFrameLevel()+5); rename:SetText(db.groupNames[g] or LL("GRUPO").." "..g); rename:Show(); rename:SetFocus(); rename:HighlightText() end)
end
modeButton=button(f,LL("40 jugadores"),760,-12,150,function() if edit:IsShown() then return end; if db.capacity==40 then for i=21,40 do if db.slots[i] then print('RASPUI • '..LL("vacía los grupos 5-8 antes de cambiar a 20.")); return end end; db.capacity=20 else db.capacity=40 end; refresh() end)
label(f,'RESERVAS',300,-463)
label(f,LL("Arrastra al grupo · Clic derecho para editar"),16,-540)
label(f,LL("Doble clic para renombrar el grupo"),300,-545)
local function tint(b,c)
 if not rawget(b,"stripe") then
  b.stripe=b:CreateTexture(nil,"ARTWORK")
  b.stripe:SetPoint("TOPLEFT") b.stripe:SetPoint("BOTTOMLEFT") b.stripe:SetWidth(3)
  b:SetHighlightTexture(S.white)
  b:GetHighlightTexture():SetVertexColor(.35,.91,.85,.1)
 end
 b.bg:SetColorTexture(.12,.13,.15,1)
 b.stripe:SetColorTexture(c[1],c[2],c[3],1)
 b.name:SetTextColor(c[1],math.max(.60,c[2]),c[3],1)
 b.info:SetTextColor(.77,.8,.82,1)
end
refresh=function()
 local perRow=db.capacity==20 and 2 or 4
 local pitch=880/perRow
 local counts={TANK=0,HEALER=0,DAMAGER=0}
 local n,reserves=0,0
 for g,h in ipairs(headings) do
  h:SetShown(g<=db.capacity/5)
  h:ClearAllPoints()
  h:SetPoint("TOPLEFT",300+((g-1)%perRow)*pitch,-72-math.floor((g-1)/perRow)*195)
  h:SetWidth(pitch-10) h.text:SetWidth(pitch-10)
  h.text:SetText(db.groupNames[g] or LL("GRUPO").." "..g)
 end
 modeButton:SetText(db.capacity.." "..LL("jugadores"))
 for i,b in ipairs(slots) do
  local p=db.slots[i]
  b:SetShown(i<=db.capacity or i>40)
  if i<=40 then
   b:ClearAllPoints()
   b:SetPoint("TOPLEFT",headings[math.ceil(i/5)],"BOTTOMLEFT",0,-((i-1)%5)*34)
   b:SetWidth(pitch-10)
   b.name:SetWidth(pitch-24) b.info:SetWidth(pitch-24)
  end
  if p then
   tint(b,colors[p.class] or {.65,.67,.7})
   b.name:SetText((roles[p.role] or "?").."  "..p.name)
   b.info:SetText("ilvl "..(p.ilvl or "—").."   "..(p.spec or ""))
   if i<=db.capacity then
    n=n+1
    local role=p.role or "UNKNOWN"
    counts[role]=(counts[role] or 0)+1
   elseif i>40 then reserves=reserves+1 end
  else
   tint(b,{.27,.28,.31})
   b.name:SetText(" "..LL("+ Hueco libre")) b.name:SetTextColor(.6,.62,.64) b.info:SetText("")
  end
 end
 if refreshGuild then refreshGuild() end
 status:SetText(n.."/"..db.capacity.."     •     "..counts.TANK.." "..LL("tanques").."     "..counts.HEALER.." "..LL("sanadores").."     "..counts.DAMAGER.." DPS     •     "..reserves..LL("/10 reservas"))
end
local function playerKey(name)
 local n,realm=name:match("^(.+)%-(.+)$")
 if n and strlower(realm:gsub("%s",""))==strlower((GetRealmName() or ""):gsub("%s","")) then name=n end
 return strlower(name)
end
local function assigned(name)
 local key=playerKey(name)
 for i=1,50 do
  local p=db.slots[i]
  if p and playerKey(p.name)==key then return i,p end
 end
end
label(f,LL("HERMANDAD · NIVEL 60"),16,-72)
search=CreateFrame("EditBox",nil,f,"InputBoxTemplate")
search:SetSize(250,24) search:SetPoint("TOPLEFT",20,-92) search:SetAutoFocus(false)
guildStatus=label(f,LL("Consultando hermandad..."),16,-122)
local onlyFree=false
local function renderGuild()
 if not db then return end
 local filtered,available,q={},0,strlower(search:GetText())
 for _,p in ipairs(guildMembers) do
  local slot=assigned(p.name)
  if not slot then available=available+1 end
  if (not onlyFree or not slot) and strlower(p.name.." "..(p.rank or "").." "..(p.class or "")):find(q,1,true) then
   filtered[#filtered+1]=p
  end
 end
 offset=math.max(0,math.min(offset,math.max(0,#filtered-10)))
 for i,b in ipairs(guildRows) do
  local p=filtered[offset+i]
  b.player=p
  if p then
   local slot=assigned(p.name)
   local state=not slot and LL("Libre") or slot>40 and LL("Reserva") or LL("Grupo").." "..math.ceil(slot/5)
   tint(b,colors[p.class] or {.6,.6,.6})
   b.name:SetText(p.name)
   b.info:SetText(state.."   ·   "..(p.online and "|cff57dbcb"..LL("En línea").."|r" or LL("Desconectado")).."   ·   "..(p.rank or ""))
   b:Show()
  else b:Hide() end
 end
 guildStatus:SetText(#guildMembers.." "..LL("de nivel 60").."   ·   "..available.." "..LL("libres").."   ·   "..#filtered.." "..LL("visibles"))
end
button(f,LL("Todos"),176,-66,100,function(self)
 onlyFree=not onlyFree offset=0 self:SetText(onlyFree and LL("Solo libres") or LL("Todos")) renderGuild()
end)
refreshGuild=renderGuild
for i=1,10 do local b=CreateFrame('Button',nil,f); b:SetSize(260,34); b:SetPoint('TOPLEFT',16,-145-(i-1)*35); b.bg=b:CreateTexture(nil,'BACKGROUND'); b.bg:SetAllPoints(); b.name=label(b,'',5,-3); b.info=label(b,'',5,-18); b.name:SetWidth(250); b.name:SetJustifyH('LEFT'); b.info:SetFont(readableFont,12,''); b.info:SetWidth(250); b.info:SetJustifyH('LEFT'); b.name:SetTextColor(0,0,0); b.info:SetTextColor(0,0,0); b:RegisterForDrag('LeftButton'); b:SetScript('OnDragStart',function(self) if self.player and not edit:IsShown() then local existing=assigned(self.player.name); dragging=existing or {name=self.player.name,class=self.player.class,role='UNKNOWN'}; ghost:SetText(self.player.name); ghost:Show() end end); b:SetScript('OnDragStop',drop); b:EnableMouseWheel(true); b:SetScript('OnMouseWheel',function(_,d) offset=offset-d*3; renderGuild() end); guildRows[i]=b end
button(f,LL("Anterior"),16,-500,125,function() offset=offset-10; renderGuild() end)
button(f,LL("Siguiente"),150,-500,125,function() offset=offset+10; renderGuild() end)
search:SetScript('OnTextChanged',function() offset=0; renderGuild() end)
local function readGuild()
 if not db then return end
 if not IsInGuild or not IsInGuild() or not GetGuildRosterInfo then guildMembers={}; renderGuild(); guildStatus:SetText(LL("Sin hermandad")); return end
 local members={}; local n=GetNumGuildMembers and (S.tools.call(GetNumGuildMembers,true) or S.tools.call(GetNumGuildMembers)) or 0
 for i=1,n do local name,rank,_,level,class,_,_,_,online,_,file=GetGuildRosterInfo(i); if S.tools.safe(name) and S.tools.safe(level) and name and level==60 then
 local token=file; if not colors[token] then for k,v in pairs(LOCALIZED_CLASS_NAMES_MALE or {}) do if v==class then token=k end end; for k,v in pairs(LOCALIZED_CLASS_NAMES_FEMALE or {}) do if v==class then token=k end end end
 members[#members+1]={name=name,rank=rank,class=token or class,online=online}
 end end
 table.sort(members,function(a,b) return a.name:lower()<b.name:lower() end); guildMembers=members; renderGuild(); if n==0 then guildStatus:SetText(LL("Esperando datos de hermandad...")) end
end
local restoreOffline=false
local function requestGuild()
 if not IsInGuild or not IsInGuild() then readGuild(); return end
 
 if GetGuildRosterShowOffline and SetGuildRosterShowOffline and not GetGuildRosterShowOffline() then
  restoreOffline=pcall(SetGuildRosterShowOffline,true)
 end
 if C_GuildInfo and C_GuildInfo.GuildRoster then C_GuildInfo.GuildRoster() elseif GuildRoster then GuildRoster() end
 readGuild()
end
f:HookScript('OnHide',function()
 if restoreOffline then restoreOffline=false pcall(SetGuildRosterShowOffline,false) end
 rename:Hide() rename:ClearFocus() editingGroup=nil end)
StaticPopupDialogs.RASPUI_NEW_ROSTER={
 text=LL("¿Empezar una plantilla vacía? Se quitarán los jugadores, las reservas y los nombres de grupo actuales."),
 button1=LL("Crear plantilla"),button2=CANCEL or LL("Cancelar"),timeout=0,whileDead=true,hideOnEscape=true,
 OnAccept=function()
  if not db then return end
  db.slots={} db.groupNames={} dragging=nil ghost:Hide() edit:Hide()
  rename:Hide() editingGroup=nil search:SetText("") offset=0
  refresh()
 end
}
local function newRoster()
 if db then StaticPopup_Show("RASPUI_NEW_ROSTER") end
end
button(f,LL("Nueva plantilla"),590,-12,150,newRoster)
local ge=CreateFrame('Frame'); ge:RegisterEvent('GUILD_ROSTER_UPDATE'); ge:SetScript('OnEvent',function() if f:IsShown() then readGuild() end end)
f:SetScript('OnShow',function() f:SetScale(math.min((S.db.scale or 100)/100,(UIParent:GetWidth()-30)/1190,(UIParent:GetHeight()-30)/570)); requestGuild() end)
local ev=CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent",function(self,_,name)
 if name~=addon then return end
 self:UnregisterEvent("ADDON_LOADED")
 if not RASPUIRosterDB then
  RASPUIRosterDB={slots={},capacity=20,layout40=true}
 end
 db=RASPUIRosterDB
 db.slots=db.slots or {}
 if not db.layout40 then
  for i=30,21,-1 do
   if db.slots[i] and not db.slots[i+20] then
    db.slots[i+20]=db.slots[i]
    db.slots[i]=nil
   end
  end
  db.layout40=true
 end
 db.groupNames=db.groupNames or {}
 db.capacity=db.capacity==20 and 20 or 40
 for i=21,40 do if db.slots[i] then db.capacity=40 break end end
 refresh()
end)
function S.openRoster()
 if not db then return end
 if f:IsShown() then f:Hide() return end
 if RASPUIHome then RASPUIHome:Hide() end
 if RASPUITools then RASPUITools:Hide() end
 refresh()
 f:Show()
end
