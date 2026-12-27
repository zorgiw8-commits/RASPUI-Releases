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
 edit('v1423/RASPUI-Updater.ps1',[('1.4.23','1.4.24'),('$catalog=[ordered]@{',"""$ruiRowIcons['Mining']='iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAIAAADYYG7QAAABWklEQVR4nO3Yuw3CMBQF0BeWYABET0eRKn02SZEREEOwCT1SJmABdqGwFFn+vq+DUG6NyMl9dmLojucr/FIOWwPC7KBadlAtOqDH66nyPQDQFbY94zLTMMo8RZBLY1Yd5MIbCkOGBYFgoZBYBJCLNYsMcrGbIHPbT8Mo31DJiJ5DVBOmV+bIGFdaU74NnSe14vh0GlqDrKpwA8ov136ZMR8ruDVB7/sJ0KZcTI4fGFOuJDWQq2dNv8zVlZ406YACDQBcbh9g7T4FUE7jUjbFJUlBsSYOqScRKKnx62GEDyJp8CUxQYxucqZgGXFA7EmZnIcs1o0fGkiuqZZEAGl1o3Me0p2U9PhhvW78MLe9XJMrqQ4qv6okWU3+o6gCstMEJhTIWpNMFoR5jaskKCn9q6PltgqSaGhDDcSgbTUQg+Jrt9RAcmS+oLEGcrvMOdprQP23vTx/+se5Yr5KBohLCL1vaAAAAABJRU5ErkJggg=='
$catalog=[ordered]@{"""),(" BiS='Equipo BiS|"," Mining='RaspuMining|Torio rico, rutas y tiempos en Darkwhisper'\n BiS='Equipo BiS|")])
 shutil.copy('packages/updater-1.4.23/setup1423.nsi','setup1424.nsi')
 edit('setup1424.nsi',[('1.4.23','1.4.24')])
 shutil.copy('packages/updater-1.4.23/smoke.ps1','smoke1424.ps1')
 edit('smoke1424.ps1',[('1.4.23','1.4.24'),('Count -ne 14','Count -ne 15'),('Top -ne -28','Top -ne -56'),('!$script:rows.RASPUI_Alterac','!$script:rows.RASPUI_Alterac -or !$script:rows.RASPUI_Mining')])
else:
 edit('RASPUI/Init.lua',[('"Wintersaber","Alterac"','"Wintersaber","Alterac","Mining"')])
 edit('RASPUI/Hub.lua',[('1.23','1.24'),(' {"BiS",',' {"Mining","RaspuMining","Torio rico en Darkwhisper","",nil,"RUIMining","Trade_Mining"},\n {"BiS",')])
 edit('RASPUI/RASPUI.toc',[('beta1.23','beta1.24')])
 shutil.copytree(Path(__file__).parent/'RASPUI_Mining','RASPUI_Mining')
