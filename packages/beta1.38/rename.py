from pathlib import Path
import json, re, sys
def edit(path, transform):
 p=Path(path);s=p.read_text(encoding="utf-8-sig");out=transform(s);assert out!=s,p
 p.write_text(out,encoding="utf-8-sig" if p.suffix==".ps1" else "utf-8")
def replace(a,b):
 def change(s):
  assert a in s,a
  return s.replace(a,b)
 return change
if sys.argv[1]=="addon":
 root=Path(sys.argv[2])
 module=root/"RASPUI_Rutas"
 # Word boundaries preserve the SavedVariables identifier, not just its contents.
 for name in ("Routes.lua","Interface.lua","Core.lua","Bridge.lua","Herbs.lua","RASPUI_Rutas.toc"):
  edit(module/name,lambda s:re.sub(r"RaspuRutas\b","Rutas",s))
 edit(module/"RASPUI_Rutas.toc",replace("2.0.0-beta1.37","2.0.0-beta1.38"))
 assert "RaspuRutasHerbsDB" in (module/"Herbs.lua").read_text()
 assert "RaspuRutasHerbsDB" in (module/"RASPUI_Rutas.toc").read_text()
 if (root/"RASPUI").exists():
  edit(root/"RASPUI/Hub.lua",replace('"RaspuRutas"','"Rutas"'))
  edit(root/"RASPUI/RASPUI.toc",replace("2.0.0-beta1.36","2.0.0-beta1.38"))
  p=root/"RASPUI/Hub.lua";p.write_text(p.read_text().replace("Beta 1.36","Beta 1.38"))
elif sys.argv[1]=="updater":
 p=Path("v1423/Engine/modules.json");d=json.loads(p.read_text(encoding="utf-8-sig"));assert d["RASPUI_Rutas"]=="RaspuRutas";d["RASPUI_Rutas"]="Rutas";p.write_text(json.dumps(d),encoding="utf-8")
 edit("v1423/RASPUI-Updater.ps1",lambda s:replace("1.4.26","1.4.27")(replace(" Rutas='RaspuRutas|"," Rutas='Rutas|")(s)))
 for n in ("setup1424.nsi","smoke1424.ps1"):
  edit(n,replace("1.4.26","1.4.27"))
else:
 raise ValueError(sys.argv)
