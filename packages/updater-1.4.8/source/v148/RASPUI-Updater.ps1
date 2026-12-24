param([switch]$Auto)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$taskbarSource=@'
using System;
using System.Runtime.InteropServices;
public static class RaspuTaskbar {
    const string Id = "RASPUI.WoWForever.Updater";
    [DllImport("shell32.dll",CharSet=CharSet.Unicode,ExactSpelling=true)]
    static extern int SetCurrentProcessExplicitAppUserModelID(string appId);
    [DllImport("shell32.dll",ExactSpelling=true)]
    static extern int SHGetPropertyStoreForWindow(IntPtr hwnd,ref Guid iid,[MarshalAs(UnmanagedType.Interface)] out Store store);
    [StructLayout(LayoutKind.Sequential, Pack=4)]
    struct Key { public Guid fmt; public uint pid; }
    [StructLayout(LayoutKind.Explicit,Size=24)]
    struct Variant {
        [FieldOffset(0)] public ushort vt;
        [FieldOffset(8)] public IntPtr ptr;
    }
    [ComImport, Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface Store {
        void GetCount(out uint count);
        void GetAt(uint idx,out Key key);
        void GetValue(ref Key key,out Variant value);
        void SetValue(ref Key key, ref Variant value);
        void Commit();
    }
    static void Set(Store store,uint pid,string text){
        Key key=new Key{fmt=new Guid("9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3"),pid=pid};
        Variant v=new Variant();
        if(text!=null){v.vt=31;v.ptr=Marshal.StringToCoTaskMemUni(text);}
        try{store.SetValue(ref key,ref v);}
        finally{if(v.ptr!=IntPtr.Zero)Marshal.FreeCoTaskMem(v.ptr);}
    }
    public static void Initialize(){Marshal.ThrowExceptionForHR(SetCurrentProcessExplicitAppUserModelID(Id));}
    public static void Apply(IntPtr hwnd,string exe,string icon,bool clear){
        Store store;
        Guid iid=typeof(Store).GUID;
        Marshal.ThrowExceptionForHR(SHGetPropertyStoreForWindow(hwnd,ref iid,out store));
        try{
            Set(store,2,clear?null:"\""+exe+"\"");
            Set(store,3,clear?null:icon+",0");
            Set(store,4,clear?null:"RASPUI Updater");
            Set(store,5,clear?null:Id);
        }finally{Marshal.ReleaseComObject(store);}
    }
}
'@
$script:hasTaskbar=$false
try{
 Add-Type -TypeDefinition $taskbarSource -ErrorAction Stop
 [RaspuTaskbar]::Initialize()
 $script:hasTaskbar=$true
}catch{$script:shellFailure=$_.Exception.Message}
[Windows.Forms.Application]::EnableVisualStyles()

$base=Join-Path $env:LOCALAPPDATA 'RASPUI\Updater'
[void](New-Item -ItemType Directory -Force $base)
$config=Join-Path $base 'config.json'
$signal=Join-Path $base 'show.request'
$log=Join-Path $base 'Actividad.log'
$startup=Join-Path ([Environment]::GetFolderPath('Startup')) 'RASPUI Updater.lnk'
$created=$false
$mutex=[System.Threading.Mutex]::new($true,'Local\RASPUI-Updater-v1',[ref]$created)
if(!$created){if(!$Auto){[IO.File]::WriteAllText($signal,'show')};$mutex.Dispose();exit 0}
$exitSignal=[Threading.EventWaitHandle]::new($false,[Threading.EventResetMode]::ManualReset,'Local\RASPUI-Updater-Exit-v1')
$script:job=$null
$script:release=$null
$script:quitting=$false
$script:nextSyncAt=Get-Date
$script:nextCheck=Get-Date
$script:lastNotice=''
$c=@{root='';repo='';manualMode=$false;hourly=$false;check=$true;startup=$true;lastSync='';lastTag='';lastCheck='';lastBackup=''}
if(Test-Path -LiteralPath $config){
 try{
  $old=Get-Content -LiteralPath $config -Raw -Encoding UTF8|ConvertFrom-Json
  foreach($k in @($c.Keys)){if($old.PSObject.Properties.Name -contains $k){$c[$k]=$old.$k}}
 }catch{}
}else{
 $prior=Join-Path $env:LOCALAPPDATA 'RASPUI\manager-v2.json'
 if(Test-Path -LiteralPath $prior){
  try{$old=Get-Content -LiteralPath $prior -Raw -Encoding UTF8|ConvertFrom-Json;$c.root=[string]$old.root;$c.repo=[string]$old.repo}catch{}
 }
}
if(!$c.manualMode){$c.hourly=$false;$c.manualMode=$true}
$c.repo=''
$c.startup=Test-Path -LiteralPath $startup
# Startup uses the current user's Startup folder, without administrator rights.
function Set-Startup([bool]$enabled){
 if(!$enabled){if(Test-Path -LiteralPath $startup){Remove-Item -LiteralPath $startup -Force};return}
 $launcher=Join-Path $PSScriptRoot 'RASPUI-Updater.ps1'
 $shell=New-Object -ComObject WScript.Shell
 $shortcut=$shell.CreateShortcut($startup)
 $exe=Join-Path $PSScriptRoot 'RASPUI-Updater.exe'
 if(Test-Path -LiteralPath $exe){$shortcut.TargetPath=$exe;$shortcut.Arguments='--auto'}
 else{$shortcut.TargetPath=Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe';$shortcut.Arguments='-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File "'+$launcher+'" -Auto'}
 $shortcut.WorkingDirectory=$PSScriptRoot
 $shortcut.Description='RASPUI Updater'
 $shortcut.IconLocation=(Join-Path $PSScriptRoot 'RASPUI.ico')+',0'
 $shortcut.Save()
}
function Persist {
 $tmp=$config+'.tmp'
 [IO.File]::WriteAllText($tmp,($c|ConvertTo-Json -Depth 3),([System.Text.UTF8Encoding]::new($false)))
 if(Test-Path -LiteralPath $config){[IO.File]::Replace($tmp,$config,($config+'.previous'))}else{[IO.File]::Move($tmp,$config)}
}
function Write-Activity([string]$message){
 try{
  if((Test-Path -LiteralPath $log) -and (Get-Item -LiteralPath $log).Length -gt 1000000){Move-Item -LiteralPath $log -Destination ($log+'.old') -Force}
  Add-Content -LiteralPath $log -Value ("{0}  {1}" -f (Get-Date -Format 'dd/MM/yyyy HH:mm:ss'),$message) -Encoding UTF8
 }catch{}
}
function Status([string]$message,[bool]$errorState=$false){
 $status.Text=$message
 $status.ForeColor=if($errorState){[Drawing.Color]::FromArgb(253,166,135)}else{[Drawing.Color]::FromArgb(210,222,228)}
 Write-Activity $message
}
function Root-Ready {
 if([string]::IsNullOrWhiteSpace($root.Text)){return $false}
 try{
  $selectedPath=$root.Text.Trim().TrimEnd('\')
  if((Split-Path $selectedPath -Leaf) -ieq 'AddOns'){return ((Split-Path (Split-Path $selectedPath -Parent) -Leaf) -ieq 'Interface' -and (Test-Path -LiteralPath $selectedPath -PathType Container))}
  return (Test-Path -LiteralPath (Join-Path $root.Text.Trim() 'Interface\AddOns') -PathType Container)
 }catch{return $false}
}
function VersionKey([string]$tag){
 if($tag -match '^v?(\d+)\.(\d+)(?:\.(\d+))?(?:-?(alpha|beta|rc)(\d+)(?:\.(\d+))?)?$'){
  $stage=@{alpha=1;beta=2;rc=3}
  $rank=if($Matches[4]){$stage[$Matches[4]]}else{4}
  return ('{0:D8}.{1:D8}.{2:D8}.{3}.{4:D8}.{5:D8}' -f [int]$Matches[1],[int]$Matches[2],[int]$Matches[3],$rank,[int]$Matches[5],[int]$Matches[6])
 }
 return ''
}
function Read-Versions {
 $script:present=$false;$script:localKey='';$script:localVersions=@{}
 $installed.Text='Sin instalación seleccionada';$patchLabel.Text=''
 if(!(Root-Ready)){return}
 $d=$root.Text.Trim()
 if((Split-Path $d -Leaf) -ine 'AddOns'){$d=Join-Path $d 'Interface\AddOns'}
 $core=Join-Path $d 'RASPUI\RASPUI.toc'
 if(!(Test-Path -LiteralPath $core)){$installed.Text='RASPUI aún no está instalado';return}
 try{
  $script:present=$true
  $modules=@(Get-ChildItem -LiteralPath $d -Directory|Where-Object {$_.Name -match '^RASPUI(_[a-zA-Z0-9]+)?$'})
  $coreVer=([regex]::Match((Get-Content -LiteralPath $core -Raw),'(?im)^##\s*Version:\s*(.*?)\s*$')).Groups[1].Value
  $script:localKey=VersionKey $coreVer
  $script:localVersions['RASPUI']=$coreVer
  $installed.Text='RASPUI instalado   ·   Núcleo '+$coreVer
  $patches=@()
  foreach($m in $modules){
   if($m.Name -eq 'RASPUI'){continue}
   $toc=Join-Path $m.FullName ($m.Name+'.toc')
   if(Test-Path -LiteralPath $toc){
    $v=([regex]::Match((Get-Content -LiteralPath $toc -Raw),'(?im)^##\s*Version:\s*(.*?)\s*$')).Groups[1].Value
    $script:localVersions[$m.Name]=$v
    $key=VersionKey $v
    if($key -gt $script:localKey){$script:localKey=$key}
    if($v -and $v -ne $coreVer){$patches+=($m.Name.Replace('RASPUI_','')+' '+$v)}
   }
  }
  $patchLabel.Text='Módulos detectados: '+($modules.Count-1)+'   ·   Selección editable desde Instalar'
 }catch{$installed.Text='No se pudo leer la versión'}
}
function Has-ModuleUpdates {
 if(!$script:release){return $false}
 if(!$script:present){return $true}
 foreach($prop in $script:release.pieces.PSObject.Properties){
  $n=$prop.Name
  if($script:localVersions.ContainsKey($n) -and (VersionKey $prop.Value.version) -gt (VersionKey $script:localVersions[$n])){return $true}
 }
 return $false
}
function Module-ButtonText([bool]$present,[bool]$onlineNew) {
 if(!$present){return 'Instalar módulos'}
 if($onlineNew){return 'Actualizar módulos'}
 return 'Gestionar módulos'
}
function Save-UI {
 $rootNow=$root.Text.Trim().TrimEnd('\')
 if($c.root -ne $rootNow){$c.lastSync='';$c.lastTag='';$c.lastBackup='';$script:nextSyncAt=Get-Date;$patchLabel.Text=''}
 $c.root=$rootNow;$c.hourly=$hourly.Checked;$c.check=$autoCheck.Checked
 if($c.startup -ne $onStartup.Checked -or ((Test-Path -LiteralPath $startup) -ne $onStartup.Checked)){
  Set-Startup $onStartup.Checked
 }
 $c.startup=$onStartup.Checked
 Persist
 Read-Versions
}
function Update-Controls {
 $busy=$null -ne $script:job
 foreach($ctrl in @($pick,$checkNow,$root,$autoCheck,$onStartup)){$ctrl.Enabled=!$busy}
 $ready=Root-Ready
 $script:hasBis=$ready -and (Test-Path -LiteralPath (Join-Path (AddonDir) 'RASPUI_BiS\RASPUI_BiS.toc'))
 $hourly.Enabled=$syncNow.Enabled=(!$busy -and $script:hasBis)
 $installNow.Enabled=(!$busy -and $ready)
 $progressBar.Visible=$busy
 $onlineNew=(Has-ModuleUpdates)
 $installNow.Text=Module-ButtonText $script:present $onlineNew
 $available.Text=if(!$ready){'Elige la carpeta que contiene Interface\AddOns'}elseif($script:release){'Versión disponible · '+$script:release.version}else{'Elige los módulos para descargar. El núcleo se incluirá al confirmar.'}
 $lastSync.Text=if($c.lastSync){'Última sincronización correcta: '+$c.lastSync}else{'Última sincronización correcta: —'}
 if(!$script:hasBis){$nextSyncLabel.Text="Instala Equipo BiS para activar la sincronización."}elseif(!$hourly.Checked){$nextSyncLabel.Text='Programación desactivada'}
 elseif(!(Root-Ready)){$nextSyncLabel.Text='Selecciona la carpeta de WoW para activar la programación'}
 elseif($busy -and $script:job.action -eq 'sync'){$nextSyncLabel.Text='Sincronización en curso…'}
 else{$nextSyncLabel.Text='Próxima comprobación: '+$script:nextSyncAt.ToString('dd/MM HH:mm:ss')}
}
function Find-Node {
 $cmd=Get-Command node.exe -ErrorAction SilentlyContinue
 if(!$cmd){
  if($env:ProgramW6432){
   $native=Join-Path $env:ProgramW6432 'nodejs\node.exe'
   if(Test-Path -LiteralPath $native){return $native}
  }
  $common=Join-Path $env:ProgramFiles 'nodejs\node.exe'
  if(Test-Path -LiteralPath $common){return $common}
  throw 'Instala Node.js 22 o superior y vuelve a abrir el actualizador.'
 }
 return $cmd.Source
}
function Start-Task([string]$action,[hashtable]$extra=@{},[bool]$scheduled=$false){
 if($script:job -or $script:dialogOpen -or $exitSignal.WaitOne(0)){return}
 try{
  Save-UI
  if($action -in @('sync','modules') -and !(Root-Ready)){throw 'Selecciona la carpeta que contiene Interface\AddOns.'}
  $node=Find-Node
  $dir=Join-Path $base ('job-'+[guid]::NewGuid().ToString())
  [void](New-Item -ItemType Directory $dir)
  $request=@{action=$action;root=$c.root}
  foreach($k in $extra.Keys){$request[$k]=$extra[$k]}
  $requestFile=Join-Path $dir 'request.json'
  [IO.File]::WriteAllText($requestFile,($request|ConvertTo-Json -Depth 4),([System.Text.UTF8Encoding]::new($false)))
  $info=New-Object Diagnostics.ProcessStartInfo
  $info.FileName=$node
  $info.Arguments='"'+(Join-Path $PSScriptRoot 'Engine\worker.cjs')+'" "'+$requestFile+'"'
  $info.UseShellExecute=$false;$info.CreateNoWindow=$true
  $info.WorkingDirectory=$PSScriptRoot
  $process=[Diagnostics.Process]::Start($info)
  $script:job=@{action=$action;dir=$dir;process=$process;scheduled=$scheduled;remote=$extra.remote}
  if($action -eq 'sync'){$script:nextSyncAt=(Get-Date).AddHours(1)}
  if($action -eq 'check'){$script:nextCheck=(Get-Date).AddHours(1)}
  switch($action){
   'sync' {Status 'Consultando WOWTBC.GG…'}
   'check' {Status 'Buscando actualizaciones del gestor y los módulos…'}
   'modules' {Status 'Aplicando cambios. Espera a que termine la instalación…'}
   default {Status 'Preparando actualización de RASPUI…'}
  }
  Update-Controls
 }catch{
  if($action -eq 'sync'){$script:nextSyncAt=(Get-Date).AddHours(1)}
  if($action -eq 'check'){$script:nextCheck=(Get-Date).AddHours(1)}
  Status $_.Exception.Message $true
  if(!$scheduled -and $action -ne 'check'){[void][Windows.Forms.MessageBox]::Show($_.Exception.Message,'RASPUI Updater')}
 }
}
function Poll-Task {
 if(!$script:job){return}
 $j=$script:job
 if($j.processing){return}
 if(!$j.process.HasExited){
  $progress=Join-Path $j.dir 'progress.txt'
  if(Test-Path -LiteralPath $progress){try{$status.Text=[IO.File]::ReadAllText($progress)}catch{}}
  return
 }
 $j.processing=$true
 $pending=$null;$keep=$false
 try{
  $resultFile=Join-Path $j.dir 'result.json'
  if(!(Test-Path -LiteralPath $resultFile)){throw 'El proceso terminó sin resultado. Comprueba Node.js (22 o superior).'}
  $r=Get-Content -LiteralPath $resultFile -Raw -Encoding UTF8|ConvertFrom-Json
  if(!$r.ok){throw [string]$r.message}
  $resultMessage=[string]$r.message
  switch($j.action){
   'sync' {
    $c.lastSync=Get-Date -Format 'dd/MM/yyyy HH:mm:ss'
    if($r.changed){$tray.ShowBalloonTip(7000,'RASPUI · Equipo BiS','Listas actualizadas. Usa /reload en WoW.',[Windows.Forms.ToolTipIcon]::Info)}
   }
   'check' {
    $script:release=$r.addon
    $c.lastCheck=Get-Date -Format 'dd/MM/yyyy HH:mm:ss'
    Read-Versions
    $resultMessage=if(!$r.addon){'Aún no hay módulos publicados.'}elseif((Has-ModuleUpdates)){'Disponible RASPUI '+$r.addon.version}else{'Comprobación completada. Sin nuevas versiones publicadas.'}
    if($r.manager){
     $resultMessage='Nueva versión del gestor: '+$r.manager.version
     if((!$j.scheduled -or $script:managerNotice -ne $r.manager.version) -and !$exitSignal.WaitOne(0)){
      $script:managerNotice=$r.manager.version
      Show-Main
      if(Manager-Offer $r.manager){$pending=@{version=$r.manager.version;digest=$r.manager.file.digest}}
     }
    }
    if($j.scheduled -and $r.addon -and $script:present -and (Has-ModuleUpdates) -and $script:lastNotice -ne $r.addon.version){
     $tray.ShowBalloonTip(7000,'RASPUI','Hay una actualización para los módulos.',[Windows.Forms.ToolTipIcon]::Info)
     $script:lastNotice=$r.addon.version
    }
   }
   'manager' {
    $package=Join-Path $j.dir 'Setup.exe'
    if((Get-FileHash -LiteralPath $package -Algorithm SHA256).Hash -ine $r.digest){throw 'No coincide la verificación de la descarga.'}
    Persist
    Start-Process -FilePath $package -Verb RunAs -ArgumentList '/S /UPGRADE' -WorkingDirectory $j.dir
    $keep=$true;$script:quitting=$true
   }
   'modules' {
    if($j.remote){$c.lastTag=$j.remote}
    if($r.backup){
     $c.lastBackup=[string]$r.backup
     if(!$f.Visible){try{$tray.ShowBalloonTip(7000,'RASPUI · Módulos',$resultMessage,[Windows.Forms.ToolTipIcon]::Info)}catch{}}
    }
    Read-Versions
   }
  }
  Persist
  Status $resultMessage
 }catch{
  $reason=$_.Exception.Message
  if($j.action -eq 'check'){
   $script:release=$null;$script:nextCheck=(Get-Date).AddHours(1)
   Status ('No se pudo consultar la versión. '+$reason) $true
  }else{Status $reason $true}
 }finally{
  $j.process.Dispose()
  if(!$keep){Remove-Item -LiteralPath $j.dir -Recurse -Force -ErrorAction SilentlyContinue}
  $script:job=$null
  Update-Controls
 }
 if($keep){$f.Close();return}
 if($pending){Start-Task manager $pending}
}

# Native WinForms; all network and file installation work happens in a separate process.
$f=New-Object Windows.Forms.Form
$f.Text='RASPUI Updater'
$f.ClientSize=[System.Drawing.Size]::new(700,644)
$f.StartPosition='CenterScreen'
$f.WindowState=[Windows.Forms.FormWindowState]::Normal
$script:initialWindowReady=$false
$f.FormBorderStyle='FixedDialog';$f.MaximizeBox=$false
$f.BackColor=[Drawing.Color]::FromArgb(22,25,30);$f.ForeColor=[Drawing.Color]::White
$f.Font=[System.Drawing.Font]::new('Segoe UI',10)
$f.AutoScaleMode=[Windows.Forms.AutoScaleMode]::Dpi
$iconPath=Join-Path $PSScriptRoot 'RASPUI.ico'
if(Test-Path -LiteralPath $iconPath){$f.Icon=[System.Drawing.Icon]::new($iconPath)}
$script:shellExe=Join-Path $PSScriptRoot 'RASPUI-Updater.exe'
if($script:shellFailure){Write-Activity ('Barra de tareas: '+$script:shellFailure)}
$f.ShowIcon=$true
$f.ShowInTaskbar=$true
$f.Add_HandleCreated({
 param($formSender,$eventArgs)
 if($script:hasTaskbar){
  try{[RaspuTaskbar]::Apply($formSender.Handle,$script:shellExe,$iconPath,$false)}
  catch{Write-Activity ('Identidad de ventana: '+$_.Exception.Message)}
 }
})
$muted=[Drawing.Color]::FromArgb(157,171,180)
$accent=[Drawing.Color]::FromArgb(80,224,208)
function Add-Control([string]$type,[string]$caption,[int]$x,[int]$y,[int]$w,[int]$h){
 $control=New-Object ("Windows.Forms."+$type)
 $control.Text=$caption
 $control.Location=[System.Drawing.Point]::new($x,$y)
 $control.Size=[System.Drawing.Size]::new($w,$h)
 $control.ForeColor=$f.ForeColor
 $control.BackColor=$f.BackColor
 $f.Controls.Add($control)
 return $control
}
function Add-Label([string]$caption,[int]$x,[int]$y,[int]$w,[int]$h=22){
 $l=Add-Control Label $caption $x $y $w $h
 $l.ForeColor=$muted;return $l
}
function Add-Btn([string]$caption,[int]$x,[int]$y,[int]$w,[scriptblock]$action){
 $b=Add-Control Button $caption $x $y $w 34
 $b.FlatStyle='Flat';$b.FlatAppearance.BorderColor=[Drawing.Color]::FromArgb(60,77,82)
 $b.BackColor=[Drawing.Color]::FromArgb(36,43,48);$b.ForeColor=$accent
 $b.Tag=$action
 $b.Add_Click({param($sender,$eventArgs) try{& $sender.Tag}catch{Status $_.Exception.Message $true}})
 return $b
}
function Style-Input($control){$control.BackColor=[Drawing.Color]::FromArgb(34,40,47);$control.BorderStyle='FixedSingle'}
function Start-Detection {
 if((Root-Ready) -or $script:scan){return}
 $script:initialPath=$root.Text
 $script:scan=[powershell]::Create()
 [void]$script:scan.AddScript({
  foreach($drive in [IO.DriveInfo]::GetDrives()){
   if(!$drive.IsReady -or $drive.DriveType -notin @('Fixed','Removable')){continue}
   $queue=New-Object 'System.Collections.Generic.Queue[string]'
   $queue.Enqueue($drive.RootDirectory.FullName)
   $clock=[Diagnostics.Stopwatch]::StartNew()
   while($queue.Count -and $clock.Elapsed.TotalSeconds -lt 12){
    $path=$queue.Dequeue()
    $leaf=[IO.Path]::GetFileName($path)
    if($leaf -match '(?i)forever' -and [IO.Directory]::Exists([IO.Path]::Combine($path,'Interface','AddOns'))){$path;continue}
    try{
     foreach($sub in [IO.Directory]::EnumerateDirectories($path)){
      if([IO.Path]::GetFileName($sub) -match '^(Windows|ProgramData|node_modules|AppData|System Volume Information|\.git|Cache|WTF|AddOns|Data|\$Recycle\.Bin)$'){continue}
      if(([IO.File]::GetAttributes($sub) -band [IO.FileAttributes]::ReparsePoint) -eq 0){$queue.Enqueue($sub)}
     }
    }catch{}
   }
  }
 })
 $script:asyncScan=$script:scan.BeginInvoke()
}
function Read-Detection {
 if(!$script:scan -or !$script:asyncScan.IsCompleted){return}
 try{$paths=@($script:scan.EndInvoke($script:asyncScan)|Sort-Object -Unique)}finally{$script:scan.Dispose();$script:scan=$null}
 if($root.Text -ne $script:initialPath -or (Root-Ready)){return}
 if(!$paths.Count){Status 'No se encontró WoW Forever. Usa Examinar para elegir la carpeta.';return}
 $root.Items.Clear()
 foreach($item in $paths){[void]$root.Items.Add([string]$item)}
 if($paths.Count -eq 1){$root.Text=[string]$paths[0];Save-UI;Status 'Carpeta de WoW Forever detectada.'}
 else{Status 'Hay varias instalaciones. Elige una en la lista.';if($f.Visible){$root.DroppedDown=$true}}
}
$toggleSource=@'
using System;
using System.Drawing;
using System.Windows.Forms;
using System.Drawing.Drawing2D;
public sealed class RaspuSwitch:CheckBox {
 Timer clock=new Timer(); float pos=0;
 public RaspuSwitch(){
  AutoSize=false;DoubleBuffered=true;Cursor=Cursors.Hand;clock.Interval=16;
  clock.Tick+=delegate{pos=Checked?Math.Min(1f,pos+.14f):Math.Max(0f,pos-.14f);if(pos==0||pos==1)clock.Stop();Invalidate();};
 }
 protected override void OnCheckedChanged(EventArgs e){
  if(IsHandleCreated)clock.Start();else pos=Checked?1:0;
  base.OnCheckedChanged(e);Invalidate();
 }
 protected override void Dispose(bool disposing){if(disposing&&clock!=null)clock.Dispose();base.Dispose(disposing);}
 protected override void OnPaint(PaintEventArgs e){
  Graphics g=e.Graphics;g.SmoothingMode=SmoothingMode.AntiAlias;g.Clear(BackColor);
  float h=Height-6,w=Width-6;
  using(var b=new SolidBrush(Enabled?(Checked?Color.FromArgb(43,190,103):Color.FromArgb(88,97,111)):Color.FromArgb(61,74,79))){
   g.FillEllipse(b,3,3,h,h);g.FillRectangle(b,3+h/2,3,w-h,h);g.FillEllipse(b,3+w-h,3,h,h);
  }
  g.FillEllipse(Enabled?Brushes.White:Brushes.LightGray,5+pos*(w-h),5,h-4,h-4);
  if(Focused&&ShowFocusCues)ControlPaint.DrawFocusRectangle(g,ClientRectangle);
 }
}
'@
try{Add-Type -TypeDefinition $toggleSource -ReferencedAssemblies 'System.Drawing.dll','System.Windows.Forms.dll' -ErrorAction Stop}catch{Write-Activity $_.Exception.Message}
function SwitchBox($parent,$caption,$x,$y,$value){
 if('RaspuSwitch' -as [type]){$sw=New-Object RaspuSwitch}else{$sw=New-Object Windows.Forms.CheckBox}
 $sw.AccessibleName=$caption;$sw.BackColor=$parent.BackColor;$sw.SetBounds($x,$y,50,30)
 $sw.Checked=[bool]$value;$parent.Controls.Add($sw);return $sw
}
function DialogBox($heading,$height){
 $dlg=[Windows.Forms.Form]::new();$dlg.Text=$heading;$dlg.Icon=$f.Icon;$dlg.ShowInTaskbar=$false;$dlg.StartPosition='CenterParent'
 $dlg.FormBorderStyle='FixedDialog';$dlg.MaximizeBox=$false;$dlg.MinimizeBox=$false
 $dlg.Font=$f.Font;$dlg.BackColor=$f.BackColor;$dlg.ForeColor=$f.ForeColor
 $dlg.ClientSize=[Drawing.Size]::new(602,$height)
 return $dlg
}
function Element($parent,$type,$txt,$x,$y,$width,$height){
 $el=New-Object ('Windows.Forms.'+$type);$el.Text=$txt;$el.SetBounds($x,$y,$width,$height)
 $el.BackColor=$parent.BackColor;$el.ForeColor=$parent.ForeColor
 if($type -eq 'Button'){$el.FlatStyle='Flat';$el.FlatAppearance.BorderSize=0;$el.BackColor=[Drawing.Color]::FromArgb(45,55,61);$el.Cursor='Hand'}
 $parent.Controls.Add($el);return $el
}
function Primary($btn){$btn.BackColor=$accent;$btn.ForeColor=$f.BackColor;$btn.Font=[Drawing.Font]::new('Segoe UI Semibold',11)}
$catalog=[ordered]@{
 Alts='Personajes|Consulta tus personajes secundarios'
 BiS='Equipo BiS|Listas, alternativas y porcentajes'
 Cooldowns='Cooldowns|Tiempos de reutilización'
 Craft='Profesiones|Fabricación y materiales'
 Debuffs='Debuffs|Seguimiento de efectos negativos'
 Farm='Farmeo|Botín y ganancias por sesión'
 Logs='Registros de combate|Grabación de combates'
 Mail='Correo|Herramientas para el buzón'
 Pockets='Robar|Seguimiento de robos del pícaro'
 Pull='Pull|Cuenta atrás de combate'
 Repair='Reparación|Reparación automática del equipo'
 Roster='Roster|Organización de la banda'
 Stats='Estadísticas|Estadísticas del personaje'
 Trinkets='Abalorios|Gestión de abalorios'
}
$versions=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Engine\modules.json') -Raw|ConvertFrom-Json
function AddonDir {
 $path=$root.Text.Trim().TrimEnd('\')
 if((Split-Path $path -Leaf) -ieq 'AddOns'){return $path}
 return (Join-Path $path 'Interface\AddOns')
}
function Choose-Modules {
 if($script:job -or !(Root-Ready)){return}
 if(!$script:release){Start-Task 'check';return}
 $script:dialogOpen=$true
 $win=DialogBox 'RASPUI · Módulos' 598
 $choice=$null
 try{
  $dir=AddonDir
  $header=Element $win Label 'Elige tus módulos' 20 14 330 34
  $header.Font=[Drawing.Font]::new('Segoe UI Semibold',15)
  $allBtn=Element $win Button 'Todos' 393 15 90 30
  $noneBtn=Element $win Button 'Ninguno' 489 15 90 30
  $coreInfo=Element $win Label 'El núcleo se incluye al seleccionar cualquier módulo.' 22 58 550 27
  $coreInfo.ForeColor=$accent
  $panel=Element $win Panel '' 16 90 570 414
  $panel.AutoScroll=$true
  $opts=@{};$existing=@();$offset=0
  foreach($id in $catalog.Keys){
   $n='RASPUI_'+$id
   $toc=Join-Path $dir ($n+'\'+$n+'.toc')
   $has=Test-Path -LiteralPath $toc -PathType Leaf
   $ver=''
   if($has){$existing+=$n;$ver=[regex]::Match((Get-Content -LiteralPath $toc -Raw),'(?im)^##\s*Version:\s*(.*?)\s*$').Groups[1].Value}
   $info=$catalog[$id].Split('|')
   $row=Element $panel Panel '' 0 $offset 545 61
   $row.BackColor=[Drawing.Color]::FromArgb(33,39,46)
   $name=Element $row Label $info[0] 12 7 284 24
   $name.Font=[Drawing.Font]::new('Segoe UI Semibold',10)
   $desc=Element $row Label $info[1] 12 31 343 24
   $desc.ForeColor=$muted
   $piece=$script:release.pieces.$n
   $state=if($has -and $piece -and (VersionKey $piece.version) -gt (VersionKey $ver)){'Actualizar'}elseif($has){'Instalado'}elseif($piece){'Disponible'}else{'Sin publicar'}
   $badge=Element $row Label $state 351 7 128 23
   $badge.TextAlign='TopRight';$badge.ForeColor=if($has){$accent}else{$muted}
   if(!$has -and $piece){$ver=$piece.version}
   $vLabel=Element $row Label $ver 345 31 134 23
   $vLabel.TextAlign='TopRight';$vLabel.ForeColor=$muted
   $opts[$n]=SwitchBox $row $info[0] 487 15 $has
   if(!$has -and !$piece){$opts[$n].Enabled=$false}
   $offset+=65
  }
  $cancel=Element $win Button 'Cancelar' 22 538 116 38
  $cancel.DialogResult='Cancel';$win.CancelButton=$cancel
  $confirm=Element $win Button 'Instalar' 360 538 218 38
  Primary $confirm
  $confirm.DialogResult='OK'
  $refreshSelection={
   $count=@($opts.Values|Where-Object {$_.Checked}).Count
   $confirm.Enabled=($count -gt 0)
   $coreInfo.Text=if($count){"Selección: $count de 14   ·   Solo se descargan las novedades"}else{'Elige al menos un módulo. El núcleo se incluye automáticamente.'}
  }
  foreach($box in $opts.Values){$box.Add_CheckedChanged($refreshSelection)}
  $allBtn.Add_Click({foreach($box in $opts.Values){if($box.Enabled){$box.Checked=$true}}})
  $noneBtn.Add_Click({foreach($box in $opts.Values){$box.Checked=$false}})
  & $refreshSelection
  $script:moduleWindow=$win
  if($win.ShowDialog($f) -eq 'OK'){
   $selected=@($opts.Keys|Where-Object {$opts[$_].Checked})
   $remove=@($existing|Where-Object {$_ -notin $selected})
   if(!$selected.Count){return}
   if($remove.Count){
    $msg='Se moverán a la copia de seguridad: '+($remove -join ', ')+'. ¿Continuar?'
    if([Windows.Forms.MessageBox]::Show($f,$msg,'Cambiar módulos','YesNo','Question') -ne 'Yes'){return}
   }
   $choice=@{confirmed=$true;selected=$selected;remove=$remove;remote=$script:release.version}
  }
 }finally{$win.Dispose();$script:dialogOpen=$false}
 if($choice){Start-Task 'modules' $choice}
}
function Manager-Offer($m){
 $script:dialogOpen=$true
 $win=DialogBox 'Actualización del gestor' 340
 try{
  $head=Element $win Label 'Nueva versión de RASPUI Updater' 20 20 560 38
  $head.Font=[Drawing.Font]::new('Segoe UI Semibold',15)
  $info=Element $win Label ('Instalada 1.4.8    →    Disponible '+$m.version) 22 67 550 28
  $info.ForeColor=$accent
  $notesBox=Element $win TextBox '' 22 106 552 147
  $notesBox.Multiline=$true;$notesBox.Height=147;$notesBox.ReadOnly=$true;$notesBox.ScrollBars='Vertical'
  $notesBox.Text=if($m.notes){$m.notes}else{'El gestor se cerrará y se abrirá de nuevo al terminar.'}
  $later=Element $win Button 'Ahora no' 22 279 135 38
  $later.DialogResult='Cancel';$win.CancelButton=$later
  $go=Element $win Button 'Actualizar' 394 279 180 38
  Primary $go
  $go.DialogResult='OK'
  return ($win.ShowDialog($f) -eq 'OK')
 }finally{$win.Dispose();$script:dialogOpen=$false}
}
$logo=Add-Control PictureBox '' 24 12 168 84
$logo.SizeMode='Zoom'
$logo.Image=[Drawing.Image]::FromFile((Join-Path $PSScriptRoot 'Logo.png'))
$installed=Add-Control Label '' 217 24 457 28
$installed.Font=[Drawing.Font]::new('Segoe UI Semibold',12)
$patchLabel=Add-Label '' 218 54 455 40
[void](Add-Label 'CARPETA DE WOW FOREVER' 24 112 520)
$root=Add-Control ComboBox ([string]$c.root) 24 137 510 27
$root.FlatStyle='Flat';$root.BackColor=[Drawing.Color]::FromArgb(34,40,47)
$root.Add_SelectionChangeCommitted({$root.Text=[string]$root.SelectedItem;Save-UI;Update-Controls})
$pick=Add-Btn 'Examinar…' 546 132 130 {
 $d=New-Object Windows.Forms.FolderBrowserDialog
 $d.Description='Elige la carpeta de WoW Forever que contiene Interface\AddOns'
 try{if($d.ShowDialog($f) -eq 'OK'){$root.Text=$d.SelectedPath;Save-UI;Update-Controls}}finally{$d.Dispose()}
}
$available=Add-Label '' 24 180 652 24
$installNow=Add-Btn 'Instalar módulos' 24 210 652 {Choose-Modules}
Primary $installNow
$installNow.Height=43
$checkNow=Add-Btn 'Buscar ahora' 440 268 171 {Start-Task 'check'}
$autoCheck=SwitchBox $f 'Buscar actualizaciones cada hora' 626 270 $c.check
[void](Add-Control Label 'Buscar actualizaciones cada hora' 24 274 405 25)
[void](Add-Label 'Solo avisar. Tú decides cuándo instalar.' 24 298 400)
$hourly=SwitchBox $f 'Sincronizar Equipo BiS cada hora' 626 329 $c.hourly
[void](Add-Control Label 'Sincronizar Equipo BiS cada hora' 24 334 415 23)
$syncNow=Add-Btn 'Sincronizar ahora' 440 328 171 {Start-Task 'sync'}
$lastSync=Add-Label '' 24 361 628
$nextSyncLabel=Add-Label '' 24 385 625
$onStartup=SwitchBox $f 'Iniciar con Windows' 626 415 $c.startup
[void](Add-Control Label 'Iniciar con Windows y mantener en la bandeja' 24 421 575 24)
$status=Add-Control Label 'Puedes instalar con WoW abierto. Espera a que termine antes de usar /reload.' 24 466 652 44
$progressBar=Add-Control ProgressBar '' 24 512 652 6
$progressBar.Style='Marquee';$progressBar.Visible=$false
function Open-WowTbc([bool]$download){
 $url='https://overwolf.com/app/wowtbc.gg'
 if($download){$url='https://download.overwolf.com/install/Download?Channel=web_dl_btn&ExtensionId=ghipdpnlhlhanlakkgbgbhcjdpicipeegjckdidm&Name=WOWTBC'}
 $browser=[Diagnostics.ProcessStartInfo]::new()
 $browser.FileName=$url
 $browser.UseShellExecute=$true
 [void][Diagnostics.Process]::Start($browser)
 if($download){Status 'Descarga solicitada en el navegador. Si no empieza, abre la ficha oficial.'}
}
$wowTbcLink=Add-Control LinkLabel 'WOWTBC.GG  ·  Ficha oficial' 24 534 400 24
$wowTbcLink.LinkColor=$accent
$wowTbcLink.Add_LinkClicked({try{Open-WowTbc $false}catch{Status $_.Exception.Message $true}})
[void](Add-Label 'Opcional. Su instalación incluye el cliente Overwolf.' 24 561 444 28)
$wowTbcButton=Add-Btn 'Descargar WOWTBC' 477 540 199 {Open-WowTbc $true}
$verFooter=Add-Label 'Updater 1.4.8' 527 607 149 24
$verFooter.TextAlign='TopRight'
$activity=Add-Control LinkLabel 'Actividad' 24 607 115 20
$activity.LinkColor=$accent
$activity.Add_LinkClicked({if(Test-Path -LiteralPath $log){Start-Process notepad.exe ('"'+$log+'"')}})
$backupLink=Add-Control LinkLabel 'Copias de seguridad' 146 607 190 20
$backupLink.LinkColor=$accent
$backupLink.Add_LinkClicked({
 try{
  if($c.lastBackup -and (Test-Path -LiteralPath $c.lastBackup)){Start-Process explorer.exe ('"'+$c.lastBackup+'"')}
  else{Status 'Aún no hay copias de seguridad.'}
 }catch{Status $_.Exception.Message $true}
})
$nodeLink=Add-Control LinkLabel 'Node.js (requisito)' 345 607 170 20
$nodeLink.LinkColor=$accent
$nodeLink.Add_LinkClicked({Start-Process 'https://nodejs.org/'})
$tray=New-Object Windows.Forms.NotifyIcon
$tray.Text='RASPUI Updater'
$tray.Icon=if(Test-Path -LiteralPath $iconPath){[System.Drawing.Icon]::new($iconPath)}else{[Drawing.SystemIcons]::Application}
$tray.Visible=$true
function Show-Main {
 $f.WindowState=[Windows.Forms.FormWindowState]::Normal
 $f.ShowInTaskbar=$true
 $f.Show()
 $f.BringToFront()
 $f.Activate()
}
$menu=New-Object Windows.Forms.ContextMenuStrip
[void]$menu.Items.Add('Abrir RASPUI Updater',$null,[EventHandler]{Show-Main})
[void]$menu.Items.Add('Sincronizar BiS ahora',$null,[EventHandler]{Start-Task 'sync'})
[void]$menu.Items.Add('Buscar actualizaciones',$null,[EventHandler]{Start-Task 'check'})
[void]$menu.Items.Add('Salir',$null,[EventHandler]{
 if($script:job -or $script:dialogOpen){Show-Main;Status 'Espera a que termine la operación antes de salir.';return}
 $script:quitting=$true;$f.Close()
})
$tray.ContextMenuStrip=$menu
$tray.Add_DoubleClick({Show-Main})
$tray.Add_BalloonTipClicked({Show-Main})
foreach($control in @($hourly,$autoCheck,$onStartup)){
 $control.Add_CheckedChanged({
  try{
   if($hourly.Checked -and !$c.hourly){$script:nextSyncAt=Get-Date}
   if($autoCheck.Checked -and !$c.check){$script:nextCheck=Get-Date}
   Save-UI;Update-Controls
  }catch{Status $_.Exception.Message $true}
 })
}
foreach($control in @($root)){$control.Add_Leave({if(!$script:job){try{Save-UI;Update-Controls}catch{Status $_.Exception.Message $true}}})}
$timer=New-Object Windows.Forms.Timer
$timer.Interval=1000
$script:tickRunning=$false
$timer.Add_Tick({
 if($script:tickRunning){return}
 if($exitSignal.WaitOne(0) -and !$script:job){
  if($script:dialogOpen){if($script:moduleWindow -and !$script:moduleWindow.IsDisposed){$script:moduleWindow.Close()};return}
  $script:quitting=$true
  $f.Close()
  return
 }
 if($script:dialogOpen){return}
 $script:tickRunning=$true
 try{
 if(Test-Path -LiteralPath $signal){Remove-Item -LiteralPath $signal -Force -ErrorAction SilentlyContinue;Show-Main}
 Poll-Task
 if($script:quitting -or $exitSignal.WaitOne(0)){return}
 if(!$script:job){
  Read-Detection
  if($c.hourly -and $script:hasBis -and (Root-Ready) -and (Get-Date) -ge $script:nextSyncAt){Start-Task 'sync' @{} $true}
  elseif($c.check -and (Get-Date) -ge $script:nextCheck){Start-Task 'check' @{} $true}
 }
 Update-Controls
 }catch{
  $script:nextCheck=(Get-Date).AddHours(1)
  $script:nextSyncAt=(Get-Date).AddHours(1)
  Status $_.Exception.Message $true
 }finally{$script:tickRunning=$false}
})
$f.Add_Resize({if($script:initialWindowReady -and $f.WindowState -eq 'Minimized'){$f.Hide()}})
$f.Add_FormClosing({
 param($sender,$closingArgs)
 if(!$script:quitting -and $closingArgs.CloseReason -eq [Windows.Forms.CloseReason]::UserClosing){
  $closingArgs.Cancel=$true;$f.Hide();return
 }
 try{Save-UI}catch{}
 if($script:hasTaskbar -and $f.IsHandleCreated){
  try{[RaspuTaskbar]::Apply($f.Handle,$script:shellExe,$iconPath,$true)}catch{}
 }
 $timer.Stop();$tray.Visible=$false;$tray.Dispose()
})
$f.Add_Shown({
 try{Save-UI;Update-Controls}catch{Status $_.Exception.Message $true}
 # The shell can deliver a minimized/hidden startup state to a silent installer.
 # Restore after the first native show has completed, unless launched at login.
 if($Auto){
  $f.Hide()
  $script:initialWindowReady=$true
  Write-Activity 'Arranque automático en la bandeja.'
 }else{
  [void]$f.BeginInvoke([Action]{
   if(!$script:quitting -and !$f.IsDisposed){
    Show-Main
    $script:initialWindowReady=$true
    Write-Activity 'Arranque visible del gestor.'
   }
  })
 }
 Start-Detection
 $timer.Start()
})
try{[Windows.Forms.Application]::Run($f)}finally{
 if($script:job){try{$script:job.process.Dispose()}catch{}}
 if($script:scan){$script:scan.Stop();$script:scan.Dispose()}
 if($logo.Image){$logo.Image.Dispose()}
 $exitSignal.Dispose()
 $mutex.ReleaseMutex();$mutex.Dispose()
}
