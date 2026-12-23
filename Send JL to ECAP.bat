@echo off
title ECAP - Prepare JL Database
if not exist "%~dp0copy_jl.ps1" goto :extract
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0copy_jl.ps1"
if errorlevel 1 goto :blocked
exit /b 0

:extract
echo.
echo   Please extract the zip first:
echo   right-click the zip file, choose Extract All, and open the new folder.
echo   Then double-click Send JL to ECAP there.
echo.
pause
exit /b 1

:blocked
echo.
echo   This tool could not run on this computer.
echo   Please call ECAP at (917) 914-8655
echo.
pause
exit /b 1