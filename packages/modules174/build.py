from pathlib import Path
import re, subprocess, zipfile

ROOT=Path('.')
RELEASES={'RASPUI':73,'RASPUI_GPS':73,'RASPUI_Vuelos':70,'RASPUI_Gather':68,'RASPUI_Crusader':50}

def check_replace(s,old,new):
    assert s.count(old)==1, (old,s.count(old))
    return s.replace(old,new,1)

def read(p): return p.read_text(encoding='utf-8-sig')
def write(p,s): p.write_text(s,encoding='utf-8')

def gate(key):
    return ('-- Respect the RASPUI module switch; older cores and standalone installs remain compatible.\n'
            'local ruiCore=RASPUIShared\n'
            'if ruiCore and ruiCore.live and ruiCore.live.'+key+'==false then return end\n')

def patch_core(root):
    p=root/'Hub.lua'; s=read(p)
    marker='for _,v in ipairs(more) do entries[#entries+1]'
    assert s.count(marker)==1
    s=s.replace(marker,'''more[#more+1]={"GPS","GPS","Flecha, coordenadas y destino","","INV_Misc_Spyglass_01"}
more[#more+1]={"Vuelos","Vuelos","Tiempo de vuelo y próxima parada","","Ability_Hunter_Pet_WindSerpent"}
more[#more+1]={"Gather","Gather","Registro de recolección y sincronización","","INV_Misc_Herb_19"}
more[#more+1]={"Crusader","Crusader","Alertas y cronómetro de Scarlet Spellbinder","","INV_Enchant_EssenceEternalLarge"}
''' + marker,1)
    # The catalog has grown: size the same two-column layout for the full list.
    s=check_replace(s,'home=S.window("RASPUIHome","",830,624)','local extra=math.max(0,math.ceil(#entries/2)-8)*63\n home=S.window("RASPUIHome","",830,624+extra)')
    s=check_replace(s,'text(home,16,581,454,"")','text(home,16,581+extra,454,"")')
    s=check_replace(s,'button(home,641,578,173,','button(home,641,578+extra,173,')
    s=check_replace(s,'button(home,493,578,138,','button(home,493,578+extra,138,')
    # Use the actual installed core metadata rather than a stale baked-in build number.
    s=check_replace(s,'local L=S.L','local L=S.L\nlocal meta=C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata\nlocal version=(meta and meta(addon,"Version")) or "2.0.0-beta1.74"\nversion=version:gsub("%-beta"," Beta ")')
    s,n=re.subn(r'\.\."   ·   2\.0\.0 Beta 1\.\d+"','.."   ·   "..version',s); assert n==1
    # The row can show the status of an automatic module without a separate options panel.
    s=check_replace(s,'home:Hide() fn("")','if v[1]=="Vuelos" then status:SetText(L("Vuelos se muestra automáticamente durante el vuelo.")) return end\n  home:Hide() fn("")')
    # Vuelos is automatic, so supply a no-op handler solely for the shared row check.
    write(p,s)
    p=root/'Init.lua';s=read(p)
    s=check_replace(s,'"TigerGang","Alterac","Rutas"','"TigerGang","Alterac","Rutas","GPS","Vuelos","Gather","Crusader"')
    marker='  -- Newly installed published modules start enabled'
    assert marker in s
    s=s.replace(marker,'''  -- Preserve the former Tiger Gang preference in the current character and profiles.
  local function migrateActive(a)
   if a and a.TigerGang==nil and a.Wintersaber~=nil then a.TigerGang=a.Wintersaber end
   if a then a.Wintersaber=nil end
  end
  migrateActive(d.active)
  for _,profile in pairs(d.profiles) do migrateActive(profile.active) end
''' + marker,1)
    write(p,s)
    p=root/'Languages/enUS.lua';s=read(p)
    assert s.rstrip().endswith('})')
    idx=s.rfind('})')
    s=s[:idx]+''' ["Flecha, coordenadas y destino"]="Arrow, coordinates and destination",
 ["Tiempo de vuelo y próxima parada"]="Flight time and next stop",
 ["Registro de recolección y sincronización"]="Gathering records and synchronization",
 ["Alertas y cronómetro de Scarlet Spellbinder"]="Scarlet Spellbinder alerts and timer",
 ["Vuelos se muestra automáticamente durante el vuelo."]="Flight timer appears automatically in flight.",
 ["Coordenadas (X Y)"]="Coordinates (X Y)",
 ["Nombre del destino (opcional)"]="Destination name (optional)",
 ["Ir al destino"]="Navigate",
 ["Borrar destino"]="Clear destination",
 ["Coordenadas no válidas o mapa no disponible."]="Invalid coordinates or unavailable map.",
''' + s[idx:];write(p,s)

def patch_gps(root):
    p=root/'GPS.lua';s=read(p)
    s=gate('GPS')+s
    s=check_replace(s,'if msg=="clear" or msg=="borrar" then clear() return end','if msg=="clear" or msg=="borrar" then clear() return true end')
    s=check_replace(s,'if owns() then track.SetSuperTrackedUserWaypoint(true) end\nend','if owns() then track.SetSuperTrackedUserWaypoint(true) end\n return true\nend')
    s+='''
-- The core module row opens this waypoint form; slash commands remain available.
if ruiCore then
 local window,coords,destination,status
 function ruiCore.openGPS()
  local S=ruiCore
  if not window then
   local L,W=S.L,S.widgets
   window=S.window("RUIGPSOptions","GPS",360,228)
   W.text(window,18,63,324,L("Coordenadas (X Y)"),14)
   coords=S.field(window,18,85,324,"",function() end)
   W.text(window,18,116,324,L("Nombre del destino (opcional)"),14)
   destination=S.field(window,18,138,324,"",function() end)
   status=W.text(window,18,169,324,"",12)
   W.button(window,18,190,154,L("Ir al destino"),function()
    local ok,result=pcall(set,coords:GetText().." "..destination:GetText())
    if ok and result then window:Hide() else status:SetText(L("Coordenadas no válidas o mapa no disponible.")) end
   end)
   W.button(window,188,190,154,L("Borrar destino"),function() clear();window:Hide() end)
  end
  status:SetText("")
  window:Show()
 end
end
'''
    write(p,s)

def patch_vuelos(root):
    p=root/'Vuelos.lua';write(p,gate('Vuelos')+read(p)+'\nif ruiCore then ruiCore.openVuelos=function() end end\n')
    p=root/'RASPUI_Vuelos.toc';s=read(p)
    if '## OptionalDeps:' not in s:s=s.replace('## Title:', '## OptionalDeps: RASPUI\n## Title:',1)
    write(p,s)

def patch_gather(root):
    # Stop listeners, reporting and guild traffic when the module is disabled in core.
    for p in root.glob('*.lua'):
        write(p,gate('Gather')+read(p))
    p=root/'Informe.lua';s=read(p)
    assert 'SlashCmdList.RASPUINFORME' in s
    s+='\nif ruiCore then ruiCore.openGather=SlashCmdList.RASPUINFORME end\n'
    write(p,s)

def patch_crusader(root):
    p=root/'Crusader.lua';s=gate('Crusader')+read(p)
    marker=' Settings.RegisterAddOnCategory(category)'
    assert marker in s
    s=check_replace(s,marker,marker+'\n if ruiCore then ruiCore.openCrusader=function() Settings.OpenToCategory(category:GetID()) end end')
    s=check_replace(s,'elseif InterfaceOptions_AddCategory then InterfaceOptions_AddCategory(panel) end','elseif InterfaceOptions_AddCategory then\n InterfaceOptions_AddCategory(panel)\n if ruiCore then ruiCore.openCrusader=function() InterfaceOptionsFrame_OpenToCategory(panel) end end\nend')
    write(p,s)

PATCHES={'RASPUI':patch_core,'RASPUI_GPS':patch_gps,'RASPUI_Vuelos':patch_vuelos,'RASPUI_Gather':patch_gather,'RASPUI_Crusader':patch_crusader}

def main():
    for module,version in RELEASES.items():
        tag='addon-v2.0.0-beta1.'+str(version)
        subprocess.run(['gh','release','download',tag,'-p',module+'.zip','-D','prior'],check=True)
        with zipfile.ZipFile('prior/'+module+'.zip') as z:
            for i in z.namelist():
                assert i.startswith(module+'/') and '..' not in i.split('/'),i
            z.extractall()
        root=ROOT/module
        toc=root/(module+'.toc')
        s=read(toc);s=check_replace(s,'## Version: 2.0.0-beta1.'+str(version),'## Version: 2.0.0-beta1.74');write(toc,s)
        PATCHES[module](root)
        for p in root.rglob('*.lua'):
            subprocess.run(['luac5.1','-p','-'],input=read(p).encode(),check=True)
        with zipfile.ZipFile(module+'.zip','w',zipfile.ZIP_DEFLATED) as z:
            for p in root.rglob('*'):
                if p.is_file(): z.write(p,p.as_posix())
        with zipfile.ZipFile(module+'.zip') as z: assert z.testzip() is None
        print('PASS package',module,flush=True)

if __name__=='__main__':main()
