@echo off
chcp 65001 >nul
pushd "%~dp0"

set "TARGET=%~1"
if "%TARGET%"=="" set "TARGET=all"

set "EXTRA_ARG="
set "NO_PAUSE="
if /I "%~2"=="-CheckOnly" set "EXTRA_ARG=-CheckOnly"
if /I "%~2"=="--no-pause" set "NO_PAUSE=1"
if /I "%~3"=="--no-pause" set "NO_PAUSE=1"

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0packaging\build_release.ps1" -Target %TARGET% %EXTRA_ARG%
set "ERR=%ERRORLEVEL%"

if %ERR% NEQ 0 (
    echo.
    echo [错误] 打包失败，错误码: %ERR%
    if not defined NO_PAUSE pause
    popd
    exit /b %ERR%
)

if not defined NO_PAUSE (
    echo.
    pause
)
popd
