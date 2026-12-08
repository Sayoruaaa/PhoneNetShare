@echo off
chcp 936 >nul
pushd "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0speedtest.ps1"
popd
echo.
pause