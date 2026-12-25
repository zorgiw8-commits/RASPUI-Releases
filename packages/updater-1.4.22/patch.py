from pathlib import Path
src=Path('packages/updater-1.4.21/RASPUI-Updater.ps1')
s=src.read_text(encoding="utf-8-sig").replace("1.4.21","1.4.22")
def replace(a,b,n=1):
 global s
 assert s.count(a)==n,a
 s=s.replace(a,b)
replace("function Poll-Task {", r"""function Get-UpdatedAddons($before,$after){
 foreach($name in ($after.Keys | Sort-Object)){
  if(!$before.ContainsKey($name)){continue}
  $oldKey=VersionKey $before[$name]
  $newKey=VersionKey $after[$name]
  if(!$oldKey -or !$newKey -or $newKey -le $oldKey){continue}
  $short=$name -replace '^RASPUI_',''
  $label=if($catalog.Contains($short)){($catalog[$short] -split '[|]')[0]}else{$short}
  $label+' · '+(Short-Ver $after[$name])
 }
}
function Show-AddonUpdates($before,$after){
 $items=@(Get-UpdatedAddons $before $after)
 if(!$items.Count){return}
 $title=if($items.Count -eq 1){'RASPUI · Addon actualizado'}else{'RASPUI · '+$items.Count+' addons actualizados'}
 $body=($items | Select-Object -First 3) -join "`r`n"
 if($items.Count -gt 3){$body+="`r`nY "+($items.Count-3)+' más'}
 Write-Activity ($title+' · '+($items -join ', '))
 try{$tray.ShowBalloonTip(8000,$title,$body,[Windows.Forms.ToolTipIcon]::Info)}
 catch{Write-Activity ('No se pudo mostrar el aviso de Windows. '+$_.Exception.Message)}
}
function Poll-Task {""")
replace('$node=Find-Node\n  $dir=Join-Path', '$node=Find-Node\n  $before=$script:localVersions.Clone()\n  $dir=Join-Path')
replace('scheduled=$scheduled;remote=$extra.remote}', 'scheduled=$scheduled;remote=$extra.remote;before=$before;root=$c.root}')
replace("     if(!$f.Visible){try{$tray.ShowBalloonTip(7000,'RASPUI · Módulos',$resultMessage,[Windows.Forms.ToolTipIcon]::Info)}catch{}}\n",'',2)
replace('  Persist\n  Status $resultMessage',"""  if(($j.action -eq 'modules' -or ($j.action -eq 'check' -and !$r.autoError -and $j.autoModules)) -and $j.root -eq $root.Text.Trim()){
   Show-AddonUpdates $j.before $script:localVersions
  }
  Persist
  Status $resultMessage""")
replace('before=$before;root=$c.root}', 'before=$before;root=$c.root;autoModules=$request.autoModules}')
Path('v1422/RASPUI-Updater.ps1').write_text(s,encoding='utf-8-sig')
