from pathlib import Path
import json
icons=json.loads(Path(__file__).with_name("icons.json").read_text())
assert len(set(icons.values()))==5
assign="".join("$ruiRowIcons['"+k+"']='"+v+"'\n" for k,v in icons.items())
p=Path("v1423/Engine/modules.json")
d=json.loads(p.read_text(encoding="utf-8-sig"))
d["RASPUI_Brujula"]="GPS"
p.write_text(json.dumps(d),encoding="utf8")
for name in ["setup1424.nsi","smoke1424.ps1","v1423/RASPUI-Updater.ps1","TrayTest.ps1","v1423/Engine/releases.cjs"]:
 p=Path(name)
 s=p.read_text(encoding="utf-8-sig").replace("1.4.33","1.4.35")
 if "$catalog=[ordered]@{" in s:
  s=s.replace("$catalog=[ordered]@{",assign+"$catalog=[ordered]@{").replace(" Rutas='Rutas|"," Brujula='GPS|/way X Y Nombre'\n Rutas='Rutas|")
 if name.endswith("Updater.ps1"): assert " Brujula='GPS|" in s
 if name.endswith("ps1"):
  s=s.replace("Count -ne 18","Count -ne 19 -or !$script:rows.RASPUI_Brujula").replace("Top -ne -140","Top -ne -168")
 p.write_text(s,encoding="utf-8-sig" if name.endswith("ps1") else "utf8")


