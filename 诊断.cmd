@echo off
setlocal
chcp 936 >nul
set "HERE=%~dp0"
set "PATH=%HERE%platform-tools;%PATH%"
set "ADB=%HERE%platform-tools\adb.exe"
set "PKG=com.genymobile.gnirehtet"

set "TMP=%HERE%tmp"
set "TEMP=%HERE%tmp"
if not exist "%TEMP%" mkdir "%TEMP%" >nul 2>&1

echo ==========================================================
echo   诊断信息 - 请把下面全部文字复制发给我
echo ==========================================================
echo.

echo [0] 和 adb 有关的环境变量（这个是关键）
set ADB
echo.

echo [0b] 那个坏掉的 adb.log 还在不在
if exist "%LOCALAPPDATA%\Temp\adb.log" (echo       YES) else (echo       NO)
echo.

echo [1] adb 是否看到手机
"%ADB%" kill-server >nul 2>&1
set "ADB_TRACE="
set "ADB_LOG_PATH=%TEMP%\adb.log"
"%ADB%" start-server >nul 2>&1
"%ADB%" devices -l 2>&1 | findstr /v /c:"daemon"
echo.

echo [2] App 是否装着
"%ADB%" shell "pm list packages | grep genymobile" 2>&1
echo.

echo [3] VPN 授权状态
"%ADB%" shell "cmd appops get %PKG% ACTIVATE_VPN" 2>&1
echo.

echo [4] 电池白名单
"%ADB%" shell "dumpsys deviceidle whitelist | grep -i gnirehtet" 2>&1
echo.

echo [5] 手机上的隧道接口（有 tun0 才算在跑）
"%ADB%" shell "ip -o addr show tun0 2>&1 | head -1" 2>&1
echo.

echo [6] 电脑上的转发端口 31416
netstat -ano | findstr ":31416"
echo.

echo [7] 本机可用的 DNS
powershell -NoProfile -ExecutionPolicy Bypass -File "%HERE%getdns.ps1"
echo.

echo [8] 从手机直接测速
"%ADB%" shell "curl -s -m 15 -o /dev/null -w 'baidu=%%{http_code} %%{time_total}s' http://www.baidu.com" 2>&1
echo.
"%ADB%" shell "curl -s -m 15 -o /dev/null -w 'bing=%%{http_code} %%{time_total}s' https://www.bing.com" 2>&1
echo.
echo ==========================================================
pause