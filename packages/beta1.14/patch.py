from pathlib import Path
def edit(path,a,b):
 p=Path(path);s=p.read_text();assert s.count(a)==1,a;p.write_text(s.replace(a,b))
for path in ['RASPUI/RASPUI.toc','RASPUI/Hub.lua','RASPUI_Debuffs/RASPUI_Debuffs.toc']:
 edit(path,'1.12' if 'Debuffs' in path else '1.13','1.14')
edit('RASPUI/Edit.lua','{[only]="High Chief Winterfall"}','{[only]=hud[only] or names[only] or (only=="RASPUIChiefAlert" and "High Chief Winterfall" or only)}')
edit('RASPUI/Edit.lua','function S.edit(only,done)','''function S.editDebuffBar(key,done)
 if key=="RUITarget" or key=="RUIPersonal" or key=="RaspuRaidDebuffsMarkers" then
  return S.edit(key,done)
 end
end
function S.edit(only,done)''')
d='RASPUI_Debuffs/Debuffs/'
o=d+'Options.lua'
edit(o,'local function build()', '''function R.moveWithGrid(key,page)
 if InCombatLockdown() or (page~=3 and R.locked()) then
  print("Raspu • Espera a salir de combate para mover la barra.")
  return
 end
 if not Suite.editDebuffBar then
  print("Raspu • Actualiza RASPUI a la beta 1.14 y recarga la interfaz.")
  return
 end
 if page==3 then R.layoutMarkers() else R.apply() end
 local frame=_G[key]
 if not frame or not frame:GetCenter() then return end
 panel:Hide()
 local function done()
  if not InCombatLockdown() then R.openOptions(page) end
 end
 if not Suite.editDebuffBar(key,done) then done() end
end
local function build()''')
edit(o,'on and "Terminar prueba" or "Probar y mover"','on and "Finalizar" or "Probar"')
edit(o,'button(18,436,138,"Probar y mover",function() R.preview(not R.edit) end)','''button(18,436,78,"Probar",function() R.preview(not R.edit) end)
 button(101,436,78,"Mover",function() R.moveWithGrid("RUITarget",1) end)''')
edit(o,'161,436,137','184,436,114')
p=d+'Personal.lua'
edit(p,'local test=button(18,410,146,"",function() editing=not editing draw() end)','''local test=button(18,410,78,"",function() editing=not editing draw() end)
 button(101,410,78,"Mover",function() R.moveWithGrid("RUIPersonal",2) end)''')
edit(p,'171,410,138','184,410,125')
edit(p,'editing and "Finalizar prueba" or "Probar y mover"','editing and "Finalizar" or "Probar"')
edit(p,'Arrastra los iconos de prueba. Puedes apartar esta ventana por el título.','Pulsa Mover para colocar la barra en la rejilla.')
def drop(path,a,b):
 s=Path(path).read_text();edit(path,s[s.index(a):s.index(b,s.index(a))],'')
drop(p,' preview:SetMovable','end\nfunction R.personalTarget')
c=d+'Core.lua'
drop(c,'bar:SetMovable','function R.position')
edit(c,'bar:EnableMouse(R.edit or false)','bar:EnableMouse(false)')
m=d+'Markers.lua'
drop(m,'local function save()','local function build()')
drop(m,' handle=CreateFrame','end\nfunction R.layoutMarkers')
edit(m,'cfg,bar,handle,events','cfg,bar,events')
drop(m,' for _,f in ipairs({bar,handle})',' bar.div:SetShown')
edit(m,' bar.div:SetShown',' bar:SetSize(x-g,s)\n R.placeBar("RaspuRaidDebuffsMarkers",bar,cfg,"CENTER")\n bar.div:SetShown')
drop(m,'  if ev=="PLAYER_REGEN_DISABLED"','elseif ev=="PLAYER_REGEN_ENABLED"')
edit(m,'elseif ev=="PLAYER_REGEN_ENABLED"','  if ev=="PLAYER_REGEN_ENABLED"')
drop(m,'  if handle then handle:Hide()','  apply()')
drop(m,' local move=button',' button(176,310')
edit(m,' button(176,310',' button(22,310,145,"Mover",function() R.moveWithGrid("RaspuRaidDebuffsMarkers",3) end)\n button(176,310')
drop(m,'  move:SetText','  note:SetText')
edit(m,'La posición se guarda al soltar la barra.','Pulsa Guardar en la rejilla para conservar la posición.')
drop(m,' f:SetScript("OnHide",function() if handle',' f:Hide()')
