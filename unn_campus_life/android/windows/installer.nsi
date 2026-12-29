; Makes the Windows installer: makensis -DEXE=<exported game.exe> -DOUT=<Setup.exe> windows/installer.nsi
Unicode true
Target amd64-unicode
SetCompressor /SOLID lzma
Name "UNN Campus Life"
OutFile "${OUT}"
RequestExecutionLevel user ; installs for this person only, so no administrator password is asked
InstallDir "$LOCALAPPDATA\Programs\UNN Campus Life"
!include MUI2.nsh
!define MUI_ICON "${ICO}"
!define MUI_UNICON "${ICO}"
!define MUI_FINISHPAGE_RUN "$INSTDIR\UNN Campus Life.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Play now"
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"
!define KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\UNNCampusLife"
Section
  SetOutPath "$INSTDIR"
  File "/oname=UNN Campus Life.exe" "${EXE}"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateShortcut "$DESKTOP\UNN Campus Life.lnk" "$INSTDIR\UNN Campus Life.exe"
  CreateShortcut "$SMPROGRAMS\UNN Campus Life.lnk" "$INSTDIR\UNN Campus Life.exe"
  WriteRegStr HKCU "${KEY}" "DisplayName" "UNN Campus Life"
  WriteRegStr HKCU "${KEY}" "DisplayVersion" "0.10.0"
  WriteRegStr HKCU "${KEY}" "DisplayIcon" "$INSTDIR\UNN Campus Life.exe"
  WriteRegStr HKCU "${KEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
SectionEnd
Section Uninstall
  Delete "$INSTDIR\UNN Campus Life.exe"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
  Delete "$DESKTOP\UNN Campus Life.lnk"
  Delete "$SMPROGRAMS\UNN Campus Life.lnk"
  DeleteRegKey HKCU "${KEY}"
SectionEnd
