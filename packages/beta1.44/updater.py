from pathlib import Path
import json
p=Path("v1423/Engine/modules.json")
d=json.loads(p.read_text(encoding="utf-8-sig"))
assert d["RASPUI_Rutas"]=="Rutas"
d["RASPUI_Gather"]="Gather"
p.write_text(json.dumps(d),encoding="utf8")
for name in ["setup1424.nsi","smoke1424.ps1","v1423/RASPUI-Updater.ps1"]:
 p=Path(name)
 s=p.read_text(encoding="utf-8-sig")
 assert "1.4.27" in s
 s=s.replace("1.4.27","1.4.28")
 if "Updater.ps1" in name:
  assert " Rutas='Rutas|" in s
  s=s.replace("$catalog=[ordered]@{","$ruiRowIcons['Gather']=$ruiRowIcons['Rutas']\n$catalog=[ordered]@{").replace(" Rutas='Rutas|"," Gather='Gather|Pruebas · Comparte con la hermandad por defecto'\n Rutas='Rutas|")
 if name.startswith("smoke"):
  s=s.replace("Count -ne 15","Count -ne 16 -or !$script:rows.RASPUI_Gather").replace("Top -ne -56","Top -ne -84")
 p.write_text(s,encoding="utf-8-sig" if name.endswith("ps1") else "utf8")
