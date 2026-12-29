from pathlib import Path
import json
p=Path("v1423/Engine/modules.json")
d=json.loads(p.read_text(encoding="utf-8-sig"))
d["RASPUI_Vuelos"]="Vuelos"
p.write_text(json.dumps(d),encoding="utf8")
for name in ["setup1424.nsi","smoke1424.ps1","v1423/RASPUI-Updater.ps1","TrayTest.ps1","v1423/Engine/releases.cjs"]:
 p=Path(name)
 s=p.read_text(encoding="utf-8-sig").replace("1.4.32","1.4.33")
 if "$catalog=[ordered]@{" in s:
  s=s.replace("$catalog=[ordered]@{","$ruiRowIcons['Vuelos']=$ruiRowIcons['Rutas']\n$catalog=[ordered]@{").replace(" Rutas='Rutas|"," Vuelos='Vuelos|Tiempo de vuelo y parada anticipada'\n Rutas='Rutas|")
 if name.endswith("Updater.ps1"): assert " Vuelos='Vuelos|" in s
 if name.endswith("ps1"):
  s=s.replace("Count -ne 17","Count -ne 18 -or !$script:rows.RASPUI_Vuelos").replace("Top -ne -112","Top -ne -140")
 p.write_text(s,encoding="utf-8-sig" if name.endswith("ps1") else "utf8")