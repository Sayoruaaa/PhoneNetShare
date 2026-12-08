@echo off
setlocal
chcp 936 >nul
set "HERE=%~dp0"
set "PATH=%HERE%platform-tools;%PATH%"
set "G=%HERE%gnirehtet\gnirehtet-rust-win64"
set "ADB=%HERE%platform-tools\adb.exe"
set "PKG=com.genymobile.gnirehtet"
set "DNS="

rem ---- 隔离外部的 adb 环境变量 ----
rem 有些工具会把 ADB_LOG_PATH 指到一个没权限写的 adb.log，
rem 导致 adb 一启动就 FATAL 退出（could not read ok from ADB Server）。
set "TMP=%HERE%tmp"
set "TEMP=%HERE%tmp"
if not exist "%TEMP%" mkdir "%TEMP%" >nul 2>&1
set "ADB_TRACE="
set "ADB_LOG_PATH=%TEMP%\adb.log"

echo ==========================================================
echo   Gnirehtet - 让手机使用这台电脑的有线网络
echo ==========================================================
echo.

echo [1/4] 正在寻找手机 ...
"%ADB%" kill-server >nul 2>&1
"%ADB%" start-server >nul 2>&1
set "TRIES=0"
:waitloop
"%ADB%" get-state 2>nul | findstr /x "device" >nul
if not errorlevel 1 goto phoneok
set /a TRIES+=1
if %TRIES% geq 5 goto phonefail
echo       还没识别到，重试 %TRIES%/5 ...
timeout /t 2 >nul
goto waitloop

:phonefail
echo       失败：USB 上看不到手机。
echo.
echo       ---- adb devices 的真实输出 ----
"%ADB%" devices 2>&1 | findstr /v /c:"daemon"
echo       --------------------------------
echo.
echo       请检查：
echo        1. 换一根能传数据的线（只能充电的线一定不行）
echo        2. 手机下拉通知，USB 用途选「传输文件 / MTP」
echo        3. 开发者选项里「USB 调试」打开
echo        4. 手机弹出「允许 USB 调试吗」，点「允许」
echo        5. 小米还要开「USB 安装」和「USB 调试(安全设置)」
echo.
pause
exit /b 1

:phoneok
echo       手机已连接
echo.

echo [2/4] 自动挑一个本机能用的 DNS ...
for /f "usebackq delims=" %%i in (`powershell -NoProfile -ExecutionPolicy Bypass -File "%HERE%getdns.ps1" 2^>nul`) do set "DNS=%%i"
if not defined DNS set "DNS=223.5.5.5,119.29.29.29"
echo       DNS = %DNS%
echo.

echo [3/4] 加电池白名单，防止小米把隧道杀掉 ...
"%ADB%" shell dumpsys deviceidle whitelist +%PKG% >nul 2>&1
"%ADB%" shell cmd appops set %PKG% RUN_IN_BACKGROUND allow >nul 2>&1
echo       完成
echo.

taskkill /im gnirehtet.exe /f >nul 2>&1

echo [4/4] 启动隧道 ...
echo       手机若弹出 VPN 申请，点「确定」
echo       不要关闭这个窗口（关掉 = 断开），按 Ctrl+C 停止
echo.
"%G%\gnirehtet.exe" run -d %DNS%

echo.
echo       隧道已停止。
echo       如果还是打不开网页，双击同目录的 诊断.cmd，把文字发给我。
pause