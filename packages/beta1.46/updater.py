from pathlib import Path
import json
p=Path("v1423/Engine/modules.json")
d=json.loads(p.read_text(encoding="utf-8-sig"))
assert d["RASPUI_Rutas"]=="Rutas"
d["RASPUI_Crusader"]="RaspuCrusader"
p.write_text(json.dumps(d),encoding="utf8")
for name in ["setup1424.nsi","smoke1424.ps1","v1423/RASPUI-Updater.ps1"]:
 p=Path(name)
 s=p.read_text(encoding="utf-8-sig")
 assert "1.4.28" in s
 s=s.replace("1.4.28","1.4.29")
 if "Updater.ps1" in name:
  assert " Rutas='Rutas|" in s
  s=s.replace("$catalog=[ordered]@{","$ruiRowIcons['Crusader']=$ruiRowIcons['Rutas']\n$catalog=[ordered]@{").replace(" Rutas='Rutas|"," Crusader='RaspuCrusader|Alerta de Scarlet Spellbinder'\n Rutas='Rutas|")
 if name.startswith("smoke"):
  s=s.replace("Count -ne 16","Count -ne 17 -or !$script:rows.RASPUI_Crusader").replace("Top -ne -84","Top -ne -112")
 p.write_text(s,encoding="utf-8-sig" if name.endswith("ps1") else "utf8")
