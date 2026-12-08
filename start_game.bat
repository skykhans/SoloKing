@echo off
chcp 65001 >nul
pushd "%~dp0"

where Godot_v4.7.2-stable_win64.exe >nul 2>&1
if %ERRORLEVEL%==0 (
    start "" Godot_v4.7.2-stable_win64.exe --path .
    goto :done
)

if exist "%LOCALAPPDATA%\Microsoft\WindowsApps\Godot_v4.7.2-stable_win64.exe" (
    start "" "%LOCALAPPDATA%\Microsoft\WindowsApps\Godot_v4.7.2-stable_win64.exe" --path .
    goto :done
)

echo 未找到 Godot_v4.7.2-stable_win64.exe，请确认已安装或将其加入 PATH。
pause

:done
popd
