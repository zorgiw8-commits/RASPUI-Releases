local LL=RASPUIShared.L or function(key) return key end
if not RASPUIShared.enabled("Debuffs") then return end
local packageName = ...
local Suite = _G.RASPUIShared
local L=Suite.L or function(key) return key end
if Suite.legacy.Debuffs then return end
local R=Suite.Debuffs
local names={ROGUE="Pícaro",WARRIOR="Guerrero",PALADIN="Paladín",DRUID="Druida",HUNTER="Cazador",MAGE="Mago",WARLOCK="Brujo",PRIEST="Sacerdote",SHAMAN="Chamán"}
local list,examples={},{}
local cfg,group,anchor,live,preview,active,editing
local function position(f)
 R.placeBar("RUIPersonal",f,cfg,"TOPLEFT")
end
function R.initPersonal()
 local _,key=UnitClass("player")
 group=(LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[key]) or names[key] or key
 local d=R.db
 d.personal=d.personal or {}
 d.personal[key]=d.personal[key] or {enabled=true,off={},x=-410,y=-105}
 cfg=d.personal[key]
 cfg.off=cfg.off or {}
 if cfg.missing==nil then cfg.missing=true end
 if cfg.allOwn==nil then cfg.allOwn=false end
 list={}
 local assigned={}
 for _,g in ipairs(R.personalCatalog[key] or {}) do
  local info,id
  local ids={}
  for _,spellID in ipairs(g[2]) do
   local spell=C_Spell.GetSpellInfo(spellID)
   if spell and not assigned[spellID] then
    assigned[spellID]=true
    ids[#ids+1]=spellID
    if not id then id,info=spellID,spell end
   end
  end
  if id then
   -- Keep previous choices even where the representative rank has changed.
   if not cfg.catalog17 then
    for _,rank in ipairs(ids) do if cfg.off[rank] then cfg.off[id]=true end end
   end
   list[#list+1]={id=id,ids=ids,name=info.name,icon=info.iconID}
  end
 end
 cfg.extra=cfg.extra or {}
 for _,id in ipairs(cfg.extra) do
  local info=C_Spell.GetSpellInfo(id)
  if info and not assigned[id] then
   assigned[id]=true
   list[#list+1]={id=id,ids={id},name=info.name,icon=info.iconID}
  end
 end
 cfg.catalog17=true
 table.sort(list,function(a,b) return a.name<b.name end)
 anchor=CreateFrame("Frame","RUIPersonal",UIParent) R.personalCfg=cfg R.personalList=list
 anchor:SetClampedToScreen(true)
 preview=CreateFrame("Frame",nil,UIParent)
 preview:Hide()
 preview:SetScript("OnUpdate",function()
  if not editing then return end
  local now=GetTime()
  for _,f in ipairs(examples) do if f.ends then R.previewTick(f,now) end end
 end)
end
function R.personalTarget(changed)
 if not anchor then return end
 if R.locked() then editing=false preview:Hide() end
 if changed and active then live:UpdateAllAuras() end
 local show=active and not editing and UnitExists("target")
 if show then
  local attack=UnitCanAttack("player","target")
  if not (issecretvalue and issecretvalue(attack)) then show=attack end
 end
 anchor:SetAlpha(show and 1 or 0)
end
function R.personalApply(w,h)
 local d=R.db
 local selected,n={},0
 for _,a in ipairs(list) do
  if not cfg.off[a.id] then
   n=n+1
   selected[n]=a
   if editing then
    local f=examples[n]
    if not f then
     f=CreateFrame("Frame",nil,preview)
     examples[n]=f R.decorate(f) f.cd:Hide()
    end
    R.layout(f,w,h)
    f.tex:SetTexture(a.icon)
    f.tex:SetDesaturated(d.gray)
    f.tex:SetVertexColor(1,1,1)
    f.ends=GetTime()+((n*7+13)%30)+1
    f.stack:SetText(d.stacks and n==1 and "3" or "")
    R.previewTick(f,GetTime())
    local x,y=R.coords(n,d)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT",preview,"TOPLEFT",x*(w+d.gx),-y*(h+d.gy))
    f:Show()
   end
  end
 end
 for i=n+1,#examples do examples[i].ends=nil examples[i]:Hide() end
 local cols,rows=math.min(d.wrap,math.max(n,1)),math.max(1,math.ceil(n/d.wrap))
 if d.vertical then cols,rows=rows,cols end
 anchor:SetSize(cols*(w+d.gx)-d.gx,rows*(h+d.gy)-d.gy)
 preview:SetSize(anchor:GetWidth(),anchor:GetHeight())
 position(anchor) position(preview)
 preview:SetShown(editing and n>0 or false)
 live=R.personalNative(anchor,selected,cfg)
 active=live~=nil
end
function R.personalPanel(p,make,rect,label,input)
 local f=CreateFrame("Frame",nil,p)
 f:Hide() f:SetAllPoints() f:SetFrameLevel(p:GetFrameLevel()+20)
 f:EnableMouse(true)
 rect(f,0,0,710,520,.056,.061,.071)
 local function button(x,y,w,s,fn) return make(x,y,w,s,fn,f) end
 local rows,page,draw={},1
 local status=label(f,18,59,"")
 label(f,345,57,L("Barra activa"))
 local toggle=R.switch(f,445,55,function() return cfg.enabled end,function() cfg.enabled=not cfg.enabled draw() end)
 button(490,51,95,L("Todos"),function() cfg.off={} draw() end)
 button(592,51,96,L("Ninguno"),function() for _,a in ipairs(list) do cfg.off[a.id]=true end draw() end)
 for i=1,20 do
  local b=button(18+math.floor((i-1)/10)*340,89+(i-1)%10*31,330,"",function(self)
   if not self.item then return end
   local id=self.item.id
   cfg.off[id]=not cfg.off[id] or nil
   draw()
  end)
  b.icon=b:CreateTexture(nil,"ARTWORK")
  b.icon:SetSize(21,21) b.icon:SetPoint("LEFT",5,0)
  b.mark=R.switch(b,295,5,function() return b.item and not cfg.off[b.item.id] end)
  b.title=label(b,31,5,"")
  b.title:SetWidth(200) b.title:SetJustifyH("LEFT") b.title:SetWordWrap(false)
  b.id=label(b,237,6,"","GameFontHighlightSmall")
  b:SetScript("OnEnter",function(self)
   if not self.item or not GameTooltip then return end
   GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
   GameTooltip:SetText(self.item.name)
   GameTooltip:AddLine("IDs: "..table.concat(self.item.ids,", "),1,1,1,true)
   GameTooltip:Show()
  end)
  b:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  rows[i]=b
 end
 R.dragRows(rows,function(b) return b.item and b.item.id end,function(a,b) if R.reorderAura(2,a,b) then draw() end end)
 local test=button(18,410,78,"",function() editing=not editing draw() end)
 button(101,410,78,L("Mover"),function() R.moveWithGrid("RUIPersonal",2) end)
 button(184,410,125,L("Recentrar"),function()
  local target=_G.RUITarget
  local x,y=R.db.x,R.db.y
  if target and target:GetLeft() and target:GetTop() then
   x=target:GetLeft()*target:GetScale()-UIParent:GetWidth()/2
   y=target:GetTop()*target:GetScale()-UIParent:GetHeight()/2
  end
  R.setBarOrigin("RUIPersonal",anchor,x,y+R.db.size+16)
  draw()
 end)
 local pages=1
 button(580,410,50,"<",function() page=math.max(1,page-1) draw() end)
 button(638,410,50,">",function() page=math.min(pages,page+1) draw() end)
 local pg=label(f,500,416,"")
 local box=input(420,445,100,f)
 local function add()
  local id=tonumber(box:GetText())
  if not id or id<1 or id~=math.floor(id) or id>2147483647 then return end
  for _,a in ipairs(list) do for _,v in ipairs(a.ids) do if v==id then return end end end
  local info=C_Spell.GetSpellInfo(id)
  if not info then return end
  cfg.extra[#cfg.extra+1]=id
  list[#list+1]={id=id,ids={id},name=info.name,icon=info.iconID}
  page=math.ceil(#list/20)
  box:SetText("") box:ClearFocus() draw()
 end
 button(526,445,162,L("Añadir ID personal"),add)
 box:SetScript("OnEnterPressed",add)
 label(f,18,448,L("Ver ausentes"))
 local mode=R.switch(f,117,445,function() return cfg.missing end,function() cfg.missing=not cfg.missing cfg.allOwn=false draw() end)
 label(f,165,448,L("Todos mis efectos"))
 local all=R.switch(f,285,445,function() return cfg.allOwn end,function() cfg.allOwn=not cfg.allOwn draw() end)
 button(550,477,138,L("Restaurar orden"),function() R.restoreOrder(2) draw() end)
 local note=label(f,18,478,"","GameFontHighlightSmall")
 note:SetWidth(520) note:SetWordWrap(true)
 
 draw=function()
  pages=math.max(1,math.ceil(#list/20))
  page=math.min(page,pages)
  pg:SetText(page.."/"..pages)
  local n=0
  for _,a in ipairs(list) do if not cfg.off[a.id] then n=n+1 end end
  if R.locked() or n==0 then editing=false end
  status:SetText("|cff58d6cd"..group.."|r    "..n.." / "..#list.." "..LL("seleccionados"))
  toggle:draw()
  test:SetText(editing and L("Finalizar") or L("Probar"))
  mode:draw() all:draw()
  note:SetText(R.locked() and LL("Cambios pendientes hasta que WoW permita actualizar las auras.") or editing and LL("Pulsa Mover para colocar la barra en la rejilla.") or LL("Arrastra para ordenar. El orden manual usa posiciones fijas."))
  for i,b in ipairs(rows) do
   local a=list[(page-1)*20+i]
   b.item=a b:SetShown(a~=nil)
   if a then
    b.mark:draw()
    b.icon:SetTexture(a.icon) b.icon:SetDesaturated(cfg.off[a.id] or false)
    b.title:SetText(a.name) b.id:SetText(tostring(a.id))
   end
  end
  R.apply()
 end
 R.refreshPersonalOptions=draw
 f:EnableMouseWheel(true)
 f:SetScript("OnMouseWheel",function(_,d) page=math.max(1,math.min(pages,page-d)) draw() end)
 for _,b in ipairs(rows) do b:EnableMouseWheel(true) b:SetScript("OnMouseWheel",function(_,d) page=math.max(1,math.min(pages,page-d)) draw() end) end
 f:SetScript("OnHide",function() box:ClearFocus() editing=false preview:Hide() R.personalTarget(false) end)
 return function() R.preview(false) f:Show() draw() end,f
end
