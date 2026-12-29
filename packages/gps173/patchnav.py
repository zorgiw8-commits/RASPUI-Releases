from pathlib import Path
import json
icons=json.loads(Path(__file__).with_name("icons.json").read_text())
assert len(set(icons.values()))==5
assign="".join("$ruiRowIcons['"+k+"']='"+v+"'\n" for k,v in icons.items())
p=Path("v1423/Engine/modules.json")
d=json.loads(p.read_text(encoding="utf-8-sig"))
d["RASPUI_TigerGang"]=d.pop("RASPUI_Wintersaber")
d["RASPUI_GPS"]="GPS"
p.write_text(json.dumps(d),encoding="utf8")
for name in ["setup1424.nsi","smoke1424.ps1","v1423/RASPUI-Updater.ps1","TrayTest.ps1","v1423/Engine/releases.cjs"]:
 p=Path(name)
 s=p.read_text(encoding="utf-8-sig").replace("1.4.33","1.4.36")
 if name.endswith('.cjs'):
  old="const pending=['RASPUI',...selected]"
  assert old in s
  s=s.replace('if(!selected.length)return {};',"""for(const [old,id] of Object.entries(migrations)){
  if(current[old] && addon.pieces[id] && !selected.includes(id))selected.push(id);
 }
 if(!selected.length)return {};""")
  assert 'Object.entries(migrations)' in s
  s=s.replace("if(!pending.length)return {};","if(!pending.length){migrateNames(dest,selected);return {};}")
  s=s.replace("const result=await upd.installArchive(null,dest,report,{selected:apply,archive,remove});","const result=await upd.installArchive(null,dest,report,{selected:apply,archive,remove});\n migrateNames(dest,selected);")
  assert 'migrateNames(dest,selected);' in s
  s+='\n'+Path(__file__).with_name('migrate.cjs').read_text()+'\n'
 if name.endswith('.ps1'):
  s=s.replace('Wintersaber','TigerGang').replace('Winterspring TIGER GANG','Tiger Gang').replace('*Winterspring*','*Tiger Gang*')
  s=s.replace('$script:localVersions[$m.Name]=$v',"""$script:localVersions[$m.Name]=$v
    if($m.Name -eq 'RASPUI_Brujula' -and !$script:localVersions.ContainsKey('RASPUI_GPS')){$script:localVersions['RASPUI_GPS']=$v}
    if($m.Name -eq 'RASPUI_Wintersaber' -and !$script:localVersions.ContainsKey('RASPUI_TigerGang')){$script:localVersions['RASPUI_TigerGang']=$v}""")
 if "$catalog=[ordered]@{" in s:
  s=s.replace("$catalog=[ordered]@{",assign+"$catalog=[ordered]@{").replace(" Rutas='Rutas|"," GPS='GPS|/way X Y Nombre'\n Rutas='Rutas|")
 if name.endswith("Updater.ps1"): assert " GPS='GPS|" in s
 if name.endswith("ps1"):
  s=s.replace("Count -ne 18","Count -ne 19 -or !$script:rows.RASPUI_GPS").replace("Top -ne -140","Top -ne -168")
 p.write_text(s,encoding="utf-8-sig" if name.endswith("ps1") else "utf8")



