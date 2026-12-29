from pathlib import Path
import re
for name in ['v1423/RASPUI-Updater.ps1','setup1424.nsi','smoke1424.ps1','TrayTest.ps1']:
 p=Path(name)
 s=p.read_text(encoding='utf-8-sig').replace('1.4.31','1.4.32')
 if name.endswith('.nsi'):
  s=s.replace('El addon requiere Node.js 22 o superior.', 'Node.js va incluido para Windows x64. No necesitas instalarlo por separado.')
  assert 'requiere Node.js' not in s
  s=s.replace('Section "Uninstall"',r'''Section "Uninstall"
 Delete "$INSTDIR\Engine\node.exe"
 Delete "$INSTDIR\Engine\NODE-LICENSE.txt"''')
  assert 'NODE-LICENSE' in s
 elif 'function Find-Node {' in s:
  a=s.index('function Find-Node {')
  b=s.index('function Start-Task',a)
  s=s[:a]+r'''function Find-Node {
 $localExe=Join-Path $PSScriptRoot 'Engine\node.exe'
 if(!(Test-Path -LiteralPath $localExe -PathType Leaf)){throw 'Falta el motor incluido. Reinstala RASPUI Updater.'}
 return $localExe
}
'''+s[b:]
  s=s.replace('Comprueba Node.js (22 o superior).','Reinstala RASPUI Updater si persiste el problema.').replace('Revisa Node.js y la conexión.', 'Revisa la conexión.')
  s='\n'.join(l for l in s.split('\n') if not any(k in l for k in ('$nodeLink','$root.Items.', '$root.Add_SelectionChangeCommitted')))
  s=s.replace('$root=Add-Control ComboBox','$root=Add-Control TextBox').replace("$root.FlatStyle='Flat';","$root.ReadOnly=$true;$root.BorderStyle='FixedSingle';")
  s=s.replace("else{Status 'Hay varias instalaciones. Elige una en la lista.';if($f.Visible){$root.DroppedDown=$true}}","else{Status 'Hay varias instalaciones. Usa Examinar para elegir la carpeta de WoW Forever.'}")
  assert '$root.DroppedDown' not in s and '$root.ReadOnly' in s
  if name=='TrayTest.ps1':
   s=s.replace('$script:initialWindowReady=$true',r'''
if($root -isnot [Windows.Forms.TextBox] -or !$root.ReadOnly -or !$pick.Text.StartsWith('Examinar')){throw 'Folder UI'}
$savePath=$env:Path
try{
 $env:Path="$env:SystemRoot\System32"
 if(Get-Command node.exe -ErrorAction SilentlyContinue){throw 'Node on path'}
 $exe=Find-Node
 if($exe -ne (Join-Path $PSScriptRoot 'Engine\node.exe')){throw 'Engine path'}
 Push-Location $PSScriptRoot
 try{
  & $exe -e "require('./Engine/releases.cjs');require('./Engine/loot.cjs'); console.log(process.version)"
  if($LASTEXITCODE){throw 'Bundled Node failed'}
 }finally{Pop-Location}
}finally{$env:Path=$savePath}
Write-Host 'PASS isolated engine and folder'
$script:initialWindowReady=$true''')
 p.write_text(s,encoding='utf-8-sig' if name.endswith('.ps1') else 'utf8')
