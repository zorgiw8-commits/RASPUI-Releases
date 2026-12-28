from pathlib import Path
for name in ["setup1424.nsi","smoke1424.ps1","v1423/RASPUI-Updater.ps1"]:
 p=Path(name)
 s=p.read_text(encoding="utf-8-sig")
 assert "1.4.29" in s
 s=s.replace("1.4.29","1.4.30")
 if name.endswith("Updater.ps1"):
  a=s.index("function Show-Main {")
  b=s.index("$menu=New-Object Windows.Forms.ContextMenuStrip",a)
  s=s[:a]+"""$script:restoringMain=$false
function Show-Main {
 if($script:quitting -or $f.IsDisposed -or $script:restoringMain){return}
 $script:restoringMain=$true
 try{
  if(!$f.ShowInTaskbar){$f.ShowInTaskbar=$true}
  if(!$f.Visible){$f.Show()}
  $f.WindowState=[Windows.Forms.FormWindowState]::Normal
  $visibleTitle=$false
  foreach($screen in [Windows.Forms.Screen]::AllScreens){
   $intersection=[Drawing.Rectangle]::Intersect($screen.WorkingArea,$f.Bounds)
   if($intersection.Width -ge 60 -and $intersection.Height -ge 30 -and $intersection.Top -le ($f.Top+20)){$visibleTitle=$true;break}
  }
  if(!$visibleTitle){
   $area=[Windows.Forms.Screen]::FromPoint([Windows.Forms.Cursor]::Position).WorkingArea
   $f.Location=[Drawing.Point]::new([int]($area.Left+[Math]::Max(0,($area.Width-$f.Width)/2)),[int]($area.Top+[Math]::Max(0,($area.Height-$f.Height)/2)))
  }
  $f.BringToFront()
  $f.Activate()
  if($script:dialogOpen -and $script:moduleWindow -and !$script:moduleWindow.IsDisposed){$script:moduleWindow.Activate()}
 }finally{$script:restoringMain=$false}
}
"""+s[b:]
  assert "$tray.Add_DoubleClick({Show-Main})" in s
  s=s.replace("$tray.Add_DoubleClick({Show-Main})","""$tray.Add_MouseClick({
 param($sender,$mouse)
 if($mouse.Button -eq [Windows.Forms.MouseButtons]::Left){Show-Main}
})
$tray.Add_MouseDoubleClick({
 param($sender,$mouse)
 if($mouse.Button -eq [Windows.Forms.MouseButtons]::Left){Show-Main}
})""")
  s=s.replace("if($script:initialWindowReady -and $f.WindowState","if(!$script:restoringMain -and $script:initialWindowReady -and $f.WindowState")
  start=s.index("$tray=New-Object Windows.Forms.NotifyIcon")
  end=s.index("$tray.Add_BalloonTipClicked",start)
  end=s.index("\n",end)
  resize=next(x for x in s.splitlines() if x.startswith("$f.Add_Resize("))
  test=s[:end]+"\n"+resize+"\n"+"""
$script:initialWindowReady=$true
$f.Show()
function Minimize-Test {
 $f.WindowState=[Windows.Forms.FormWindowState]::Minimized
 [Windows.Forms.Application]::DoEvents()
 if($f.Visible){throw 'Minimize did not hide the form'}
}
function Check-Restored {
 [Windows.Forms.Application]::DoEvents()
 if(!$f.Visible -or $f.WindowState -ne 'Normal' -or !$f.ShowInTaskbar){throw 'Not restored'}
}
function Click-Tray($method,$button){
 $flags=[Reflection.BindingFlags]'NonPublic,Instance'
 $handler=$tray.GetType().GetMethod($method,$flags)
 $ev=[Windows.Forms.MouseEventArgs]::new([Windows.Forms.MouseButtons]$button,1,0,0,0)
 [void]$handler.Invoke($tray,[object[]]@($ev))
}
try{
 foreach($i in 1..3){
  Minimize-Test
  Click-Tray 'OnMouseClick' 'Right'
  if($f.Visible){throw 'Right click restored the form'}
  Click-Tray 'OnMouseClick' 'Left'
  Check-Restored
 }
 Minimize-Test
 Click-Tray 'OnMouseDoubleClick' 'Left'
 Check-Restored
 Minimize-Test
 $menu.Items[0].PerformClick()
 Check-Restored
 $f.Hide()
 $f.Location=[Drawing.Point]::new(-20000,-20000)
 Show-Main
 Check-Restored
 if($f.Left -eq -20000){throw 'Offscreen'}
 Write-Host 'PASS tray restore'
}finally{$tray.Visible=$false;$tray.Dispose();$f.Dispose();$exitSignal.Dispose();$mutex.ReleaseMutex();$mutex.Dispose()}
"""
  Path("TrayTest.ps1").write_text(test,encoding="utf-8-sig")
 p.write_text(s,encoding="utf-8-sig" if name.endswith("ps1") else "utf8")
