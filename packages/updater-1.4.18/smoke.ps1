$ErrorActionPreference='Stop'
$src=Get-Content verify/RASPUI-Updater.ps1 -Raw -Encoding UTF8
$src=$src.Substring(0,$src.IndexOf('$tray=New-Object Windows.Forms.NotifyIcon'))
$src=$src.Replace('[Windows.Forms.Application]::EnableVisualStyles()', '[Windows.Forms.Application]::SetUnhandledExceptionMode([Windows.Forms.UnhandledExceptionMode]::ThrowException);[Windows.Forms.Application]::EnableVisualStyles()')
$src=$src.Replace('if($win.ShowDialog($f) -eq ''OK''){',@'
  Write-Host 'Checking modules';$win.Show()
  [Windows.Forms.Application]::DoEvents()
  if($cards.Count -ne 13 -or $cards[1].Left -ne 404 -or $cards[2].Top -ne 63){throw 'Grid layout'}
  if($name.Font.Name -notlike 'Oswald*' -or !$name.Font.Bold -or $name.Font.Size -ne 16 -or $desc.Font.Size -ne 12){throw 'Grid font'}
  $opts.RASPUI_Wintersaber.Checked=$true
  $opts.RASPUI_BiS.Checked=$true
  Start-Sleep -Milliseconds 200
  for($tick=0;$tick -lt 12;$tick++){[Windows.Forms.Application]::DoEvents();Start-Sleep -Milliseconds 20}
  Render $win 'modules'
  Write-Host 'Checking search';$search.Text='winter'
  if(@($cards|Where-Object {$_.Visible}).Count -ne 1 -or !$cards[12].Visible -or $cards[12].Left -ne 0){throw 'Search'}
  if(!$opts.RASPUI_BiS.Checked){throw 'Selection lost'}
  $win.Hide()
  $script:tested=$true
  if($false){
'@)
$src+=@'
function Render($view,$nameOfPage){
 Write-Host $nameOfPage; $bmp=[Drawing.Bitmap]::new($view.Width,$view.Height)
 $view.DrawToBitmap($bmp,[Drawing.Rectangle]::new(0,0,$view.Width,$view.Height))
 $bmp.Save((Join-Path $PWD ($nameOfPage+'.png')),[Drawing.Imaging.ImageFormat]::Png)
 $bmp.Dispose()
}
$dir=Join-Path $env:TEMP 'TestGame\Interface\AddOns'
[void](New-Item -ItemType Directory -Force $dir)
$root.Text=$dir
$script:release=@{pieces=@{};version='2.0.0-alpha8.20'}
foreach($id in $catalog.Keys){$script:release.pieces['RASPUI_'+$id]=@{version='2.0.0-alpha8.20'}}
Read-Versions
Update-Controls
Write-Host 'Checking main form';$f.Show()
if($f.Font.Name -notlike 'Oswald*' -or $autoCheck.GetType().Name -ne 'RaspuSwitch'){throw 'Font or switch fallback'}
if($homeBtn.ForeColor.Name -ne $accent.Name -or $accent.G -ne 219 -or $gold.R -ne 233){throw 'Colors'}
function Check-Nav {
 $previous=$null
 foreach($b in @($homeBtn,$settingsBtn,$lootButton,$checkNow)){
  if(!$b.Visible -or $b.Height -ne 25 -or $b.Font.Name -notlike 'Oswald*' -or $b.Font.Size -ne 13 -or $b.TextAlign -ne 'MiddleCenter'){throw "Mail button: $($b.Text)"}
  if($previous -and ($b.Left-$previous.Right) -ne 5){throw 'Button spacing'}
  if($b.Right -gt $f.ClientSize.Width){throw 'Header overflow'}
  $previous=$b
 }
}
Check-Nav
Render $f 'home'
Select-RaspuPage 1
if(!$autoCheck.Visible -or $root.Visible){throw 'Page visibility'}
Check-Nav
Render $f 'settings'
Select-RaspuPage 0
Choose-Modules
if(!$script:tested){throw 'No grid test'}
$f.Dispose()
'@
Set-Content verify/Smoke.ps1 $src -Encoding UTF8
Write-Host 'Running Windows checks'
& ./verify/Smoke.ps1
Write-Host 'Finished Windows checks'
