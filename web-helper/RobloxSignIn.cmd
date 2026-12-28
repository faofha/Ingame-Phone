@echo off
rem Opens the Chrome of the web helper as a normal window, so you can sign in to Roblox. The helper then uses the same folder.
cd /d "%~dp0"
set CHROME=
for %%D in ("%ProgramFiles%" "%ProgramFiles(x86)%" "%LocalAppData%") do if exist "%%~D\Google\Chrome\Application\chrome.exe" set "CHROME=%%~D\Google\Chrome\Application\chrome.exe"
if not defined CHROME (echo Google Chrome was not found on this PC. & pause & exit /b 1)
echo Sign in to Roblox in the window that opens, then CLOSE that window.
echo.
echo What Chrome keeps is in the folder "profile-chrome" here. It holds your sign-in: never send that folder to anyone.
start "" /wait "%CHROME%" --user-data-dir="%~dp0profile-chrome" --no-first-run --no-default-browser-check https://www.roblox.com/login
echo.
echo Done. On the phone, open Roblox (or tap Try again).
timeout /t 5 >nul
