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
if($script:rows.Count -ne 13 -or !$grid.Visible -or $managerBtn.Visible){throw 'Initial state'}
$script:localVersions['RASPUI_Mail']='2.0.0-beta1'
$script:localVersions['RASPUI_Farm']='2.0.0-beta1'
$script:release.pieces.RASPUI_Mail.version='v2.0.0-beta1.9'
Refresh-Rows
if(!$script:rows.RASPUI_Mail.arrow.Visible -or $script:rows.RASPUI_Farm.arrow.Visible -or $managerBtn.Visible){throw 'Update indicators'}
if(!$script:rows.RASPUI_Mail.box.Checked -or $script:rows.RASPUI_Mail.new.Text -ne 'Beta 1.9'){throw 'Versions'}
$script:program=@{version='1.4.21'}
Refresh-Rows
if(!$managerBtn.Visible){throw 'Updater notification'}
foreach($row in $script:rows.Values){if($row.box.Parent.Bottom -gt $grid.Height -or $row.box.Right -gt $grid.Width){throw 'Overflow'}}
Render $f 'home'
$settingsBtn.PerformClick()
if(!$autoCheck.Visible -or $grid.Visible){throw 'Settings'}
Render $f 'settings'
$settingsBtn.PerformClick()
if(!$grid.Visible -or !$root.Visible){throw 'Home'}
$f.Dispose()
'@
Set-Content verify/Smoke.ps1 $src -Encoding UTF8
& ./verify/Smoke.ps1
