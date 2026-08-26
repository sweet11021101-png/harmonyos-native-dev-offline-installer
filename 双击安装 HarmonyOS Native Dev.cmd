@echo off
setlocal
chcp 65001 >nul
title HarmonyOS Native Dev Offline Installer
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install-HarmonyOSNativeDev.ps1"
set "INSTALL_EXIT=%ERRORLEVEL%"
echo.
if "%INSTALL_EXIT%"=="0" (
  echo Installation step completed. Follow the instructions shown above.
) else (
  echo Installation did not complete. Send a screenshot of this window to the package owner.
)
echo.
pause
exit /b %INSTALL_EXIT%
