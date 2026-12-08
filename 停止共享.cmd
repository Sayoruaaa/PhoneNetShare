@echo off
setlocal
chcp 936 >nul
set "HERE=%~dp0"
set "PATH=%HERE%platform-tools;%PATH%"
set "G=%HERE%gnirehtet\gnirehtet-rust-win64"
set "TMP=%HERE%tmp"
set "TEMP=%HERE%tmp"
if not exist "%TEMP%" mkdir "%TEMP%" >nul 2>&1
set "ADB_TRACE="
set "ADB_LOG_PATH=%TEMP%\adb.log"

echo ==========================================================
echo   正在关闭手机上的隧道 ...
echo ==========================================================
echo.
cd /d "%G%"
"%G%\gnirehtet.exe" stop
taskkill /im gnirehtet.exe /f >nul 2>&1
"%HERE%platform-tools\adb.exe" kill-server >nul 2>&1
echo.
echo   已停止。手机上的 VPN 图标应该消失了。
pause