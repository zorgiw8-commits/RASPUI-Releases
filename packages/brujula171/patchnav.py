from pathlib import Path
import json
p=Path("v1423/Engine/modules.json")
d=json.loads(p.read_text(encoding="utf-8-sig"))
d["RASPUI_Brujula"]="Brújula"
p.write_text(json.dumps(d),encoding="utf8")
for name in ["setup1424.nsi","smoke1424.ps1","v1423/RASPUI-Updater.ps1","TrayTest.ps1","v1423/Engine/releases.cjs"]:
 p=Path(name)
 s=p.read_text(encoding="utf-8-sig").replace("1.4.33","1.4.34")
 if "$catalog=[ordered]@{" in s:
  s=s.replace("$catalog=[ordered]@{","$ruiRowIcons['Brujula']=$ruiRowIcons['Rutas']\n$catalog=[ordered]@{").replace(" Rutas='Rutas|"," Brujula='Brújula|/way X Y Nombre'\n Rutas='Rutas|")
 if name.endswith("Updater.ps1"): assert " Brujula='Brújula|" in s
 if name.endswith("ps1"):
  s=s.replace("Count -ne 18","Count -ne 19 -or !$script:rows.RASPUI_Brujula").replace("Top -ne -140","Top -ne -168")
 p.write_text(s,encoding="utf-8-sig" if name.endswith("ps1") else "utf8")

