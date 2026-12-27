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
 d['RASPUI_Rutas']='RaspuRutas'
 p.write_text(json.dumps(d),encoding='utf-8')
 edit('v1423/RASPUI-Updater.ps1',[('1.4.23','1.4.26'),('$catalog=[ordered]@{',"""$ruiRowIcons['Rutas']='iVBORw0KGgoAAAANSUhEUgAAADgAAAA4CAIAAAAn5KxJAAABbUlEQVR4nO3ZvQ3CMBAF4IMlGADR01FQpWcTioyAGIJN6JGYgAXYhcJSFOXHfr57F4PwqxF8eb44Blab3UF+IevSADQVyk6FslOh7FQoO3zo7XGnv6eIrMBHqOLjz80p3zMbFBpSkJsHDdEtrlGsgYphENVcJTRkSa4JGrLMJBC2p3Nz4t7gk6Hto7nW3HUgLL1FgF8e/8nkNAb8RruA1YIX5ngoOT5b5GXg9XhBX9etwFYk7sc8xIqU6gINdXY5PtvkICatfOhAKSL7y1vMuwEZOqcMiVvjpTKhY+U46l5p0Ellv05jONAspa5UAlTR5Zw1MqZWqHrFFz2Pes9lP3qoXZlVqhLK6tL3PMpdca9j3pJz2Q9he7IrkVLzoPFHuSWddW4rzYD6KUPivaJQb2UyEBQ5FlESKTX9LbTUbT5IotEvUUoc+j1KiUPHplJKSS59X1ZQKchdH3xlleL62xM3f/yHmFMqlJ0KZecDsECIW96masEAAAAASUVORK5CYII='
$catalog=[ordered]@{"""),(" BiS='Equipo BiS|"," Rutas='RaspuRutas|Minería y Herboristería'\n BiS='Equipo BiS|")])
 shutil.copy('packages/updater-1.4.23/setup1423.nsi','setup1424.nsi')
 edit('setup1424.nsi',[('1.4.23','1.4.26')])
 shutil.copy('packages/updater-1.4.23/smoke.ps1','smoke1424.ps1')
 edit('smoke1424.ps1',[('1.4.23','1.4.26'),('Count -ne 14','Count -ne 15'),('Top -ne -28','Top -ne -56'),('!$script:rows.RASPUI_Alterac','!$script:rows.RASPUI_Alterac -or !$script:rows.RASPUI_Rutas')])
 engine=Path('v1423/Engine/releases.cjs')
 with engine.open('a',encoding='utf8') as f:f.write(Path('packages/beta1.36/migrate.cjs').read_text())
