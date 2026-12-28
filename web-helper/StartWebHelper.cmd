@echo off
rem Builds the helper from WebHelper.cs with the compiler that comes with Windows, then starts it.
cd /d "%~dp0"
set FX=%WINDIR%\Microsoft.NET\Framework64\v4.0.30319
"%FX%\csc.exe" /nologo /optimize /unsafe /platform:x64 /nowarn:4014,1998 /out:WebHelper.exe /r:System.Web.Extensions.dll /r:System.Drawing.dll /r:System.Runtime.dll /r:System.Runtime.WindowsRuntime.dll /r:System.Runtime.InteropServices.WindowsRuntime.dll /r:%WINDIR%\System32\WinMetadata\Windows.Foundation.winmd /r:%WINDIR%\System32\WinMetadata\Windows.Media.winmd /r:%WINDIR%\System32\WinMetadata\Windows.Storage.winmd /r:%WINDIR%\System32\WinMetadata\Windows.Graphics.winmd WebHelper.cs
if errorlevel 1 (echo. & echo The helper could not be built. Is it running already? & pause & exit /b 1)
"%~dp0WebHelper.exe"
pause
