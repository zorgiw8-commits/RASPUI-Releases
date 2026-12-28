from pathlib import Path
import re
for p in map(Path,['v1423/RASPUI-Updater.ps1','setup1424.nsi','smoke1424.ps1','v1423/Engine/releases.cjs']):
 b=p.read_bytes()
 enc='utf-8-sig' if b.startswith(b'\xef\xbb\xbf') else 'utf8'
 s=b.decode(enc).replace('\r\n','\n').replace('1.4.27','1.4.28')
 if p.name=='RASPUI-Updater.ps1':
  i=s.index('function Find-Node')
  j=s.index('function Start-Task',i)
  assert 'Get-Command node.exe' in s[i:j]
  s=s[:i]+r"""function Find-Node {
 $runtime=Join-Path $PSScriptRoot 'Engine\node.exe'
 if(!(Test-Path -LiteralPath $runtime -PathType Leaf)){throw 'Falta el motor interno. Reinstala RASPUI Updater.'}
 return $runtime
}
"""+s[j:]
  s=s.replace('Comprueba Node.js (22 o superior).','Reinstala RASPUI Updater.').replace('Revisa Node.js y la conexión','Revisa la conexión')
  s=re.sub(r'(?m)^\$nodeLink\.Add_LinkClicked.*$',"$nodeLink.Visible=$false",s)
  s=s.replace('Node.js (requisito)','Motor integrado')
 if p.suffix=='.nsi':
  s=s.replace('El addon requiere Node.js 22 o superior.','El gestor incluye su propio motor.')
  s=s.replace(' !include "removeTiger.nsh"',r''' Delete "$INSTDIR\Engine\node.exe"
 Delete "$INSTDIR\Engine\LICENSE-node.txt"
 !include "removeTiger.nsh"''')
 p.write_bytes(s.encode(enc))
