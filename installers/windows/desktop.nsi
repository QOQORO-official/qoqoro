; QOQORO for Windows: the installer of the Desktop and the Desktop + Server edition.
; For the person who runs it, without administrator rights.
;   makensis -DEDITION="Desktop" -DSOURCE=<folder> -DOUT=<setup.exe> -DVERSION=1.5.0 -DICON=<qoqoro.ico> desktop.nsi
Unicode true
!include MUI2.nsh
!include LogicLib.nsh
!include x64.nsh

Name "QOQORO"
OutFile "${OUT}"
InstallDir "$LOCALAPPDATA\Programs\QOQORO"
InstallDirRegKey HKCU "Software\QOQORO" "InstallDir"
RequestExecutionLevel user
SetCompressor /SOLID lzma
BrandingText "QOQORO ${EDITION} ${VERSION}"
VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "QOQORO"
VIAddVersionKey "FileDescription" "QOQORO ${EDITION} Setup"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "CompanyName" "QOQORO"
VIAddVersionKey "LegalCopyright" "QOQORO"

!define MUI_ICON "${ICON}"
!define MUI_UNICON "${ICON}"
!define MUI_ABORTWARNING
!define MUI_FINISHPAGE_RUN "$INSTDIR\QOQORO.exe"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"
!insertmacro MUI_LANGUAGE "Japanese"

LangString WebView ${LANG_ENGLISH} "Getting Microsoft Edge WebView2, which QOQORO's window needs..."
LangString WebView ${LANG_JAPANESE} "QOQOROのウィンドウに必要なMicrosoft Edge WebView2を取得しています..."
LangString Stays ${LANG_ENGLISH} "Your notes stay where they are (Documents\QOQORO)."
LangString Stays ${LANG_JAPANESE} "ノートはそのまま残ります（ドキュメント\QOQORO）。"
LangString Only64 ${LANG_ENGLISH} "QOQORO needs a 64-bit Windows."
LangString Only64 ${LANG_JAPANESE} "QOQOROには64ビット版のWindowsが必要です。"

!macro Quit
  ; The one that runs closes itself, and asks about changes that are not saved.
  ${If} ${FileExists} "$INSTDIR\QOQORO.exe"
    nsExec::Exec '"$INSTDIR\QOQORO.exe" --quit'
    Pop $0
    Sleep 2500
  ${EndIf}
  nsExec::Exec 'taskkill /IM QOQORO.exe'
  Pop $0
  Sleep 800
!macroend

Function .onInit
  ${IfNot} ${RunningX64}
    MessageBox MB_ICONSTOP "$(Only64)"
    Abort
  ${EndIf}
  !insertmacro MUI_LANGDLL_DISPLAY
FunctionEnd

Section "QOQORO"
  !insertmacro Quit
  RMDir /r "$INSTDIR\web"
  SetOutPath "$INSTDIR"
  File /r /x portable.txt "${SOURCE}\*.*"
  WriteRegStr HKCU "Software\QOQORO" "InstallDir" "$INSTDIR"
  CreateShortcut "$SMPROGRAMS\QOQORO.lnk" "$INSTDIR\QOQORO.exe"
  CreateShortcut "$DESKTOP\QOQORO.lnk" "$INSTDIR\QOQORO.exe"
  WriteUninstaller "$INSTDIR\Uninstall QOQORO.exe"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\QOQORO" "DisplayName" "QOQORO"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\QOQORO" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\QOQORO" "Publisher" "QOQORO"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\QOQORO" "DisplayIcon" "$INSTDIR\QOQORO.exe"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\QOQORO" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\QOQORO" "UninstallString" '"$INSTDIR\Uninstall QOQORO.exe"'
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\QOQORO" "QuietUninstallString" '"$INSTDIR\Uninstall QOQORO.exe" /S'
  WriteRegDWORD HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\QOQORO" "NoModify" 1
  WriteRegDWORD HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\QOQORO" "NoRepair" 1
  WriteRegDWORD HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\QOQORO" "EstimatedSize" 52000

  ; Windows 11 and an updated Windows 10 have WebView2.
  ReadRegStr $0 HKLM "SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}" "pv"
  ${If} $0 == ""
    ReadRegStr $0 HKCU "Software\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}" "pv"
  ${EndIf}
  ${If} $0 == ""
    DetailPrint "$(WebView)"
    nsExec::ExecToLog `powershell -NoProfile -ExecutionPolicy Bypass -Command "$$ProgressPreference='SilentlyContinue'; $$f=Join-Path $$env:TEMP 'MicrosoftEdgeWebview2Setup.exe'; Invoke-WebRequest 'https://go.microsoft.com/fwlink/p/?LinkId=2124703' -OutFile $$f -UseBasicParsing; if ((Get-AuthenticodeSignature $$f).SignerCertificate.Subject -like '*O=Microsoft Corporation*') { Start-Process $$f -ArgumentList '/silent','/install' -Wait }"`
    Pop $0
  ${EndIf}
SectionEnd

Function un.onInit
  !insertmacro MUI_UNGETLANGUAGE
FunctionEnd

Section "Uninstall"
  !insertmacro Quit
  Delete "$SMPROGRAMS\QOQORO.lnk"
  Delete "$DESKTOP\QOQORO.lnk"
  RMDir /r "$INSTDIR\web"
  RMDir /r "$INSTDIR\library"
  RMDir /r "$INSTDIR\plugins"
  RMDir /r "$INSTDIR\samples"
  RMDir /r "$INSTDIR\behind-nginx"
  Delete "$INSTDIR\QOQORO.exe"
  Delete "$INSTDIR\qoqoro-web.exe"
  Delete "$INSTDIR\edition.txt"
  Delete "$INSTDIR\README.txt"
  Delete "$INSTDIR\LICENSE.txt"
  Delete "$INSTDIR\THIRD-PARTY-NOTICES.txt"
  Delete "$INSTDIR\Uninstall QOQORO.exe"
  RMDir "$INSTDIR"
  DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "QOQORO"
  DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\QOQORO"
  DeleteRegKey HKCU "Software\QOQORO"
  DetailPrint "$(Stays)"
SectionEnd
