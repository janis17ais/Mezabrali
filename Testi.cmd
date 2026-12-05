@echo off
cd /d "%~dp0"
"runtime\Godot_v4.7.2-stable_win64_console.exe" --headless --path "%~dp0project" -- --test
set "test_result=%errorlevel%"
echo.
echo Testu procesa izejas kods: %test_result%
pause
exit /b %test_result%
