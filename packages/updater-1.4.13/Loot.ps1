$script:lootFile=Join-Path $base 'loot-officer.json'
$script:lootCache=Join-Path $base 'loot-cache.json'
$script:lootEngine=Join-Path $PSScriptRoot 'Engine\loot.cjs'
$script:lootNext=Get-Date
$script:lootRows=@()
$script:lootInfo='Esperando la primera consulta'
try{
 if(Test-Path -LiteralPath $lootCache){
  $savedLoot=Get-Content -LiteralPath $lootCache -Raw -Encoding UTF8 | ConvertFrom-Json
  $script:lootRows=@($savedLoot.rows)
  $script:lootInfo='Copia local · '+$savedLoot.time
 }
}catch{}
function Set-LootInfo($msg){
 $script:lootInfo=$msg
 if($lootWindow -and !$lootWindow.IsDisposed){$lootStatus.Text=$msg}
}
function Save-LootJson($path,$value){
 $tmp=$path+'.tmp'
 [IO.File]::WriteAllText($tmp,($value|ConvertTo-Json -Depth 5 -Compress),[Text.Encoding]::UTF8)
 if([IO.File]::Exists($path)){[IO.File]::Replace($tmp,$path,$path+'.old');[IO.File]::Delete($path+'.old')}else{[IO.File]::Move($tmp,$path)}
}
function Invoke-LootTick {
 if($script:lootProc){
  if(!$lootProc.HasExited -or !$lootRead.IsCompleted){return}
  try{
   $reply=$lootRead.Result|ConvertFrom-Json
   if(!$reply.ok){Set-LootInfo ('Copia local · '+$reply.message);return}
   $script:lootRows=@($reply.rows)
   $stamp=Get-Date -Format 'dd/MM/yyyy HH:mm'
   Set-LootInfo ($stamp+' · '+$lootMode+' · '+$reply.added+' nuevos publicados. '+$reply.warning)
   if($lootWindow -and !$lootWindow.IsDisposed){Set-LootFilters}
   Update-LootView
   Save-LootJson $lootCache @{rows=$lootRows;time=$stamp}
  }finally{$lootProc.Dispose();$script:lootProc=$null}
  return
 }
 if($script:lootEditing){return}
 $now=Get-Date
 if($lootSource -and $now -ge $script:lootCheck){
  $script:lootCheck=$now.AddSeconds(5)
  $mark=[IO.File]::GetLastWriteTimeUtc($lootSource).Ticks
  if($mark -ne $script:lootMark){$script:lootMark=$mark;$script:lootNext=$now.AddSeconds(3)}
 }
 if($now -lt $lootNext){return}
 $script:lootNext=$now.AddMinutes(3)
 $payload=@{}
 $script:lootMode='Lectura'
 if(Test-Path -LiteralPath $lootFile){
  try{
   $cfg=Get-Content -LiteralPath $lootFile -Encoding UTF8 -Raw|ConvertFrom-Json
   $secret=ConvertTo-SecureString $cfg.secret
   $script:lootSource=$cfg.source
   $payload=@{source=$cfg.source;owner=$cfg.owner;realm=$cfg.realm;token=[Net.NetworkCredential]::new('',$secret).Password}
   $script:lootMode='Oficial · '+$cfg.owner
  }catch{$script:lootMode='Reconfigura el acceso de oficial'}
 }
 $payload.gameRoot=[string]$c.root
 $psi=[Diagnostics.ProcessStartInfo]::new()
 $psi.FileName=Find-Node
 $psi.Arguments='"'+$lootEngine+'"'
 $psi.UseShellExecute=$false;$psi.CreateNoWindow=$true
 $psi.RedirectStandardInput=$true;$psi.RedirectStandardOutput=$true
 $psi.StandardOutputEncoding=[Text.Encoding]::UTF8
 $proc=[Diagnostics.Process]::Start($psi)
 $script:lootRead=$proc.StandardOutput.ReadToEndAsync()
 $script:lootProc=$proc
 try{$proc.StandardInput.WriteLine([Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes(($payload|ConvertTo-Json -Compress))))}finally{$proc.StandardInput.Close()}
}
function New-LootForm($caption,$width,$height){
 $win=[Windows.Forms.Form]::new()
 $win.Text=$caption;$win.Icon=$f.Icon;$win.Font=[Drawing.Font]::new('Segoe UI',10)
 $win.ClientSize=[Drawing.Size]::new($width,$height);$win.StartPosition='CenterScreen'
 $win.BackColor=$f.BackColor;$win.ForeColor=$f.ForeColor
 return $win
}
function Edit-LootAccess {
 if($lootProc){[void][Windows.Forms.MessageBox]::Show('Sincronizando. Vuelve a intentarlo en unos segundos.');return}
 $script:lootEditing=$true
 $dlg=New-LootForm 'Loot Council · Publicación automática' 660 415
 try{
  $dlg.FormBorderStyle='FixedDialog';$dlg.MaximizeBox=$false
  [void](Element $dlg Label 'Solo oficiales. Se publicarán en GitHub los repartos anteriores y futuros del responsable y reino elegidos. Serán públicos el jugador, clase, objeto, jefe, zona, fecha, respuesta e identificadores. Las notas y el archivo de WoW se quedan en tu PC.' 20 15 620 78)
  $current=$null
  if(Test-Path -LiteralPath $lootFile){try{$current=Get-Content -LiteralPath $lootFile -Raw -Encoding UTF8|ConvertFrom-Json}catch{}}
  $loc=$current.source
  if(!$loc -and $root.Text){
   $game=$root.Text.TrimEnd('\') -replace '\\Interface\\AddOns$',''
   $found=@(Get-ChildItem -LiteralPath (Join-Path $game 'WTF\Account') -Directory -ErrorAction SilentlyContinue|ForEach-Object {Join-Path $_.FullName 'SavedVariables\RCLootCouncil.lua'}|Where-Object {[IO.File]::Exists($_)})
   if($found.Count -eq 1){$loc=$found[0]}
  }
  [void](Element $dlg Label 'Archivo activo de la cuenta de WoW' 20 96 590 23)
  $srcBox=Element $dlg TextBox "$loc" 20 120 503 27
  $browse=Element $dlg Button 'Examinar…' 532 117 107 31
  $browse.Add_Click({
   $picker=[Windows.Forms.OpenFileDialog]::new();$picker.Filter='Historial activo|RCLootCouncil.lua'
   try{if($picker.ShowDialog($dlg) -eq 'OK'){$srcBox.Text=$picker.FileName}}finally{$picker.Dispose()}
  })
  [void](Element $dlg Label 'Responsable del reparto (owner)' 20 161 300 24)
  [void](Element $dlg Label 'Facción y reino' 338 161 300 24)
  $whoBox=Element $dlg TextBox 'Raspu Sitoh' 20 186 300 26
  $realmBox=Element $dlg TextBox 'Alliance - PvP' 338 186 301 26
  if($current){$whoBox.Text=$current.owner;$realmBox.Text=$current.realm}
  [void](Element $dlg Label 'Token personal de GitHub · Solo RASPUI-Releases · Contents de lectura y escritura' 20 230 620 26)
  $keyBox=Element $dlg TextBox '' 20 257 619 26
  $keyBox.UseSystemPasswordChar=$true
  [void](Element $dlg Label 'Windows protege el token para este usuario. Para cambiar ajustes, vuelve a introducirlo.' 20 293 620 44)
  $off=Element $dlg Button 'Desactivar y borrar acceso' 20 353 220 38
  $off.DialogResult='No'
  $go=Element $dlg Button 'Activar publicación pública' 371 353 268 38
  Primary $go
  $go.Add_Click({
   if(!$whoBox.Text.Trim() -or !$realmBox.Text.Trim() -or !$keyBox.Text.Trim() -or ![IO.File]::Exists($srcBox.Text) -or [IO.Path]::GetFileName($srcBox.Text) -ne 'RCLootCouncil.lua'){
    [void][Windows.Forms.MessageBox]::Show('Revisa el archivo activo, el responsable, el reino y el token.');return
   }
   $dlg.DialogResult='OK'
  })
  $choice=$dlg.ShowDialog($lootWindow)
  if($choice -eq 'OK'){
   $enc=ConvertFrom-SecureString (ConvertTo-SecureString $keyBox.Text.Trim() -AsPlainText -Force)
   Save-LootJson $lootFile @{owner=$whoBox.Text.Trim();realm=$realmBox.Text.Trim();source=$srcBox.Text;secret=$enc}
  }elseif($choice -eq 'No'){
   foreach($suffix in @('','.tmp','.old')){[IO.File]::Delete($lootFile+$suffix)}
  }else{return}
  $script:lootSource=$null;$script:lootMark=$null;$script:lootNext=Get-Date
  Set-LootInfo 'Comprobando configuración…'
 }finally{$dlg.Dispose();$script:lootEditing=$false}
}
$script:qNames=@{'0'='Pobre';'1'='Común';'2'='Poco común · Verde';'3'='Raro · Azul';'4'='Épico · Morado';'5'='Legendario';'6'='Artefacto';'7'='Reliquia';'8'='Ficha';'?'='Sin calidad conocida'}
$script:qColors=@{'0'='9D9D9D';'1'='FFFFFF';'2'='1EFF00';'3'='3399FF';'4'='C779FF';'5'='FF8000';'6'='E6CC80';'7'='00CCFF';'8'='00CCFF';'?'='B6BAC5'}
function Get-QualityKey($record){
 $code=[string]$record.quality
 if($qNames.ContainsKey($code)){return $code}
 return '?'
}
function Get-LootReason([string]$value){
 switch -Regex ($value.Trim()){
  '^(Bank(ing)?|Guild Bank|Banco)$' {return 'Banco'}
  '^(Disenchant(ed|ing)?|DE|Desencantar|Desencantado)$' {return 'Desencantado'}
  default {return $value}
 }
}
function Set-LootOptions($box,$list){
 $prev=[string]$box.SelectedItem
 $box.Items.Clear()
 foreach($name in $list){[void]$box.Items.Add($name)}
 $i=$box.Items.IndexOf($prev)
 $box.SelectedIndex=[Math]::Max(0,$i)
}
function Set-LootFilters {
 $script:lcFiltering=$true
 try{
  $keys=@($lootRows|ForEach-Object {Get-QualityKey $_}|Sort-Object -Unique -Descending)
  $names=@($keys|ForEach-Object {$qNames[$_]})
  $reasons=@($lootRows|ForEach-Object {Get-LootReason $_.response}|Where-Object {$_}|Sort-Object -Unique)
  Set-LootOptions $lcQuality (@('Todas las calidades')+$names)
  Set-LootOptions $lcReason (@('Todos los destinos')+$reasons)
 }finally{$script:lcFiltering=$false}
}

$script:whEngine=Join-Path $PSScriptRoot 'Engine\forever.cjs'
function Stop-WhHover {
 $lcClock.Stop()
 if($whProcess){
  try{if(!$whProcess.HasExited){$whProcess.Kill()}}catch{}
  $whProcess.Dispose();$script:whProcess=$null
 }
 $script:lcHover=$null
 if(!$whPopup.IsDisposed){$whPopup.Hide()}
}
function Start-WhLookup([string]$itemId){
 if($itemId -notmatch '^[1-9][0-9]{0,9}$'){throw 'ID'}
 $psi=[Diagnostics.ProcessStartInfo]::new()
 $psi.FileName=Find-Node
 $psi.Arguments='"'+$whEngine+'" '+$itemId
 $psi.CreateNoWindow=$true;$psi.UseShellExecute=$false
 $psi.RedirectStandardOutput=$true;$psi.RedirectStandardError=$true
 $psi.StandardOutputEncoding=[Text.Encoding]::UTF8
 $script:whProcess=[Diagnostics.Process]::Start($psi)
 $script:whOutput=$whProcess.StandardOutput.ReadToEndAsync()
 $script:whError=$whProcess.StandardError.ReadToEndAsync()
}
function Show-WhPopup($pos,$h){
 $pt=$lootList.PointToScreen($pos)
 $area=[Windows.Forms.Screen]::FromPoint($pt).WorkingArea
 $whPopup.Height=[Math]::Min($area.Height,[Math]::Max(80,$h))
 $x=$pt.X+18
 if($x+$whPopup.Width -gt $area.Right){$x=$pt.X-$whPopup.Width-18}
 $whPopup.Left=[Math]::Max($area.Left,$x)
 $whPopup.Top=[Math]::Max($area.Top,[Math]::Min($pt.Y+8,($area.Bottom-$whPopup.Height)))
 if(!$whPopup.Visible){$whPopup.Show($lootWindow)}
}
function Show-WhResult($result,$pos){
 $script:whPoint=$pos
 $whLabel.Text='Wowhead Forever   ·   ID '+$result.id
 if($whIcon.Image){$whIcon.Image.Dispose();$whIcon.Image=$null}
 if($result.image){
  try{
   $stream=[IO.MemoryStream]::new([Convert]::FromBase64String($result.image))
   $image=[Drawing.Image]::FromStream($stream)
   $whIcon.Image=[Drawing.Bitmap]::new($image)
   $image.Dispose();$stream.Dispose()
  }catch{}
 }
 $q=[string]$result.quality
 if(!$qColors.ContainsKey($q)){$q=Get-QualityKey $lcHover.Tag}
 $color=$qColors[$q]
 $whPopup.BackColor=[Drawing.ColorTranslator]::FromHtml('#'+$color)
 $whBrowser.Visible=$false
 $whBrowser.DocumentText='<!doctype html><html><head><meta http-equiv="X-UA-Compatible" content="IE=edge"><style>
 html,body{background:#10131c;color:#fff;margin:0;padding:0;font:14px/19px Segoe UI,Arial}
 #tip{padding:10px 12px}table{width:100%;border-spacing:0;border-collapse:collapse}td,th{padding:0;font:14px/19px Segoe UI,Arial;vertical-align:top}
 th{text-align:right}b,strong{font-size:16px;color:#'+$color+'}
 .q0,.q10,.q13{color:#aaa}.q1{color:white}.q2{color:#1eff00}.q3{color:#409eff}.q4{color:#c779ff}.q5{color:#ff8000}.q6{color:#e6cc80}.q7,.q8{color:#00ccff}.q,.q9,.moneygold{color:#ffd100}.q12{color:#ff4040}.floatright{float:right}
 </style></head><body><div id="tip">'+$result.html+'</div></body></html>'
}
function Set-LootHover {
 $script:lcClock=[Windows.Forms.Timer]::new()
 $script:lcHover=$null;$script:whProcess=$null;$script:whCache=@{}
 $script:whPopup=New-LootForm '' 411 80
 $whPopup.FormBorderStyle='None';$whPopup.ShowInTaskbar=$false;$whPopup.StartPosition='Manual'
 $whPopup.BackColor=$accent
 $header=Element $whPopup Panel '' 2 2 407 59
 $header.BackColor=[Drawing.Color]::FromArgb(16,19,28)
 $script:whIcon=Element $header PictureBox '' 9 5 49 49
 $whIcon.SizeMode='Zoom'
 $script:whLabel=Element $header Label '' 69 5 333 49
 $whLabel.TextAlign='MiddleLeft';$whLabel.ForeColor=$accent
 $script:whBrowser=[Windows.Forms.WebBrowser]::new()
 $whBrowser.ScriptErrorsSuppressed=$true;$whBrowser.AllowWebBrowserDrop=$false
 $whBrowser.IsWebBrowserContextMenuEnabled=$false;$whBrowser.WebBrowserShortcutsEnabled=$false
 $whBrowser.SetBounds(2,61,407,17);$whBrowser.Anchor='Top,Bottom,Left,Right'
 $whBrowser.Visible=$false
 $whPopup.Controls.Add($whBrowser)
 $null=$whBrowser.Handle
 $whBrowser.Add_Navigating({param($s,$evt) if($evt.Url.AbsoluteUri -ne 'about:blank'){$evt.Cancel=$true}})
 $whBrowser.Add_NewWindow({param($s,$evt) $evt.Cancel=$true})
 $whBrowser.Add_DocumentCompleted({
  if(!$lcHover -or !$whPoint){return}
  $tip=$whBrowser.Document.GetElementById('tip')
  if(!$tip){return}
  $whBrowser.Visible=$true
  Show-WhPopup $whPoint ($tip.OffsetRectangle.Height+70)
 })
 $lootList.Add_MouseMove({
  param($s,$e)
  $hit=$s.HitTest($e.Location)
  if(!$hit.SubItem -or !$hit.SubItem.Tag){if($lcHover){Stop-WhHover};return}
  if($lcHover -eq $hit.SubItem){return}
  Stop-WhHover
  $script:lcHover=$hit.SubItem;$script:whPoint=$null
  $lcClock.Interval=240;$lcClock.Start()
 })
 $lootList.Add_MouseLeave({Stop-WhHover})
 $lcClock.Add_Tick({
  $lcClock.Stop()
  try{
   $pos=$lootList.PointToClient([Windows.Forms.Cursor]::Position)
   if(!$lcHover -or $lootList.HitTest($pos).SubItem -ne $lcHover){Stop-WhHover;return}
   $key=[string]$lcHover.Tag.itemId
   if($whCache.ContainsKey($key)){Show-WhResult $whCache[$key] $pos;return}
   if(!$whProcess){
    $whBrowser.Visible=$false
    if($whIcon.Image){$whIcon.Image.Dispose();$whIcon.Image=$null}
    $whPopup.BackColor=$accent;$whLabel.Text='Cargando Wowhead Forever…'
    Show-WhPopup $pos 80
    Start-WhLookup $key
   }
   if(!$whProcess.HasExited -or !$whOutput.IsCompleted){$lcClock.Interval=80;$lcClock.Start();return}
   $res=$whOutput.Result|ConvertFrom-Json
   $whProcess.Dispose();$script:whProcess=$null
   if(!$res.html -or $res.id -ne $key){throw 'Sin ficha'}
   if($whCache.Count -ge 250){$whCache.Clear()}
   $whCache[$key]=$res
   Show-WhResult $res $pos
  }catch{$whLabel.Text='Wowhead Forever no disponible · ID '+$key;Show-WhPopup $pos 80}
 })
 $lootWindow.Add_FormClosed({Stop-WhHover;$lcClock.Dispose();$whPopup.Dispose()})
}
function Update-LootView {

 if(!$lootWindow -or $lootWindow.IsDisposed){return}
 $term=$lootQuery.Text.Trim().ToLowerInvariant()
 $rows=@($lootRows|Where-Object {("$($_.player) $($_.class) $($_.item) $($_.boss) $($_.instance) $($_.response) $($_.date) $($_.itemId)").ToLowerInvariant().Contains($term)}|Sort-Object date,id -Descending)
 if($lcQuality.SelectedIndex -gt 0){$rows=@($rows|Where-Object {$qNames[(Get-QualityKey $_)] -eq $lcQuality.SelectedItem})}
 if($lcReason.SelectedIndex -gt 0){$rows=@($rows|Where-Object {(Get-LootReason $_.response) -eq $lcReason.SelectedItem})}
 $groups=@($rows|Group-Object player|Sort-Object Count -Descending)
 $lootCount.Text="$($rows.Count) repartos   ·   $($groups.Count) jugadores"
 if($script:lcHover){Stop-WhHover}
 $lootList.BeginUpdate()
 try{
  $lootList.Items.Clear();$lootList.Columns.Clear()
  if($lootSummary){
   $cols=[ordered]@{'Jugador'=170;'Total'=65;'BiS'=55;'Minor Upgrade'=124;'Off-Spec'=87;'Banco'=72;'Desencantar'=108;'Último objeto'=298}
  }else{
   $cols=[ordered]@{'Fecha'=102;'Jugador'=160;'Objeto'=250;'Jefe'=166;'Zona'=193;'Respuesta'=130}
  }
  foreach($k in $cols.Keys){[void]$lootList.Columns.Add($k,$cols[$k])}
  $colors=@{ROGUE='FFF569';MAGE='69CCF0';PRIEST='FFFFFF';HUNTER='ABD473';WARLOCK='9482C9';DRUID='FF7D0A';PALADIN='F58CBA';SHAMAN='409FFF';WARRIOR='C79C6E'}
  if($lootSummary){$entries=$groups}else{$entries=$rows}
  foreach($entry in $entries){
   if($lootSummary){
    $r=$entry.Group[0];$cells=@($r.player,$entry.Count)
    foreach($reason in @('BIS','Minor Upgrade','Off-Spec','Banking','Disenchant')){$cells+=@($entry.Group|Where-Object response -eq $reason).Count}
    $cells+=$r.item;$idx=0
   }else{$r=$entry;$cells=@($r.date,$r.player,$r.item,$r.boss,$r.instance,(Get-LootReason $r.response));$idx=1}
   $line=[Windows.Forms.ListViewItem]::new([string[]]$cells);$line.UseItemStyleForSubItems=$false
   if($colors[$r.class]){$line.SubItems[$idx].ForeColor=[Drawing.ColorTranslator]::FromHtml('#'+$colors[$r.class])}
   $itemCol=if($lootSummary){7}else{2}
   $line.SubItems[$itemCol].Tag=$r
   $line.SubItems[$itemCol].ForeColor=[Drawing.ColorTranslator]::FromHtml('#'+$qColors[(Get-QualityKey $r)])
   $line.Tag=$r.player
   [void]$lootList.Items.Add($line)
  }
 }finally{$lootList.EndUpdate()}
}
function Show-Loot {
 if($lootWindow -and !$lootWindow.IsDisposed){$lootWindow.WindowState='Normal';$lootWindow.Activate();return}
 $script:lootWindow=New-LootForm 'RASPUI  ·  Loot Council' 1070 614
 $w=$lootWindow;$w.MinimumSize=[Drawing.Size]::new(895,455)
 $script:lootSummary=$false
 $script:lootCount=Element $w Label '' 19 20 360 33
 $lootCount.ForeColor=$accent;$lootCount.Font=[Drawing.Font]::new('Segoe UI Semibold',14)
 $toggle=Element $w Button 'Por jugador' 398 16 145 34
 $toggle.Add_Click({$script:lootSummary=!$lootSummary;if($lootSummary){$this.Text='Historial'}else{$this.Text='Por jugador'};Update-LootView})
 $refresh=Element $w Button 'Actualizar' 555 16 116 34
 $refresh.Add_Click({$script:lootNext=Get-Date;Set-LootInfo 'Consultando…'})
 $settings=Element $w Button 'Acceso de oficial' 683 16 166 34
 $settings.Add_Click({try{Edit-LootAccess}catch{Set-LootInfo 'No se pudo guardar la configuración.'}})
 [void](Element $w Label 'Buscar' 20 69 62 25)
 $script:lootQuery=Element $w TextBox '' 83 66 347 26
 $script:lcQuality=Element $w ComboBox '' 448 65 212 30
 $script:lcReason=Element $w ComboBox '' 674 65 214 30
 foreach($box in @($lcQuality,$lcReason)){
  $box.DropDownStyle='DropDownList';$box.FlatStyle='Flat'
  $box.BackColor=[Drawing.Color]::FromArgb(45,55,61)
  $box.Add_SelectedIndexChanged({if(!$script:lcFiltering){Update-LootView}})
 }
 $clearFilters=Element $w Button 'Limpiar filtros' 902 62 148 33
 $clearFilters.Add_Click({$lcQuality.SelectedIndex=0;$lcReason.SelectedIndex=0;$lootQuery.Clear();Update-LootView})
 Set-LootFilters

 $script:lootList=Element $w ListView '' 20 108 1030 437
 $lootList.View='Details';$lootList.FullRowSelect=$true;$lootList.Anchor='Top,Bottom,Left,Right'
 $lootList.BackColor=[Drawing.Color]::FromArgb(29,34,39)
 Set-LootHover
 $lootList.Add_DoubleClick({if($lootList.SelectedItems.Count){$name=$lootList.SelectedItems[0].Tag;if($lootSummary){$script:lootSummary=$false;$script:lootToggle.Text='Por jugador'};$lootQuery.Text=$name;Update-LootView}})
 $script:lootToggle=$toggle
 $script:lootStatus=Element $w Label $lootInfo 20 555 1030 54
 $lootStatus.Anchor='Bottom,Left,Right';$lootStatus.ForeColor=$muted
 $lootQuery.Add_TextChanged({Update-LootView})
 Update-LootView
 $w.Show($f);$script:lootNext=Get-Date
}
$lootButton=Add-Btn 'Loot Council' 503 376 173 {Show-Loot}

