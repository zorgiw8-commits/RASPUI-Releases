from pathlib import Path
import json,shutil,sys
def edit(p, pairs):
 p=Path(p)
 s=p.read_text(encoding="utf-8-sig")
 for a,b in pairs:
  assert a in s,a
  s=s.replace(a,b)
 p.write_text(s,encoding="utf-8-sig" if p.suffix=='.ps1' else "utf-8")
if 'updater' in sys.argv:
 p=Path("v1423/Engine/modules.json")
 d=json.loads(p.read_text(encoding="utf-8-sig"))
 assert 'RASPUI_Alterac' in d
 d['RASPUI_Mining']='RaspuMining'
 p.write_text(json.dumps(d),encoding='utf-8')
 edit('v1423/RASPUI-Updater.ps1',[('1.4.23','1.4.24'),('$catalog=[ordered]@{',"""$ruiRowIcons['Mining']='iVBORw0KGgoAAAANSUhEUgAAADgAAAA4CAIAAAAn5KxJAAABbUlEQVR4nO3ZvQ3CMBAF4IMlGADR01FQpWcTioyAGIJN6JGYgAXYhcJSFOXHfr57F4PwqxF8eb44Blab3UF+IevSADQVyk6FslOh7FQoO3zo7XGnv6eIrMBHqOLjz80p3zMbFBpSkJsHDdEtrlGsgYphENVcJTRkSa4JGrLMJBC2p3Nz4t7gk6Hto7nW3HUgLL1FgF8e/8nkNAb8RruA1YIX5ngoOT5b5GXg9XhBX9etwFYk7sc8xIqU6gINdXY5PtvkICatfOhAKSL7y1vMuwEZOqcMiVvjpTKhY+U46l5p0Ellv05jONAspa5UAlTR5Zw1MqZWqHrFFz2Pes9lP3qoXZlVqhLK6tL3PMpdca9j3pJz2Q9he7IrkVLzoPFHuSWddW4rzYD6KUPivaJQb2UyEBQ5FlESKTX9LbTUbT5IotEvUUoc+j1KiUPHplJKSS59X1ZQKchdH3xlleL62xM3f/yHmFMqlJ0KZecDsECIW96masEAAAAASUVORK5CYII='
$catalog=[ordered]@{"""),(" BiS='Equipo BiS|"," Mining='RaspuMining|Torio rico, rutas y tiempos en Darkwhisper'\n BiS='Equipo BiS|")])
 shutil.copy('packages/updater-1.4.23/setup1423.nsi','setup1424.nsi')
 edit('setup1424.nsi',[('1.4.23','1.4.24')])
 shutil.copy('packages/updater-1.4.23/smoke.ps1','smoke1424.ps1')
 edit('smoke1424.ps1',[('1.4.23','1.4.24'),('Count -ne 14','Count -ne 15'),('Top -ne -28','Top -ne -56'),('!$script:rows.RASPUI_Alterac','!$script:rows.RASPUI_Alterac -or !$script:rows.RASPUI_Mining')])
else:
 edit('RASPUI/Init.lua',[('"Wintersaber","Alterac"','"Wintersaber","Alterac","Mining"')])
 edit('RASPUI/Hub.lua',[('1.23','1.25'),(' {"BiS",',' {"Mining","RaspuMining","Torio rico en Darkwhisper","",nil,"RUIMining","Trade_Mining"},\n {"BiS",')])
 edit('RASPUI/RASPUI.toc',[('beta1.23','beta1.25')])
 shutil.copytree(Path(__file__).parent.parent/'beta1.24'/'RASPUI_Mining','RASPUI_Mining')

 edit('RASPUI_Mining/RASPUI_Mining.toc',[('beta1.24','beta1.25')])
 edit('RASPUI_Mining/Route.lua',[('if #a<3','if not g.learn or #a<3')])
 edit('RASPUI_Mining/Mining.lua',[('490,286','490,322'),('Tiempos estimados según tus recogidas.','Ciclo inicial estimado de 3 min 10 s.'),(' hud=CreateFrame',""" local mode
 local function label()
  mode.caption:SetText(db[1].learn and "Ciclo adaptativo" or "Ciclo fijo · 3:10")
 end
 mode=W.button(win,17,276,150,"",function()
  local enabled=not db[1].learn
  for i=1,3 do db[i].learn=enabled end
  label()
  refresh()
 end)
 label()
 W.text(win,178,280,300,"Pulsa para alternar fijo y adaptativo",13)
 hud=CreateFrame""")])
