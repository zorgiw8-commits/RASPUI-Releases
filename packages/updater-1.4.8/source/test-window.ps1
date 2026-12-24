$ErrorActionPreference='Stop'
Add-Type @'
using System;
namespace Windows.Forms {
 public enum FormWindowState { Normal, Minimized, Maximized }
}
public class TestForm {
 public Windows.Forms.FormWindowState WindowState {get;set;}
 public bool ShowInTaskbar {get;set;}
 public bool Visible {get;set;}
 public bool IsDisposed {get;set;}
 public bool Activated {get;set;}
 public Action Pending {get;set;}
 public void Show(){Visible=true;}
 public void Hide(){Visible=false;}
 public void BringToFront(){}
 public void Activate(){Activated=true;}
 public object BeginInvoke(Action action){Pending=action;return null;}
}
'@
$t=$null;$e=$null
$ast=[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot 'extracted/RASPUI-Updater.ps1'),[ref]$t,[ref]$e)
if($e){throw $e}
$fn=$ast.Find({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Show-Main'},$true)
. ([scriptblock]::Create($fn.Extent.Text))
$shown=$ast.Find({param($n) $n -is [System.Management.Automation.Language.InvokeMemberExpressionAst] -and $n.Member.Value -eq 'Add_Shown'},$true).Arguments[0].ScriptBlock.GetScriptBlock()
$resize=$ast.Find({param($n) $n -is [System.Management.Automation.Language.InvokeMemberExpressionAst] -and $n.Member.Value -eq 'Add_Resize'},$true).Arguments[0].ScriptBlock.GetScriptBlock()
function Save-UI {}
function Update-Controls {}
function Start-Detection {}
function Write-Activity {}
$timer=[pscustomobject]@{}
$timer|Add-Member ScriptMethod Start {}
$script:quitting=$false
$script:initialWindowReady=$false
$Auto=$false;$f=[TestForm]::new();$f.Visible=$true;$f.WindowState='Minimized'
& $resize
if(!$f.Visible){throw 'Initial resize incorrectly hid the window'}
. $shown
if(!$f.Pending){throw 'Missing deferred show'}
$f.Pending.Invoke()
if(!$f.Visible -or !$f.Activated -or $f.WindowState -ne 'Normal' -or !$f.ShowInTaskbar){throw 'Manual startup not restored'}
$f.WindowState='Minimized';& $resize
if($f.Visible){throw 'Manual minimize no longer hides'}
Show-Main
if(!$f.Visible -or $f.WindowState -ne 'Normal'){throw 'Tray restore failed'}
$Auto=$true;$script:initialWindowReady=$false;$f=[TestForm]::new();$f.Visible=$true
. $shown
if($f.Visible -or $f.Pending){throw 'Automatic startup must remain hidden'}
'PASS: manual restore, deferred initial resize, manual minimization, tray restore, auto startup'
