@echo off
setlocal

where node.exe >nul 2>&1
if errorlevel 1 goto :missing_runtime
where npm.cmd >nul 2>&1
if errorlevel 1 goto :missing_runtime
node -e "if (Number(process.versions.node.split('.')[0]) < 22) process.exit(1)"
if errorlevel 1 goto :missing_runtime

pushd "%~dp0app" || goto :missing_app
call npm.cmd ls --all --silent >nul 2>&1
if errorlevel 1 (
    echo Installing app dependencies from package-lock.json...
    call npm.cmd ci --no-audit --no-fund
    if errorlevel 1 goto :app_error
)

call npm.cmd start
set "EXIT_CODE=%ERRORLEVEL%"
popd
goto :finish

:app_error
set "EXIT_CODE=%ERRORLEVEL%"
popd
goto :finish

:missing_runtime
echo BK-LMS requires Node.js 22 or later and npm on PATH.
set "EXIT_CODE=1"
goto :finish

:missing_app
echo Could not open the BK-LMS application directory.
set "EXIT_CODE=1"

:finish
if "%EXIT_CODE%"=="0" exit /b 0
if /i not "%CI%"=="true" if "%NO_PAUSE%"=="" pause
exit /b %EXIT_CODE%
