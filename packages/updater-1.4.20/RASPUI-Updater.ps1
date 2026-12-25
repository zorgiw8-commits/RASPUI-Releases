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
$c=@{root='';repo='';manualMode=$false;hourly=$false;check=$true;autoModules=$false;startup=$true;lastSync='';lastTag='';lastCheck='';lastBackup=''}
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
function DisplayVersion([string]$version){
 return (($version -replace '^v','') -replace '-beta(\d+)',' Beta $1')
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
  $modules=@(Get-ChildItem -LiteralPath $d -Directory|Where-Object {$_.Name -match '^RASPUI(_[a-zA-Z0-9]+)?$' -and $_.Name -notin @('RASPUI_Alts','RASPUI_Cooldowns','RASPUI_Craft')})
  $coreVer=([regex]::Match((Get-Content -LiteralPath $core -Raw),'(?im)^##\s*Version:\s*(.*?)\s*$')).Groups[1].Value
  $script:localKey=VersionKey $coreVer
  $script:localVersions['RASPUI']=$coreVer
  $installed.Text='RASPUI '+(DisplayVersion $coreVer)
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
 $c.root=$rootNow;$c.hourly=$hourly.Checked;$c.check=$autoCheck.Checked;$c.autoModules=($autoModules.Checked -and $c.check)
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
 $autoModules.Enabled=(!$busy -and $autoCheck.Checked)
 $ready=Root-Ready
 $script:hasBis=$ready -and (Test-Path -LiteralPath (Join-Path (AddonDir) 'RASPUI_BiS\RASPUI_BiS.toc'))
 $hourly.Enabled=$syncNow.Enabled=(!$busy -and $script:hasBis)
 $installNow.Enabled=(!$busy -and $ready)
 $progressBar.Visible=$busy
 $onlineNew=(Has-ModuleUpdates)
 Refresh-Rows
 $available.Text=if(!$ready){'Elige la carpeta que contiene Interface\AddOns'}elseif($script:release){'Disponible · RASPUI '+(DisplayVersion $script:release.version)}else{'Elige los módulos para descargar. RASPUI se incluirá al confirmar.'}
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
  if($action -eq 'check' -and $c.check -and $c.autoModules -and (Root-Ready) -and $script:present){
   $request.autoModules=$true
  }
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
  if($action -eq 'check'){$script:nextCheck=(Get-Date).AddMinutes(30)}
  switch($action){
   'sync' {Status 'Consultando WOWTBC.GG…'}
   'check' {Status 'Buscando actualizaciones del gestor y los módulos…'}
   'modules' {Status 'Aplicando cambios. Espera a que termine la instalación…'}
   default {Status 'Preparando actualización de RASPUI…'}
  }
  Update-Controls
 }catch{
  if($action -eq 'sync'){$script:nextSyncAt=(Get-Date).AddHours(1)}
  if($action -eq 'check'){$script:nextCheck=(Get-Date).AddMinutes(30)}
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
    $resultMessage=if(!$r.addon){'Aún no hay módulos publicados.'}elseif((Has-ModuleUpdates)){'Disponible RASPUI '+(DisplayVersion $r.addon.version)}else{'Comprobación completada. Sin nuevas versiones publicadas.'}
    if($r.backup){
     $c.lastTag=$r.addon.version
     $c.lastBackup=[string]$r.backup
     $resultMessage=[string]$r.message
     if(!$f.Visible){try{$tray.ShowBalloonTip(7000,'RASPUI · Módulos',$resultMessage,[Windows.Forms.ToolTipIcon]::Info)}catch{}}
    }
    if($r.autoError){$resultMessage='Actualización automática pendiente. '+$r.autoError;Write-Activity $resultMessage}
    $script:program=$r.manager
    if($r.manager -and $script:managerNotice -ne $r.manager.version){
     $script:managerNotice=$r.manager.version
     if(!$f.Visible){$tray.ShowBalloonTip(7000,'RASPUI Updater','Actualización del programa disponible en la parte inferior.',[Windows.Forms.ToolTipIcon]::Info)}
    }
    if($j.scheduled -and !$c.autoModules -and $r.addon -and $script:present -and (Has-ModuleUpdates) -and $script:lastNotice -ne $r.addon.version){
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
   $script:program=$null;$script:release=$null;$script:nextCheck=(Get-Date).AddMinutes(30)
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
try {
 Add-Type -TypeDefinition @'
using System.Runtime.InteropServices;
public static class RaspuTypeface {
 [DllImport("user32.dll",CharSet=CharSet.Unicode)]
 public static extern IntPtr SendMessage(IntPtr h,int message,IntPtr w,string text);
 [DllImport("gdi32.dll",CharSet=CharSet.Unicode)]
 public static extern int AddFontResourceEx(string file,uint flags,System.IntPtr reserved);
}
'@
 foreach($fontFile in 'Oswald_400Regular.ttf','Oswald_700Bold.ttf'){
  [void][RaspuTypeface]::AddFontResourceEx((Join-Path $PSScriptRoot $fontFile),16,[IntPtr]::Zero)
 }
 $script:face='Oswald'
} catch {$script:face='Segoe UI'}
$script:typefaces=New-Object Drawing.Text.PrivateFontCollection
foreach($fileName in 'Oswald_400Regular.ttf','Oswald_700Bold.ttf'){
 $script:typefaces.AddFontFile((Join-Path $PSScriptRoot $fileName))
}
$script:face=$script:typefaces.Families[0]
$script:fonts=@{}
function RuiFont([int]$pixels,[bool]$bold=$false){
 $k="$pixels-$bold"
 if(!$script:fonts.ContainsKey($k)){
  $style=if($bold){[Drawing.FontStyle]::Bold}else{[Drawing.FontStyle]::Regular}
  $script:fonts[$k]=[Drawing.Font]::new($script:face,[single]$pixels,$style,[Drawing.GraphicsUnit]::Pixel)
 }
 return $script:fonts[$k]
}
$gold=[Drawing.ColorTranslator]::FromHtml('#FFD27A')
$bar=[Drawing.ColorTranslator]::FromHtml('#191B1E')
$tile=[Drawing.ColorTranslator]::FromHtml('#202226')
function RuiFrame($form){
 $form.Add_Paint({
  param($sender,$eventArgs)
  $edge=[Drawing.Pen]::new([Drawing.Color]::FromArgb(125,94,61))
  try{$eventArgs.Graphics.DrawRectangle($edge,0,0,($sender.ClientSize.Width-1),($sender.ClientSize.Height-1))}finally{$edge.Dispose()}
 })
}
Add-Type -ReferencedAssemblies 'System.Drawing.dll','System.Windows.Forms.dll' -TypeDefinition @'
using System;
using System.Drawing;
using System.Windows.Forms;
public sealed class RuiButton : Button {
 bool over,down;
 public RuiButton(){DoubleBuffered=true;SetStyle(ControlStyles.ResizeRedraw,true);}
 protected override void OnMouseEnter(EventArgs e){over=true;base.OnMouseEnter(e);Invalidate();}
 protected override void OnMouseLeave(EventArgs e){over=down=false;base.OnMouseLeave(e);Invalidate();}
 protected override void OnMouseDown(MouseEventArgs e){down=true;base.OnMouseDown(e);Invalidate();}
 protected override void OnMouseUp(MouseEventArgs e){down=false;base.OnMouseUp(e);Invalidate();}
 protected override void OnPaint(PaintEventArgs e){
  Color bg=!Enabled?Color.FromArgb(26,28,32):down?Color.FromArgb(29,60,58):over?Color.FromArgb(67,56,46):Color.FromArgb(34,36,41);
  Color fg=!Enabled?Color.FromArgb(175,186,198):ForeColor.GetBrightness()<0.45f?Color.White:ForeColor;
  e.Graphics.Clear(bg);
  if(Width<4||Height<4)return;
  using(var edge=new Pen(Focused&&ShowFocusCues?Color.FromArgb(87,219,203):over&&Enabled?Color.FromArgb(160,134,90):Color.FromArgb(80,76,71)))
    e.Graphics.DrawRectangle(edge,0,0,Width-1,Height-1);
  if(String.IsNullOrEmpty(Text))return;
  var flags=TextFormatFlags.NoPadding|TextFormatFlags.NoPrefix|TextFormatFlags.SingleLine|TextFormatFlags.HorizontalCenter|TextFormatFlags.VerticalCenter;
  using(var tmp=new Bitmap(Width+48,Height+32)){
   using(var g=Graphics.FromImage(tmp)){
    g.Clear(bg);
    TextRenderer.DrawText(g,Text,Font,new Rectangle(0,0,tmp.Width,tmp.Height),fg,bg,flags);
   }
   int x0=tmp.Width,x1=-1,y0=tmp.Height,y1=-1;
   for(int y=0;y<tmp.Height;y++)for(int x=0;x<tmp.Width;x++){
    var c=tmp.GetPixel(x,y);
    if(Math.Abs(c.G-bg.G)+Math.Abs(c.R-bg.R)+Math.Abs(c.B-bg.B)<24)continue;
    x0=Math.Min(x0,x);y0=Math.Min(y0,y);x1=Math.Max(x1,x);y1=Math.Max(y1,y);
   }
   if(x1<x0)return;
   int w=x1-x0+1,h=y1-y0+1;
   if(w>Width-6||h>Height-4){
    TextRenderer.DrawText(e.Graphics,Text,Font,new Rectangle(3,1,Width-6,Height-2),fg,bg,flags|TextFormatFlags.EndEllipsis);
   }else{
    e.Graphics.SetClip(new Rectangle(2,2,Width-4,Height-4));e.Graphics.DrawImageUnscaled(tmp,(Width-w)/2-x0,(Height-h)/2-y0);
   }
  }
 }
}
'@
function RuiText($control){
 if($control -is [Windows.Forms.Label] -or $control -is [Windows.Forms.Button]){
  $control.UseCompatibleTextRendering=$false
  if($control -is [Windows.Forms.Label]){$control.TextAlign='MiddleLeft'}
 }
 if($control -is [Windows.Forms.Button]){
  $control.FlatStyle='Flat';$control.FlatAppearance.BorderSize=1
  $control.Font=RuiFont 13
  $control.TextAlign='MiddleCenter'
  $control.Padding=[Windows.Forms.Padding]::Empty
  $control.Height=25
  $control.FlatAppearance.BorderColor=[Drawing.Color]::FromArgb(64,59,54)
  $control.BackColor=[Drawing.Color]::FromArgb(34,36,41)
  $control.FlatAppearance.MouseOverBackColor=[Drawing.Color]::FromArgb(75,63,53)
  $control.ForeColor=[Drawing.Color]::White
  $control.Cursor='Hand'
 }
}
$f.StartPosition='CenterScreen'
$f.WindowState=[Windows.Forms.FormWindowState]::Normal
$script:initialWindowReady=$false
$f.FormBorderStyle='FixedDialog';$f.MaximizeBox=$false
$f.BackColor=[Drawing.Color]::FromArgb(15,17,19);$f.ForeColor=[Drawing.Color]::White
$f.Font=RuiFont 13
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
$muted=[Drawing.Color]::FromArgb(180,186,194)
$accent=[Drawing.Color]::FromArgb(87,219,203)
function Add-Control([string]$type,[string]$caption,[int]$x,[int]$y,[int]$w,[int]$h){
 $control=if($type -eq 'Button'){New-Object RuiButton}else{New-Object ("Windows.Forms."+$type)}
 $control.Text=$caption
 $control.Location=[System.Drawing.Point]::new($x,$y)
 $control.Size=[System.Drawing.Size]::new($w,$h)
 $control.ForeColor=$f.ForeColor
 $control.BackColor=$f.BackColor
 RuiText $control
 $f.Controls.Add($control)
 return $control
}
function Add-Label([string]$caption,[int]$x,[int]$y,[int]$w,[int]$h=22){
 $l=Add-Control Label $caption $x $y $w $h
 $l.ForeColor=$muted;return $l
}
function Add-Btn([string]$caption,[int]$x,[int]$y,[int]$w,[scriptblock]$action){
 $b=Add-Control Button $caption $x $y $w 34
 $b.FlatStyle='Flat';$b.FlatAppearance.BorderColor=[Drawing.Color]::FromArgb(85,72,60)
 $b.BackColor=[Drawing.Color]::FromArgb(34,36,41);$b.ForeColor=$accent
 $b.Cursor='Hand';$b.FlatAppearance.MouseOverBackColor=[Drawing.Color]::FromArgb(76,59,43)
 RuiText $b;$b.Tag=$action
 $b.Add_Click({param($sender,$eventArgs) try{& $sender.Tag}catch{Status $_.Exception.Message $true}})
 return $b
}
function Style-Input($control){$control.BackColor=[Drawing.Color]::FromArgb(10,11,14);$control.BorderStyle='FixedSingle'}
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
  float h=Height-8,w=Width-6;
  using(var b=new SolidBrush(Enabled?(Checked?Color.FromArgb(48,194,176):Color.FromArgb(82,87,94)):Color.FromArgb(61,74,79))){
   g.FillEllipse(b,3,3,h,h);g.FillRectangle(b,3+h/2,3,w-h,h);g.FillEllipse(b,3+w-h,3,h,h);
  }
  g.FillEllipse(Enabled?Brushes.White:Brushes.LightGray,6+pos*(w-h),6,h-6,h-6);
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
 RuiFrame $dlg
 return $dlg
}
function Element($parent,$type,$txt,$x,$y,$width,$height){
 $el=if($type -eq 'Button'){New-Object RuiButton}else{New-Object ('Windows.Forms.'+$type)};$el.Text=$txt;$el.SetBounds($x,$y,$width,$height)
 $el.BackColor=$parent.BackColor;$el.ForeColor=$parent.ForeColor
 if($type -eq 'Button'){$el.FlatStyle='Flat';$el.FlatAppearance.BorderSize=1;$el.FlatAppearance.BorderColor=[Drawing.Color]::FromArgb(85,72,60);$el.FlatAppearance.MouseOverBackColor=[Drawing.Color]::FromArgb(76,59,43);$el.BackColor=[Drawing.Color]::FromArgb(34,36,41);$el.Cursor='Hand'}
 RuiText $el
 $parent.Controls.Add($el);return $el
}
function Primary($btn){RuiText $btn;$btn.ForeColor=$accent;$btn.Font=RuiFont 13}
$catalog=[ordered]@{
 BiS='Equipo BiS|Listas, alternativas y porcentajes'
 Debuffs='Debuffs|Seguimiento de efectos negativos'
 Farm='Farmeo|Botín y ganancias por sesión'
 Journal='Diario de aventuras|Requiere ForeverDungeonJournal oficial'
 Logs='Registros de combate|Grabación de combates'
 Mail='Correo|Herramientas para el buzón'
 Pockets='Robar|Seguimiento de robos del pícaro'
 Pull='Pull|Cuenta atrás de combate'
 Repair='Reparación|Reparación automática del equipo'
 Roster='Roster|Organización de la banda'
 Stats='Estadísticas|Estadísticas del personaje'
 Wintersaber='Winterspring TIGER GANG|Misiones, Ready y avisos de Winterfall E''ko'
 Trinkets='Abalorios|Gestión de abalorios'
}
$versions=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Engine\modules.json') -Raw|ConvertFrom-Json
function AddonDir {
 $path=$root.Text.Trim().TrimEnd('\')
 if((Split-Path $path -Leaf) -ieq 'AddOns'){return $path}
 return (Join-Path $path 'Interface\AddOns')
}
function Short-Ver($v){
 if(!$v){return '—'}
 return ($v -replace '^v','' -replace '^2\.0\.0-beta','Beta ' -replace '^2\.0\.0-alpha','Alpha ')
}
function Refresh-Rows {
 if(!$script:rows){return}
 $ready=Root-Ready
 $reset=$script:rowRoot -ne $root.Text
 $script:rowRoot=$root.Text
 $active=0;$changes=0
 foreach($n in $script:rows.Keys){
  $r=$script:rows[$n]
  $old=$script:localVersions[$n]
  $new=$script:release.pieces.$n.version
  $has=[bool]$old
  if($reset -or $r.had -ne $has){$r.box.Checked=$has;$r.had=$has}
  $r.box.Enabled=(!$script:job -and $ready -and ($has -or $new))
  $r.old.Text=Short-Ver $old
  $r.new.Text=Short-Ver $new
  $up=$has -and $new -and (VersionKey $new) -gt (VersionKey $old)
  $r.arrow.Visible=$up
  $r.arrow.Enabled=(!$script:job -and $ready)
  $r.new.ForeColor=if($up){$gold}else{$muted}
  if($r.box.Checked){$active++}
  if($has -ne $r.box.Checked){$changes++}
 }
 $installNow.Text=if($changes){'Aplicar cambios'}elseif(Has-ModuleUpdates){'Actualizar'}else{'Al día'}
 $installNow.Enabled=(!$script:job -and $ready -and $active -gt 0 -and $script:release -and ($changes -or (Has-ModuleUpdates)))
 $managerBtn.Visible=[bool]$script:program
 $managerBtn.Enabled=!$script:job
}
function Choose-Modules([string]$one=''){
 if($script:job -or !(Root-Ready)){return}
 if(!$script:release){Start-Task 'check';return}
 $selected=@();$remove=@()
 if($one){$selected=@($one)}
 else{
  foreach($n in $script:rows.Keys){
   $r=$script:rows[$n]
   if($r.box.Checked){$selected+=$n}elseif($r.had){$remove+=$n}
  }
 }
 if(!$selected.Count){return}
 if($remove.Count){
  $msg='Se moverán a la copia de seguridad: '+($remove -join ', ')+'. ¿Continuar?'
  if([Windows.Forms.MessageBox]::Show($f,$msg,'Cambiar módulos','YesNo','Question') -ne 'Yes'){return}
 }
 Start-Task 'modules' @{confirmed=$true;selected=$selected;remove=$remove;remote=$script:release.version}
}
function Manager-Offer($m){
 $script:dialogOpen=$true
 $win=DialogBox 'Actualización del gestor' 340
 try{
  $head=Element $win Label 'Nueva versión de RASPUI Updater' 20 20 560 38
  $head.Font=RuiFont 19 $true
  $info=Element $win Label ('Instalada 1.4.20    →    Disponible '+$m.version) 22 67 550 28
  $info.ForeColor=$accent
  $notesBox=Element $win TextBox '' 22 106 552 147
  $notesBox.Multiline=$true;$notesBox.Height=147;$notesBox.ReadOnly=$true;$notesBox.ScrollBars='Vertical'
  $notesBox.Text=if($m.notes){$m.notes}else{'El gestor se cerrará y se abrirá de nuevo al terminar.'}
  $later=Element $win Button 'Ahora no' 22 284 82 25
  $later.DialogResult='Cancel';$win.CancelButton=$later
  $go=Element $win Button 'Actualizar' 484 284 90 25
  Primary $go
  $go.DialogResult='OK'
  return ($win.ShowDialog($f) -eq 'OK')
 }finally{$win.Dispose();$script:dialogOpen=$false}
}
Add-Type -ReferencedAssemblies 'System.Drawing.dll' -TypeDefinition @'
using System.Drawing;using System.Drawing.Drawing2D;public static class RuiLogo { public static void Draw(Graphics g,int width,int height){var state=g.Save();try{float scale=System.Math.Min(width/512f,height/256f);g.SmoothingMode=SmoothingMode.AntiAlias;g.TranslateTransform((width-512*scale)/2,(height-256*scale)/2);g.ScaleTransform(scale,scale);using(var p=new GraphicsPath()){p.StartFigure();p.AddLine(13,20,61,20);p.AddBezier(61.000f,20.000f,105.000f,20.000f,119.000f,51.000f,119.000f,85.000f);p.AddBezier(119.000f,85.000f,119.000f,110.333f,110.667f,128.333f,94.000f,139.000f);p.AddLine(94,139,122,234);p.AddLine(122,234,82,234);p.AddLine(82,234,56,146);p.AddLine(56,146,50,146);p.AddLine(50,146,50,234);p.AddLine(50,234,13,234);p.CloseFigure();p.StartFigure();p.AddLine(50,52,50,116);p.AddLine(50,116,57,116);p.AddBezier(57.000f,116.000f,73.000f,116.000f,81.000f,105.333f,81.000f,84.000f);p.AddBezier(81.000f,84.000f,81.000f,62.667f,73.000f,52.000f,57.000f,52.000f);p.CloseFigure();using(var brush=new SolidBrush(ColorTranslator.FromHtml("#ffda8b"))){g.FillPath(brush,p);}}
using(var p=new GraphicsPath()){p.StartFigure();p.AddLine(135,21,140,21);p.AddLine(140,21,140,234);p.AddLine(140,234,135,234);p.CloseFigure();using(var brush=new SolidBrush(ColorTranslator.FromHtml("#ad783e"))){g.FillPath(brush,p);}}
using(var p=new GraphicsPath()){p.StartFigure();p.AddLine(154,22,181,22);p.AddBezier(181.000f,22.000f,198.333f,22.000f,207.000f,33.333f,207.000f,56.000f);p.AddBezier(207.000f,56.000f,207.000f,70.667f,203.000f,81.333f,195.000f,88.000f);p.AddLine(195,88,211,150);p.AddLine(211,150,190,150);p.AddLine(190,150,177,93);p.AddLine(177,93,174,93);p.AddLine(174,93,174,150);p.AddLine(174,150,154,150);p.CloseFigure();p.StartFigure();p.AddLine(174,39,174,73);p.AddLine(174,73,179,73);p.AddBezier(179.000f,73.000f,185.667f,73.000f,189.000f,67.333f,189.000f,56.000f);p.AddBezier(189.000f,56.000f,189.000f,44.667f,185.667f,39.000f,179.000f,39.000f);p.CloseFigure();p.StartFigure();p.AddLine(214,150,233,22);p.AddLine(233,22,252,22);p.AddLine(252,22,273,150);p.AddLine(273,150,253,150);p.AddLine(253,150,250,122);p.AddLine(250,122,236,122);p.AddLine(236,122,232,150);p.CloseFigure();p.StartFigure();p.AddLine(238,103,248,103);p.AddLine(248,103,243,64);p.CloseFigure();p.StartFigure();p.AddLine(326,57,308,59);p.AddBezier(308.000f,59.000f,308.000f,45.667f,306.000f,39.000f,302.000f,39.000f);p.AddBezier(302.000f,39.000f,292.000f,39.000f,295.000f,57.000f,301.000f,64.000f);p.AddLine(301,64,315,81);p.AddBezier(315.000f,81.000f,339.000f,109.000f,327.000f,151.000f,302.000f,151.000f);p.AddBezier(302.000f,151.000f,284.667f,151.000f,276.000f,136.333f,276.000f,107.000f);p.AddLine(276,107,294,104);p.AddBezier(294.000f,104.000f,294.000f,121.333f,296.667f,130.000f,302.000f,130.000f);p.AddBezier(302.000f,130.000f,313.000f,130.000f,309.000f,107.000f,301.000f,98.000f);p.AddLine(301,98,288,82);p.AddBezier(288.000f,82.000f,267.000f,58.000f,278.000f,21.000f,302.000f,21.000f);p.AddBezier(302.000f,21.000f,317.333f,21.000f,325.333f,33.000f,326.000f,57.000f);p.CloseFigure();p.StartFigure();p.AddLine(337,22,360,22);p.AddBezier(360.000f,22.000f,378.000f,22.000f,387.000f,34.667f,387.000f,60.000f);p.AddBezier(387.000f,60.000f,387.000f,86.000f,378.000f,99.000f,360.000f,99.000f);p.AddLine(360,99,357,99);p.AddLine(357,99,357,150);p.AddLine(357,150,337,150);p.CloseFigure();p.StartFigure();p.AddLine(357,40,357,78);p.AddLine(357,78,360,78);p.AddBezier(360.000f,78.000f,366.000f,78.000f,369.000f,71.667f,369.000f,59.000f);p.AddBezier(369.000f,59.000f,369.000f,46.333f,366.000f,40.000f,360.000f,40.000f);p.CloseFigure();using(var brush=new SolidBrush(ColorTranslator.FromHtml("#fbfbfd"))){g.FillPath(brush,p);}}
using(var p=new GraphicsPath()){p.StartFigure();p.AddLine(395,18,457,18);p.AddLine(457,18,457,26);p.AddLine(457,26,395,26);p.CloseFigure();p.StartFigure();p.AddLine(473,18,496,18);p.AddLine(496,18,496,26);p.AddLine(496,26,473,26);p.CloseFigure();p.StartFigure();p.AddLine(395,36,417,36);p.AddLine(417,36,417,115);p.AddBezier(417.000f,115.000f,417.000f,124.333f,420.000f,129.000f,426.000f,129.000f);p.AddBezier(426.000f,129.000f,432.000f,129.000f,435.000f,124.333f,435.000f,115.000f);p.AddLine(435,115,435,36);p.AddLine(435,36,457,36);p.AddLine(457,36,457,116);p.AddBezier(457.000f,116.000f,457.000f,140.000f,446.667f,152.000f,426.000f,152.000f);p.AddBezier(426.000f,152.000f,405.333f,152.000f,395.000f,140.000f,395.000f,116.000f);p.CloseFigure();p.StartFigure();p.AddLine(473,36,496,36);p.AddLine(496,36,496,151);p.AddLine(496,151,473,151);p.CloseFigure();using(var brush=new SolidBrush(ColorTranslator.FromHtml("#39ede1"))){g.FillPath(brush,p);}}
using(var p=new GraphicsPath()){p.StartFigure();p.AddLine(156,169,163,169);p.AddLine(163,169,168,211);p.AddLine(168,211,174,169);p.AddLine(174,169,180,169);p.AddLine(180,169,186,211);p.AddLine(186,211,191,169);p.AddLine(191,169,198,169);p.AddLine(198,169,189,231);p.AddLine(189,231,183,231);p.AddLine(183,231,177,191);p.AddLine(177,191,171,231);p.AddLine(171,231,165,231);p.CloseFigure();p.StartFigure();p.AddBezier(217.000f,169.000f,208.333f,169.000f,204.000f,176.667f,204.000f,192.000f);p.AddLine(204,192,204,208);p.AddBezier(204.000f,208.000f,204.000f,224.000f,208.333f,232.000f,217.000f,232.000f);p.AddBezier(217.000f,232.000f,225.667f,232.000f,230.000f,224.000f,230.000f,208.000f);p.AddLine(230,208,230,192);p.AddBezier(230.000f,192.000f,230.000f,176.667f,225.667f,169.000f,217.000f,169.000f);p.CloseFigure();p.StartFigure();p.AddBezier(217.000f,176.000f,221.000f,176.000f,223.000f,181.667f,223.000f,193.000f);p.AddLine(223,193,223,208);p.AddBezier(223.000f,208.000f,223.000f,219.333f,221.000f,225.000f,217.000f,225.000f);p.AddBezier(217.000f,225.000f,213.000f,225.000f,211.000f,219.333f,211.000f,208.000f);p.AddLine(211,208,211,193);p.AddBezier(211.000f,193.000f,211.000f,181.667f,213.000f,176.000f,217.000f,176.000f);p.CloseFigure();p.StartFigure();p.AddLine(236,169,243,169);p.AddLine(243,169,248,211);p.AddLine(248,211,254,169);p.AddLine(254,169,260,169);p.AddLine(260,169,266,211);p.AddLine(266,211,271,169);p.AddLine(271,169,278,169);p.AddLine(278,169,269,231);p.AddLine(269,231,263,231);p.AddLine(263,231,257,191);p.AddLine(257,191,251,231);p.AddLine(251,231,245,231);p.CloseFigure();p.StartFigure();p.AddLine(297,169,316,169);p.AddLine(316,169,316,176);p.AddLine(316,176,304,176);p.AddLine(304,176,304,194);p.AddLine(304,194,314,194);p.AddLine(314,194,314,201);p.AddLine(314,201,304,201);p.AddLine(304,201,304,231);p.AddLine(304,231,297,231);p.CloseFigure();p.StartFigure();p.AddBezier(335.000f,169.000f,326.333f,169.000f,322.000f,176.667f,322.000f,192.000f);p.AddLine(322,192,322,208);p.AddBezier(322.000f,208.000f,322.000f,224.000f,326.333f,232.000f,335.000f,232.000f);p.AddBezier(335.000f,232.000f,343.667f,232.000f,348.000f,224.000f,348.000f,208.000f);p.AddLine(348,208,348,192);p.AddBezier(348.000f,192.000f,348.000f,176.667f,343.667f,169.000f,335.000f,169.000f);p.CloseFigure();p.StartFigure();p.AddBezier(335.000f,176.000f,339.000f,176.000f,341.000f,181.667f,341.000f,193.000f);p.AddLine(341,193,341,208);p.AddBezier(341.000f,208.000f,341.000f,219.333f,339.000f,225.000f,335.000f,225.000f);p.AddBezier(335.000f,225.000f,331.000f,225.000f,329.000f,219.333f,329.000f,208.000f);p.AddLine(329,208,329,193);p.AddBezier(329.000f,193.000f,329.000f,181.667f,331.000f,176.000f,335.000f,176.000f);p.CloseFigure();p.StartFigure();p.AddLine(357,169,367,169);p.AddBezier(367.000f,169.000f,375.000f,169.000f,379.000f,174.333f,379.000f,185.000f);p.AddBezier(379.000f,185.000f,379.000f,192.333f,376.667f,197.333f,372.000f,200.000f);p.AddLine(372,200,381,231);p.AddLine(381,231,373,231);p.AddLine(373,231,365,202);p.AddLine(365,202,364,202);p.AddLine(364,202,364,231);p.AddLine(364,231,357,231);p.CloseFigure();p.StartFigure();p.AddLine(364,176,364,195);p.AddLine(364,195,366,195);p.AddBezier(366.000f,195.000f,370.000f,195.000f,372.000f,191.667f,372.000f,185.000f);p.AddBezier(372.000f,185.000f,372.000f,179.000f,370.000f,176.000f,366.000f,176.000f);p.CloseFigure();p.StartFigure();p.AddLine(389,169,408,169);p.AddLine(408,169,408,176);p.AddLine(408,176,396,176);p.AddLine(396,176,396,194);p.AddLine(396,194,407,194);p.AddLine(407,194,407,201);p.AddLine(407,201,396,201);p.AddLine(396,201,396,224);p.AddLine(396,224,408,224);p.AddLine(408,224,408,231);p.AddLine(408,231,389,231);p.CloseFigure();p.StartFigure();p.AddLine(413,169,420,169);p.AddLine(420,169,427,213);p.AddLine(427,213,434,169);p.AddLine(434,169,441,169);p.AddLine(441,169,430,231);p.AddLine(430,231,424,231);p.CloseFigure();p.StartFigure();p.AddLine(447,169,466,169);p.AddLine(466,169,466,176);p.AddLine(466,176,454,176);p.AddLine(454,176,454,194);p.AddLine(454,194,465,194);p.AddLine(465,194,465,201);p.AddLine(465,201,454,201);p.AddLine(454,201,454,224);p.AddLine(454,224,466,224);p.AddLine(466,224,466,231);p.AddLine(466,231,447,231);p.CloseFigure();p.StartFigure();p.AddLine(475,169,485,169);p.AddBezier(485.000f,169.000f,493.000f,169.000f,497.000f,174.333f,497.000f,185.000f);p.AddBezier(497.000f,185.000f,497.000f,192.333f,494.667f,197.333f,490.000f,200.000f);p.AddLine(490,200,499,231);p.AddLine(499,231,491,231);p.AddLine(491,231,483,202);p.AddLine(483,202,482,202);p.AddLine(482,202,482,231);p.AddLine(482,231,475,231);p.CloseFigure();p.StartFigure();p.AddLine(482,176,482,195);p.AddLine(482,195,484,195);p.AddBezier(484.000f,195.000f,488.000f,195.000f,490.000f,191.667f,490.000f,185.000f);p.AddBezier(490.000f,185.000f,490.000f,179.000f,488.000f,176.000f,484.000f,176.000f);p.CloseFigure();using(var brush=new SolidBrush(ColorTranslator.FromHtml("#fbfbfd"))){g.FillPath(brush,p);}}
}finally{g.Restore(state);}}}
'@
function LogoVector($box){
 $box.Add_Paint({param($source,$paint) [RuiLogo]::Draw($paint.Graphics,$source.ClientSize.Width,$source.ClientSize.Height)})
}
$logo=Add-Control PictureBox '' 12 1 100 40
LogoVector $logo
$installed=Add-Control Label '' 217 24 457 28
$installed.Font=RuiFont 16 $true
$patchLabel=Add-Label '' 218 54 455 40
[void](Add-Label 'CARPETA DE WOW FOREVER' 24 112 520)
$root=Add-Control ComboBox ([string]$c.root) 24 137 510 27
$root.FlatStyle='Flat';$root.BackColor=[Drawing.Color]::FromArgb(10,11,14)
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
$checkNow=Add-Btn 'Buscar ahora' 440 258 171 {Start-Task 'check'}
$autoCheck=SwitchBox $f 'Buscar actualizaciones cada 30 minutos' 626 260 $c.check
[void](Add-Control Label 'Buscar actualizaciones cada 30 minutos' 24 264 405 25)
$autoModules=SwitchBox $f 'Actualizar automáticamente los módulos instalados' 626 294 ($c.autoModules -and $c.check)
[void](Add-Control Label 'Actualizar automáticamente los módulos instalados' 24 298 575 25)
$hourly=SwitchBox $f 'Sincronizar Equipo BiS cada hora' 626 329 $c.hourly
[void](Add-Control Label 'Sincronizar Equipo BiS cada hora' 24 334 415 23)
$syncNow=Add-Btn 'Sincronizar ahora' 440 328 171 {Start-Task 'sync'}
$lastSync=Add-Label '' 24 361 450
$nextSyncLabel=Add-Label '' 24 385 450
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
$verFooter=Add-Label 'Updater 1.4.20' 527 607 149 24
$verFooter.TextAlign='TopRight'
$nodeLink=Add-Control LinkLabel 'Node.js (requisito)' 345 607 170 20
$nodeLink.LinkColor=$accent
$nodeLink.Add_LinkClicked({Start-Process 'https://nodejs.org/'})
. (Join-Path $PSScriptRoot 'Loot.ps1')
$f.SuspendLayout()
$f.ClientSize=[Drawing.Size]::new(408,600)
RuiFrame $f
$logo.Visible=$installed.Visible=$patchLabel.Visible=$available.Visible=$false
$script:rows=[ordered]@{}
$script:pages=@(@(),@())
foreach($item in @($f.Controls)){
 if($item -isnot [Windows.Forms.Label]){continue}
 switch($item.Top){
  112 {$item.SetBounds(12,45,380,23);$item.Text='Carpeta de WoW Forever';$script:pages[0]+=$item}
  264 {$item.SetBounds(12,101,322,32);$script:pages[1]+=$item}
  298 {$item.SetBounds(12,146,322,40);$script:pages[1]+=$item}
  334 {$item.SetBounds(12,198,322,32);$script:pages[1]+=$item}
  421 {$item.SetBounds(12,348,322,39);$script:pages[1]+=$item}
  561 {$item.SetBounds(12,432,380,28);$script:pages[1]+=$item}
 }
}
$root.SetBounds(12,70,289,26)
$pick.SetBounds(306,69,90,25)
$settingsBtn=Add-Btn 'Ajustes' 12 10 189 {Select-RaspuPage (1-$script:pageIndex)}
$settingsBtn.Height=26
$lootButton.SetBounds(207,10,189,26)
$grid=Element $f Panel '' 9 102 390 388
foreach($h in @(@('Módulo',30,143),@('Instalada',173,80),@('Disponible',253,84))){
 $label=Element $grid Label $h[0] $h[1] 0 $h[2] 22
 $label.Font=RuiFont 13 $true;$label.ForeColor=$accent
 if($h[1] -gt 30){$label.TextAlign='MiddleCenter'}
}
$tips=New-Object Windows.Forms.ToolTip
$i=0
foreach($id in $catalog.Keys){
 $n='RASPUI_'+$id
 $info=$catalog[$id].Split('|')
 $line=Element $grid Panel '' 0 (23+28*$i) 390 27
 if($i%2 -eq 0){$line.BackColor=$tile}
 $arrow=Element $line Button '↓' 2 2 24 23
 $arrow.Font=[Drawing.Font]::new('Segoe UI',15,[Drawing.FontStyle]::Bold,[Drawing.GraphicsUnit]::Pixel)
 $arrow.ForeColor=$gold;$arrow.Tag=$n;$arrow.Visible=$false
 $arrow.AccessibleName='Actualizar '+$info[0];$tips.SetToolTip($arrow,$arrow.AccessibleName)
 $arrow.Add_Click({param($src,$ev) Choose-Modules $src.Tag})
 $name=Element $line Label $info[0] 30 0 143 27
 $name.Font=RuiFont 13;$name.AutoEllipsis=$true
 $tips.SetToolTip($name,($info[0]+' · '+$info[1]))
 $old=Element $line Label '—' 173 0 80 27
 $new=Element $line Label '—' 253 0 84 27
 foreach($v in @($old,$new)){$v.Font=RuiFont 13;$v.TextAlign='MiddleCenter'}
 $box=SwitchBox $line $info[0] 346 2 $false
 $box.Size=[Drawing.Size]::new(39,23)
 $script:rows[$n]=@{box=$box;old=$old;new=$new;arrow=$arrow;had=$false}
 $i++
}
foreach($entry in $script:rows.Values){$entry.box.Add_Click({Refresh-Rows})}
$installNow.SetBounds(266,497,130,26)
$checkNow.SetBounds(12,497,110,26)
$script:pages[0]+=@($root,$pick,$grid,$installNow)
$autoCheck.SetBounds(346,102,50,30)
$autoModules.SetBounds(346,151,50,30)
$hourly.SetBounds(346,199,50,30)
$syncNow.SetBounds(274,240,122,25)
$lastSync.SetBounds(12,276,384,30)
$nextSyncLabel.SetBounds(12,307,384,34)
$onStartup.SetBounds(346,352,50,30)
$wowTbcLink.SetBounds(12,400,238,25)
$wowTbcButton.SetBounds(260,400,136,25)
$script:pages[1]+=@($autoCheck,$autoModules,$hourly,$syncNow,$lastSync,$nextSyncLabel,$onStartup,$wowTbcLink,$wowTbcButton)
$nodeLink.SetBounds(12,464,225,25)
$script:pages[1]+=$nodeLink
$status.SetBounds(12,528,384,39);$status.Font=RuiFont 13
$status.AutoEllipsis=$true
$progressBar.SetBounds(10,568,388,3)
$verFooter.SetBounds(195,573,201,23);$verFooter.TextAlign='MiddleRight';$verFooter.ForeColor=$muted
$managerBtn=Add-Btn '↓ Actualizar Updater' 12 573 167 {
 $m=$script:program
 if($m -and (Manager-Offer $m)){Start-Task manager @{version=$m.version;digest=$m.file.digest}}
}
$managerBtn.Height=23;$managerBtn.Visible=$false;$managerBtn.ForeColor=$gold
function Select-RaspuPage([int]$index){
 $script:pageIndex=$index
 for($j=0;$j -lt 2;$j++){foreach($ctl in $script:pages[$j]){$ctl.Visible=($index -eq $j)}}
 $settingsBtn.Text=if($index){'Volver'}else{'Ajustes'}
}
Select-RaspuPage 0
$f.ResumeLayout($true)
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
$menu.Font=$f.Font;$menu.ShowImageMargin=$false
$menu.BackColor=$f.BackColor
foreach($mi in $menu.Items){$mi.BackColor=$f.BackColor;$mi.ForeColor=$accent}
$tray.ContextMenuStrip=$menu
$tray.Add_DoubleClick({Show-Main})
$tray.Add_BalloonTipClicked({Show-Main})
foreach($control in @($hourly,$autoCheck,$autoModules,$onStartup)){
 $control.Add_CheckedChanged({
  try{
   if($hourly.Checked -and !$c.hourly){$script:nextSyncAt=Get-Date}
   if(!$autoCheck.Checked -and $autoModules.Checked){$autoModules.Checked=$false;return}
   if(($autoCheck.Checked -and !$c.check) -or ($autoModules.Checked -and !$c.autoModules)){$script:nextCheck=Get-Date}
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
 try{Invoke-LootTick}catch{Set-LootInfo 'Consulta interrumpida. Revisa Node.js y la conexión. Se mantiene la copia local.'}
 Poll-Task
 if($script:quitting -or $exitSignal.WaitOne(0)){return}
 if(!$script:job){
  Read-Detection
  if($c.hourly -and $script:hasBis -and (Root-Ready) -and (Get-Date) -ge $script:nextSyncAt){Start-Task 'sync' @{} $true}
  elseif($c.check -and (Get-Date) -ge $script:nextCheck){Start-Task 'check' @{} $true}
 }
 Update-Controls
 }catch{
  $script:nextCheck=(Get-Date).AddMinutes(30)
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
