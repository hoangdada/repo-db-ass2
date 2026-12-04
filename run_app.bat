@echo off
setlocal
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\run_app.ps1"
set "EXIT_CODE=%ERRORLEVEL%"
if not "%EXIT_CODE%"=="0" if /i not "%CI%"=="true" if "%NO_PAUSE%"=="" pause
exit /b %EXIT_CODE%
