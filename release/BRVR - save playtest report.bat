@echo off
rem Buckshot Roulette VR: saves a playtest report (logs, VR settings, crash entries) to the Desktop without starting the game.
rem Use it when the game crashes at start or will not start. Inside the game: pause menu > GAME > Playtest report > Save report.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0vr_mod\save_report.ps1"
echo.
pause
