@echo off
setlocal
chcp 65001 >nul
pushd "%~dp0" || exit /b 1
powershell -NoProfile -ExecutionPolicy Bypass -File "scripts\reset_db.ps1" %*
set "EXIT_CODE=%ERRORLEVEL%"
popd
if not "%CI%"=="true" if "%NO_PAUSE%"=="" pause
exit /b %EXIT_CODE%
