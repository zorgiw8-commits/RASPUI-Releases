$ErrorActionPreference='Stop'
$src=Get-Content verify/RASPUI-Updater.ps1 -Raw -Encoding UTF8
$src=$src.Substring(0,$src.IndexOf('$tray=New-Object Windows.Forms.NotifyIcon'))
$src=$src.Replace('[Windows.Forms.Application]::EnableVisualStyles()', '[Windows.Forms.Application]::SetUnhandledExceptionMode([Windows.Forms.UnhandledExceptionMode]::ThrowException);[Windows.Forms.Application]::EnableVisualStyles()')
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
if($script:rows.Count -ne 14 -or !$grid.Visible -or $managerBtn.Visible){throw 'Initial state'}
$script:localVersions['RASPUI_Mail']='2.0.0-beta1'
$script:localVersions['RASPUI_Farm']='2.0.0-beta1'
$script:release.pieces.RASPUI_Mail.version='v2.0.0-beta1.9'
Refresh-Rows
if(!$script:rows.RASPUI_Mail.arrow.Visible -or $script:rows.RASPUI_Farm.arrow.Visible -or $managerBtn.Visible){throw 'Update indicators'}
if(!$script:rows.RASPUI_Mail.box.Checked -or $script:rows.RASPUI_Mail.new.Text -ne 'Beta 1.9'){throw 'Versions'}
$script:program=@{version='1.4.23'}
Refresh-Rows
if(!$managerBtn.Visible){throw 'Updater notification'}
foreach($row in $script:rows.Values){if($row.box.Parent.Bottom -gt $bodyPanel.Height -or $row.box.Right -gt $bodyPanel.Width){throw 'Overflow'}}
foreach($row in $script:rows.Values){
 $pics=@($row.box.Parent.Controls | Where-Object {$_ -is [Windows.Forms.PictureBox]})
 if($pics.Count -ne 1 -or !$pics[0].Visible -or $pics[0].Image.Width -ne 48 -or $pics[0].Image.Height -ne 48){throw 'Module icon'}
}
if($verFooter.Text -ne 'Updater 1.4.23'){throw 'Version'}
$prior=@{RASPUI='2.0.0-beta1.10';RASPUI_Wintersaber='2.0.0-beta1.9';RASPUI_Farm='1.0.1'}
$after=@{RASPUI='2.0.0-beta1.11';RASPUI_Wintersaber='2.0.0-beta1.11';RASPUI_Farm='1.0.0';RASPUI_Mail='2.0.0-beta1.9'}
$changed=@(Get-UpdatedAddons $prior $after)
if($changed.Count -ne 2 -or $changed -notcontains 'Winterspring TIGER GANG · Beta 1.11'){throw "Grouping: $changed"}
if(@(Get-UpdatedAddons $after $after).Count){throw 'Duplicate'}
$tray=[pscustomobject]@{calls=0;body='';heading=''}
$tray | Add-Member ScriptMethod ShowBalloonTip {param($ms,$heading,$body,$icon) $this.calls++;$this.body=$body;$this.heading=$heading}
Show-AddonUpdates $prior $after
Show-AddonUpdates $after $after
if($tray.calls -ne 1 -or $tray.body -notlike '*Winterspring*'){throw 'Grouped notification'}
Show-AddonUpdates $prior @{RASPUI_Farm='1.0.2'}
if($tray.calls -ne 2 -or $tray.body -ne 'Farmeo · 1.0.2'){throw 'Single notification'}
if(!$moduleRail.Visible -or !$script:rows.RASPUI_Alterac){throw 'Missing Alterac'}
$moduleRail.MoveRows(0)
Render $f 'home'
$moduleRail.MoveRows(999)
if($bodyPanel.Bottom -ne $viewport.Height -or $bodyPanel.Top -ne -28){throw 'Last row clipped'}
Render $f 'scroll'
$moduleRail.MoveRows(0)
$settingsBtn.PerformClick()
if(!$autoCheck.Visible -or $grid.Visible){throw 'Settings'}
Render $f 'settings'
$settingsBtn.PerformClick()
if(!$grid.Visible -or !$root.Visible){throw 'Home'}
$f.Dispose()
'@
Set-Content verify/Smoke.ps1 $src -Encoding UTF8
& ./verify/Smoke.ps1
