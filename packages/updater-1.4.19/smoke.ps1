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
  foreach($button in @($allBtn,$noneBtn,$confirm,$cancel)){Check-Text $button}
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
$script:release=@{pieces=@{};version='2.0.0-beta1'}
foreach($id in $catalog.Keys){$script:release.pieces['RASPUI_'+$id]=@{version='2.0.0-beta1'}}
Read-Versions
Update-Controls
Write-Host 'Checking main form';$f.Show()
if($f.Font.Name -notlike 'Oswald*' -or $autoCheck.GetType().Name -ne 'RaspuSwitch'){throw 'Font or switch fallback'}
if($homeBtn.ForeColor.Name -ne $accent.Name -or $accent.G -ne 219 -or $gold.R -ne 255){throw 'Colors'}
function Check-Text($b){
 $bmp=[Drawing.Bitmap]::new($b.Width,$b.Height)
 $b.DrawToBitmap($bmp,[Drawing.Rectangle]::new(0,0,$b.Width,$b.Height))
 $l=$b.Width;$r=0;$t=$b.Height;$d=0;$peak=0
 for($y=2;$y -lt $b.Height-2;$y++){
  for($x=2;$x -lt $b.Width-2;$x++){
   $g=$bmp.GetPixel($x,$y).G
   if($g -gt $peak){$peak=$g}
   if($g -gt 85){
    $l=[Math]::Min($l,$x);$r=[Math]::Max($r,$x);$t=[Math]::Min($t,$y);$d=[Math]::Max($d,$y)
   }
  }
 }
 $bmp.Dispose()
 Write-Host $b.Text $b.Enabled $l $r $t $d $peak
 if($peak -lt 135 -or [Math]::Abs($l+$r+1-$b.Width) -gt 3 -or [Math]::Abs($t+$d+1-$b.Height) -gt 3){throw "Alignment or contrast $($b.Text)"}
}
if($f.ClientSize.Width -ne 408 -or $f.ClientSize.Height -ne 600){throw 'Mail dimensions'}
function Check-Nav {
 $previous=$null
 foreach($b in @($homeBtn,$settingsBtn,$lootButton,$checkNow)){
  if(!$b.Visible -or $b.Height -ne 25 -or $b.Font.Name -notlike 'Oswald*' -or $b.Font.Size -ne 13 -or $b.TextAlign -ne 'MiddleCenter'){throw "Mail button: $($b.Text)"}
  if($previous -and ($b.Left-$previous.Right) -ne 5){throw 'Button spacing'}
  if($b.Right -gt $f.ClientSize.Width){throw 'Header overflow'}
  Check-Text $b
  $previous=$b
 }
}
Check-Nav
Check-Text $installNow;Check-Text $pick;$pick.Enabled=$false;Check-Text $pick;$pick.Enabled=$true
Render $f 'home'
Select-RaspuPage 1
if(!$autoCheck.Visible -or $root.Visible){throw 'Page visibility'}
Check-Nav
Check-Text $syncNow;Check-Text $wowTbcButton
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
