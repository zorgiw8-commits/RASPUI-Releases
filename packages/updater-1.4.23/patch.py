from pathlib import Path
src=Path('packages/updater-1.4.21/RASPUI-Updater.ps1')
s=src.read_text(encoding="utf-8-sig").replace("1.4.21","1.4.23")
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

replace('$catalog=[ordered]@{',"$avBmp=[Drawing.Bitmap]::new(56,56)\n$avG=[Drawing.Graphics]::FromImage($avBmp)\n$avG.Clear([Drawing.Color]::FromArgb(19,41,66))\n$avG.FillPolygon([Drawing.Brushes]::SteelBlue,[Drawing.Point[]]@([Drawing.Point]::new(3,50),[Drawing.Point]::new(22,12),[Drawing.Point]::new(48,50)))\n$avG.FillPolygon([Drawing.Brushes]::AliceBlue,[Drawing.Point[]]@([Drawing.Point]::new(14,28),[Drawing.Point]::new(22,12),[Drawing.Point]::new(32,27),[Drawing.Point]::new(23,23)))\n$avG.FillRectangle([Drawing.Brushes]::Goldenrod,33,8,3,39)\n$avG.FillRectangle([Drawing.Brushes]::Turquoise,36,9,13,11)\n$avStream=[IO.MemoryStream]::new()\n$avBmp.Save($avStream,[Drawing.Imaging.ImageFormat]::Png)\n$ruiRowIcons['Alterac']=[Convert]::ToBase64String($avStream.ToArray())\n$avStream.Dispose();$avG.Dispose();$avBmp.Dispose()\n"+"$catalog=[ordered]@{\n Alterac='Alterac Valley|Honor, reputación y récords por personaje'")
replace('foreach($id in $catalog.Keys){',"Add-Type -ReferencedAssemblies System.Windows.Forms,System.Drawing -TypeDefinition @'\nusing System;\nusing System.Drawing;\nusing System.Windows.Forms;\npublic sealed class RuiModuleRail : Control, IMessageFilter {\n readonly Panel view, rows;\n readonly Color accent;\n int grab,delta;\n bool hover;\n int Max { get {return Math.Max(0,rows.Height-view.Height);} }\n int Thumb { get {return Math.Min(Height,Math.Max(28,Height*view.Height/Math.Max(1,rows.Height)));} }\n int Y { get {return -rows.Top*(Height-Thumb)/Math.Max(1,Max);} }\n public RuiModuleRail(Panel v,Panel r,Color color){\n  view=v;rows=r;accent=color;DoubleBuffered=true;Cursor=Cursors.Hand;TabStop=false;\n  Application.AddMessageFilter(this);\n }\n protected override void Dispose(bool disposing){if(disposing)Application.RemoveMessageFilter(this);base.Dispose(disposing);}\n public void MoveRows(int pos){rows.Top=-Math.Max(0,Math.Min(Max,pos));Invalidate();}\n public bool PreFilterMessage(ref Message msg){\n  if(msg.Msg!=0x20A || !Visible || Max==0 || !Parent.RectangleToScreen(Parent.ClientRectangle).Contains(Control.MousePosition)) return false;\n  delta+=(short)(msg.WParam.ToInt64()>>16);\n  if(Math.Abs(delta)>=120){MoveRows(-rows.Top-28*(delta/120));delta%=120;}\n  return true;\n }\n protected override void OnPaint(PaintEventArgs e){\n  using(var b=new SolidBrush(Color.FromArgb(52,56,62)))e.Graphics.FillRectangle(b,4,0,3,Height);\n  using(var b=new SolidBrush(hover||Capture?accent:Color.FromArgb(57,146,139)))e.Graphics.FillRectangle(b,3,Y,5,Thumb);\n }\n protected override void OnMouseEnter(EventArgs e){hover=true;Invalidate();}\n protected override void OnMouseLeave(EventArgs e){hover=false;Invalidate();}\n protected override void OnMouseDown(MouseEventArgs e){\n  if(e.Button!=MouseButtons.Left)return;\n  grab=e.Y>=Y && e.Y<Y+Thumb?e.Y-Y:Thumb/2;Capture=true;DragTo(e.Y);\n }\n void DragTo(int y){MoveRows((int)Math.Round((y-grab)*Max/(double)Math.Max(1,Height-Thumb)));}\n protected override void OnMouseMove(MouseEventArgs e){if(Capture && e.Button==MouseButtons.Left)DragTo(e.Y);}\n protected override void OnMouseUp(MouseEventArgs e){Capture=false;MoveRows(28*(int)Math.Round(-rows.Top/28.0));}\n}\n'@\n$viewport=Element $grid Panel '' 0 23 454 364\n$bodyPanel=Element $viewport Panel '' 0 0 454 (28*$catalog.Count)\n$moduleRail=[RuiModuleRail]::new($viewport,$bodyPanel,$accent)\n$moduleRail.SetBounds(455,23,11,364)\n$moduleRail.BackColor=$grid.BackColor\n$grid.Controls.Add($moduleRail)\n$moduleRail.Visible=($catalog.Count -gt 13)\n"+'foreach($id in $catalog.Keys){')
replace("Element $grid Panel '' 0 (23+28*$i) 466 27","Element $bodyPanel Panel '' 0 (28*$i) 454 27")
replace("$line $info[0] 422 2 $false","$line $info[0] 413 2 $false")
replace("340 2 72 23","338 2 72 23")
replace("$box.Size=[Drawing.Size]::new(39,23)","$box.Size=[Drawing.Size]::new(39,23)\n foreach($ctl in @($box,$arrow)){$ctl.Add_Enter({param($source,$evt) $y=$source.Parent.Top; if($y -lt -$bodyPanel.Top){$moduleRail.MoveRows($y)}elseif($y+28 -gt $viewport.Height-$bodyPanel.Top){$moduleRail.MoveRows($y+28-$viewport.Height)}})}")
Path('v1423/RASPUI-Updater.ps1').write_text(s,encoding='utf-8-sig')
import json
p=Path('v1423/Engine/modules.json')
mods=json.loads(p.read_text(encoding="utf-8-sig"))
assert 'RASPUI_Wintersaber' in mods
mods['RASPUI_Alterac']='Alterac Valley'
p.write_text(json.dumps(mods,ensure_ascii=True),encoding='utf-8')
