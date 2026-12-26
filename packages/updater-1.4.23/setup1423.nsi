Unicode true
RequestExecutionLevel admin
Name "RASPUI Updater"
OutFile "RASPUI_Updater_Setup_v1.4.23.exe"
InstallDir "$PROGRAMFILES32\RASPUI Updater"
!define KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\RASPUIUpdaterNSIS"

SetCompressor /SOLID lzma
!include MUI2.nsh
!include LogicLib.nsh
!include Sections.nsh
!define MUI_ICON "icon.ico"
!define MUI_UNICON "icon.ico"
!define MUI_WELCOMEFINISHPAGE_BITMAP "side.bmp"
!define MUI_HEADERIMAGE
!define MUI_HEADERIMAGE_RIGHT
!define MUI_HEADERIMAGE_BITMAP "head.bmp"
!define MUI_WELCOMEPAGE_TITLE "Bienvenido a RASPUI Updater"
!define MUI_WELCOMEPAGE_TEXT "El asistente instalará el gestor en este equipo.$\r$\n$\r$\nEl gestor solo descargará RASPUI y los módulos que elijas al confirmar la instalación. El addon requiere Node.js 22 o superior.$\r$\n$\r$\nAl pulsar Instalar se cerrará RASPUI Updater. Guarda tus cambios antes de continuar."
!insertmacro MUI_PAGE_WELCOME
!define MUI_PAGE_CUSTOMFUNCTION_LEAVE CheckDir
!define MUI_DIRECTORYPAGE_TEXT_TOP "Elige la carpeta del gestor. Pulsa Examinar para cambiarla. La carpeta de WoW se elige después, dentro del gestor."
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_RUN "$INSTDIR\RASPUI-Updater.exe"
!define MUI_FINISHPAGE_RUN_FUNCTION OpenManager
!define MUI_FINISHPAGE_RUN_TEXT "Abrir RASPUI Updater"
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Spanish"
Function OpenManager
 ; Use the normal-window Start menu shortcut via the interactive user shell.
 SetShellVarContext all
 Exec '"$WINDIR\explorer.exe" "$SMPROGRAMS\RASPUI Updater.lnk"'
FunctionEnd
!include FileFunc.nsh
Var upgrade
Function .onInit
 ReadRegStr $1 HKLM "${KEY}" "InstallLocation"
 StrCmp $1 "" +2
 StrCpy $INSTDIR "$1"
 ${GetParameters} $0
 ClearErrors
 ${GetOptions} $0 "/UPGRADE" $2
 IfErrors done
 StrCmp $1 "" invalid
 IfFileExists "$1\RASPUI-Updater.exe" 0 invalid
 StrCpy $upgrade "1"
 SetSilent silent
 Goto done
 invalid:
 MessageBox MB_ICONSTOP "No se encontró la instalación del gestor."
 Abort
 done:
FunctionEnd
Function CloseManager
 InitPluginsDir
 SetOutPath "$PLUGINSDIR"
 File /oname=close141.ps1 "close141.ps1"
 ReadRegStr $6 HKLM "${KEY}" "InstallLocation"
 retry:
 DetailPrint "Cerrando RASPUI Updater y esperando las tareas activas…"
 nsExec::ExecToStack '"$SYSDIR\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "$PLUGINSDIR\close141.ps1" -Destination "$INSTDIR" -Previous "$6"'
 Pop $7
 Pop $8
 StrCmp $7 "0" done
 DetailPrint "$8"
 MessageBox MB_RETRYCANCEL|MB_ICONEXCLAMATION "No se pudo confirmar el cierre del gestor. Termina cualquier tarea activa, elige Salir en la bandeja y pulsa Reintentar." /SD IDCANCEL IDRETRY retry
 Abort
 done:
 ClearErrors
FunctionEnd
Function WaitForExit
 StrCpy $3 0
 loopWait:
 IfFileExists "$INSTDIR\RASPUI-Updater.exe" 0 ready
 System::Call 'kernel32::CreateFileW(w "$INSTDIR\RASPUI-Updater.exe",i 0x40000000,i 0,p 0,i 3,i 0,p 0)p.r4'
 StrCmp $4 -1 locked
 System::Call 'kernel32::CloseHandle(p r4)'
 Goto ready
 locked:
 IntOp $3 $3 + 1
 Sleep 250
 IntCmp $3 60 blocked loopWait blocked
 blocked:
 MessageBox MB_ICONEXCLAMATION "El gestor está en uso. Ciérralo desde el icono junto al reloj. Se conserva la versión instalada."
 Abort
 ready:
 ClearErrors
FunctionEnd
Function .onInstSuccess
 StrCmp $upgrade "1" 0 done
 Call OpenManager
 done:
FunctionEnd
Function CheckDir
 ReadRegStr $0 HKLM "${KEY}" "InstallLocation"
 StrCmp $INSTDIR $0 ok
 IfFileExists "$INSTDIR\*.*" 0 ok
 FindFirst $1 $2 "$INSTDIR\*.*"
 loop:
 StrCmp $2 "" close
 StrCmp $2 "." skip
 StrCmp $2 ".." skip
 FindClose $1
 MessageBox MB_ICONEXCLAMATION "Elige una carpeta vacía para RASPUI Updater."
 Abort
 skip:
 FindNext $1 $2
 Goto loop
 close:
 FindClose $1
 ok:
FunctionEnd
Section "RASPUI Updater 1.4.23" core
 SectionIn RO
 SetShellVarContext all
 Call CloseManager
 Call WaitForExit
 SetOutPath "$INSTDIR"
 File /r "v1423\*.*"
 ReadRegStr $6 HKLM "${KEY}" "InstallLocation"
 StrCmp $6 $INSTDIR 0 +2
 Delete "$INSTDIR\Engine\Base.zip"
 WriteUninstaller "$INSTDIR\Desinstalar.exe"
 WriteRegStr HKLM "${KEY}" "DisplayName" "RASPUI Updater"
 WriteRegStr HKLM "${KEY}" "DisplayVersion" "1.4.23"
 WriteRegStr HKLM "${KEY}" "Publisher" "RASPUI"
 WriteRegStr HKLM "${KEY}" "InstallLocation" "$INSTDIR"
 WriteRegStr HKLM "${KEY}" "DisplayIcon" "$INSTDIR\RASPUI-Updater.exe"
 WriteRegStr HKLM "${KEY}" "UninstallString" '"$INSTDIR\Desinstalar.exe"'
 CreateShortcut "$SMPROGRAMS\RASPUI Updater.lnk" "$INSTDIR\RASPUI-Updater.exe" "" "$INSTDIR\RASPUI.ico" 0 SW_SHOWNORMAL
 StrCmp $upgrade "1" skipLinks
 Delete "$DESKTOP\RASPUI Updater.lnk"
 SetShellVarContext current
 Delete "$SMSTARTUP\RASPUI Updater.lnk"
 skipLinks:
SectionEnd
Section "Acceso directo en el escritorio" desk
 StrCmp $upgrade "1" skipdesk
 SetShellVarContext all
 CreateShortcut "$DESKTOP\RASPUI Updater.lnk" "$INSTDIR\RASPUI-Updater.exe" "" "$INSTDIR\RASPUI.ico" 0
 skipdesk:
SectionEnd
Section /o "Iniciar con Windows" boot
 StrCmp $upgrade "1" skipboot
 SetShellVarContext current
 CreateShortcut "$SMSTARTUP\RASPUI Updater.lnk" "$INSTDIR\RASPUI-Updater.exe" "--auto" "$INSTDIR\RASPUI.ico" 0
 skipboot:
SectionEnd
Section "Uninstall"
 SetShellVarContext all
 ReadRegStr $0 HKLM "${KEY}" "InstallLocation"
 StrCmp $INSTDIR $0 +2
 Abort
 Delete "$SMPROGRAMS\RASPUI Updater.lnk"
 Delete "$DESKTOP\RASPUI Updater.lnk"
 SetShellVarContext current
 Delete "$SMSTARTUP\RASPUI Updater.lnk"
 !include "removeTiger.nsh"
 Delete "$INSTDIR\Desinstalar.exe"
 RMDir "$INSTDIR"
 DeleteRegKey HKLM "${KEY}"
SectionEnd
