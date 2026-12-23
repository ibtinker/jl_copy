@echo off
setlocal EnableExtensions EnableDelayedExpansion
title ECAP - Prepare JL Database
color 1F

set "PS64=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
set "PS32=%SystemRoot%\SysWOW64\WindowsPowerShell\v1.0\powershell.exe"

REM  A carriage-return character, so progress can update one line in place
for /f %%a in ('copy /Z "%~dpf0" nul') do set "CR=%%a"

echo ============================================================
echo    ECAP - JL Database Export Tool
echo ============================================================
echo.

REM ============================================================
REM  1. Find the JL database path in the registry
REM ============================================================
set "DBPATH="
for /f "tokens=2,*" %%A in ('reg query "HKCU\Software\VB and VBA Program Settings\Tuition\Databases" /v Master 2^>nul ^| find /i "Master"') do set "DBPATH=%%B"

if not defined DBPATH (
    color 4F
    echo  JL WAS NOT FOUND ON THIS COMPUTER.
    echo.
    echo  Please run this on a computer that uses the JL program,
    echo  logged in as the Windows user who uses JL.
    goto :fail
)
if not exist "%DBPATH%" (
    color 4F
    echo  JL is installed, but the database file was not found:
    echo     %DBPATH%
    goto :fail
)

echo  JL database found:
echo     %DBPATH%
echo.

REM ============================================================
REM  2. Today's date  (PowerShell first, then %DATE% as backup)
REM ============================================================
set "TODAY="
for /f "usebackq delims=" %%D in (`%PS64% -NoProfile -Command "Get-Date -Format yyyy-MM-dd" 2^>nul`) do set "TODAY=%%D"
if not defined TODAY if exist "%PS32%" for /f "usebackq delims=" %%D in (`%PS32% -NoProfile -Command "Get-Date -Format yyyy-MM-dd" 2^>nul`) do set "TODAY=%%D"
if not defined TODAY for /f "tokens=1-3 delims=/ " %%a in ("%DATE:* =%") do set "TODAY=%%c-%%a-%%b"
if not defined TODAY set "TODAY=JL-Database"

REM ============================================================
REM  3. The real Desktop folder (handles OneDrive redirection)
REM ============================================================
set "DESKTOP="
for /f "tokens=2,*" %%X in ('reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Shell Folders" /v Desktop 2^>nul ^| find /i "REG_"') do set "DESKTOP=%%Y"
call set "DESKTOP=%DESKTOP%"
if not exist "%DESKTOP%\" set "DESKTOP=%USERPROFILE%\Desktop"
if not exist "%DESKTOP%\" (
    color 4F
    echo  Could not find your Desktop folder.
    goto :fail
)

for %%F in ("%DBPATH%") do set "DBNAME=%%~nxF"
set "WORKDIR=%TEMP%\ECAP_JL_Export"
set "ZIPNAME=%TODAY% JL For ECAP.zip"
set "ZIPPATH=%DESKTOP%\%ZIPNAME%"
set "FLAG=%WORKDIR%\finished.flag"

REM ============================================================
REM  4. Copy the database to a temporary folder
REM     (a copy is safe to zip even while JL is in use)
REM ============================================================
echo  Copying database...
if exist "%WORKDIR%" rd /s /q "%WORKDIR%"
md "%WORKDIR%" 2>nul
copy /y "%DBPATH%" "%WORKDIR%\%DBNAME%" >nul
if not exist "%WORKDIR%\%DBNAME%" (
    color 4F
    echo  Could not copy the database.
    goto :fail
)

REM  Source size in MB, for the progress display
set "SRCMB=0"
for %%S in ("%WORKDIR%\%DBNAME%") do set /a SRCMB=%%~zS/1048576

if exist "%ZIPPATH%" del /f /q "%ZIPPATH%"
echo.
echo  Creating zip file. This can take a few minutes.
echo  Please do not close this window.
echo.

REM ============================================================
REM  METHOD 1 - Compress-Archive (PowerShell 5 and later)
REM ============================================================
> "%WORKDIR%\run.bat" echo @echo off
>>"%WORKDIR%\run.bat" echo %PS64% -NoProfile -Command "$ProgressPreference='SilentlyContinue'; Compress-Archive -LiteralPath '%WORKDIR%\%DBNAME%' -DestinationPath '%ZIPPATH%' -Force" ^>nul 2^>^&1
>>"%WORKDIR%\run.bat" echo echo done^> "%FLAG%"
call :runwatch
if exist "%ZIPPATH%" goto :done

REM ============================================================
REM  METHOD 2 - JL's own zlibwapi.dll (works back to PowerShell 2)
REM             This one prints its own progress.
REM ============================================================
set "DLL_PATH="
if exist "%ProgramFiles(x86)%\Tuition\zlibwapi.dll" set "DLL_PATH=%ProgramFiles(x86)%\Tuition\zlibwapi.dll"
if not defined DLL_PATH if exist "%ProgramFiles%\Tuition\zlibwapi.dll" set "DLL_PATH=%ProgramFiles%\Tuition\zlibwapi.dll"

if defined DLL_PATH (
    set "PS_EXE=%PS64%"
    if exist "%PS32%" set "PS_EXE=%PS32%"
    call :minizip
    if exist "%ZIPPATH%" goto :done
)

REM ============================================================
REM  METHOD 3 - tar.exe (Windows 10 1803 and later)
REM ============================================================
if exist "%SystemRoot%\System32\tar.exe" (
    if exist "%ZIPPATH%" del /f /q "%ZIPPATH%"
    > "%WORKDIR%\run.bat" echo @echo off
    >>"%WORKDIR%\run.bat" echo "%SystemRoot%\System32\tar.exe" -a -c -f "%ZIPPATH%" -C "%WORKDIR%" "%DBNAME%" ^>nul 2^>^&1
    >>"%WORKDIR%\run.bat" echo echo done^> "%FLAG%"
    call :runwatch
    if exist "%ZIPPATH%" goto :done
)

REM ============================================================
REM  METHOD 4 - No zip tool: hand over the plain file
REM ============================================================
copy /y "%WORKDIR%\%DBNAME%" "%DESKTOP%\%DBNAME%" >nul
rd /s /q "%WORKDIR%" 2>nul
if not exist "%DESKTOP%\%DBNAME%" (
    color 4F
    echo  Could not prepare the file.
    goto :fail
)
color 6F
echo ============================================================
echo  ALMOST DONE - ONE MORE STEP
echo.
echo  A file named  %DBNAME%  is now on your Desktop.
echo.
echo  Please do this:
echo    1. RIGHT-CLICK the file %DBNAME% on your Desktop
echo    2. Choose  Send to
echo    3. Choose  Compressed (zipped) folder
echo    4. Call ECAP to send us the new ZIP file
echo.
echo  Questions? Call ECAP at (917) 914-8655
echo ============================================================
echo.
explorer /select,"%DESKTOP%\%DBNAME%"
pause
exit /b 0

REM ============================================================
REM  Success
REM ============================================================
:done
rd /s /q "%WORKDIR%" 2>nul
color 2F
echo.
echo ============================================================
echo  DONE!
echo.
echo  A file named:
echo       %ZIPNAME%
echo  was saved to your Desktop.
echo.
echo  Call ECAP at (917) 914-8655 to send it to us.
echo  Please do not email it. It has student information.
echo ============================================================
echo.
explorer /select,"%ZIPPATH%"
pause
exit /b 0

REM ============================================================
REM  Failure
REM ============================================================
:fail
rd /s /q "%WORKDIR%" 2>nul
echo.
echo  Please call ECAP at (917) 914-8655 and we will help you.
echo.
pause
exit /b 1

REM ============================================================
REM  Subroutine: run run.bat in the background and show the
REM  zip file growing until it signals that it has finished
REM ============================================================
:runwatch
if exist "%FLAG%" del /f /q "%FLAG%"
start "" /b cmd /c "%WORKDIR%\run.bat"
:runwatch_loop
if exist "%FLAG%" goto :runwatch_end
set "CUR=0"
for %%S in ("%ZIPPATH%") do set /a CUR=%%~zS/1048576
<nul set /p "=!CR!  Compressing... !CUR! MB written (source %SRCMB% MB)   "
ping -n 2 127.0.0.1 >nul
goto :runwatch_loop
:runwatch_end
set "CUR=0"
for %%S in ("%ZIPPATH%") do set /a CUR=%%~zS/1048576
<nul set /p "=!CR!  Compressing... !CUR! MB written (source %SRCMB% MB)   "
echo.
del /f /q "%FLAG%" 2>nul
del /f /q "%WORKDIR%\run.bat" 2>nul
exit /b 0

REM ============================================================
REM  Subroutine: zip using JL's zlibwapi.dll
REM ============================================================
:minizip
%PS_EXE% -NoProfile -ExecutionPolicy Bypass -Command ^
  "$ErrorActionPreference = 'Stop';" ^
  "try {" ^
  "  $dll = $env:DLL_PATH.Replace('\','\\');" ^
  "  $inFile = $env:WORKDIR + '\' + $env:DBNAME; $outZip = $env:ZIPPATH;" ^
  "  $entryName = $env:DBNAME;" ^
  "  $q = [char]34;" ^
  "  $code = 'using System; using System.Runtime.InteropServices; public class MiniZip { [StructLayout(LayoutKind.Sequential)] public struct tm_zip { public uint tm_sec, tm_min, tm_hour, tm_mday, tm_mon, tm_year; } [StructLayout(LayoutKind.Sequential)] public struct zip_fileinfo { public tm_zip tmz_date; public uint dosDate, internal_fa, external_fa; } [DllImport(' + $q + $dll + $q + ', CallingConvention = CallingConvention.StdCall, CharSet = CharSet.Ansi)] public static extern IntPtr zipOpen(string pathname, int append); [DllImport(' + $q + $dll + $q + ', CallingConvention = CallingConvention.StdCall, CharSet = CharSet.Ansi)] public static extern int zipOpenNewFileInZip(IntPtr file, string filename, ref zip_fileinfo zipfi, IntPtr extrafield_local, uint size_extrafield_local, IntPtr extrafield_global, uint size_extrafield_global, string comment, int method, int level); [DllImport(' + $q + $dll + $q + ', CallingConvention = CallingConvention.StdCall)] public static extern int zipWriteInFileInZip(IntPtr file, byte[] buf, uint len); [DllImport(' + $q + $dll + $q + ', CallingConvention = CallingConvention.StdCall)] public static extern int zipCloseFileInZip(IntPtr file); [DllImport(' + $q + $dll + $q + ', CallingConvention = CallingConvention.StdCall, CharSet = CharSet.Ansi)] public static extern int zipClose(IntPtr file, string global_comment); }';" ^
  "  Add-Type -TypeDefinition $code;" ^
  "  if (Test-Path $outZip) { Remove-Item $outZip -Force }" ^
  "  $zf = [MiniZip]::zipOpen($outZip, 0);" ^
  "  if ($zf -eq [IntPtr]::Zero) { throw 'zipOpen failed' }" ^
  "  $fi = New-Object MiniZip+zip_fileinfo;" ^
  "  $dt = (Get-Item $inFile).LastWriteTime;" ^
  "  $fi.tmz_date.tm_sec = $dt.Second; $fi.tmz_date.tm_min = $dt.Minute; $fi.tmz_date.tm_hour = $dt.Hour;" ^
  "  $fi.tmz_date.tm_mday = $dt.Day; $fi.tmz_date.tm_mon = $dt.Month - 1; $fi.tmz_date.tm_year = $dt.Year;" ^
  "  $rc = [MiniZip]::zipOpenNewFileInZip($zf, $entryName, [ref]$fi, [IntPtr]::Zero, 0, [IntPtr]::Zero, 0, $null, 8, 6);" ^
  "  if ($rc -ne 0) { [void][MiniZip]::zipClose($zf, $null); throw 'zipOpenNewFileInZip failed' }" ^
  "  $fs = New-Object System.IO.FileStream($inFile, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite);" ^
  "  $buf = New-Object byte[] 4194304; $total = 0; $size = $fs.Length; $cr = [char]13;" ^
  "  while (($n = $fs.Read($buf, 0, $buf.Length)) -gt 0) {" ^
  "    if ($n -eq $buf.Length) { $chunk = $buf } else { $chunk = New-Object byte[] $n; [Array]::Copy($buf, $chunk, $n) }" ^
  "    $rc = [MiniZip]::zipWriteInFileInZip($zf, $chunk, [uint32]$n);" ^
  "    if ($rc -ne 0) { $fs.Close(); [void][MiniZip]::zipCloseFileInZip($zf); [void][MiniZip]::zipClose($zf, $null); throw 'write failed' }" ^
  "    $total += $n;" ^
  "    Write-Host -NoNewline ($cr + ('  Compressing... {0:N0} MB of {1:N0} MB   ' -f ($total/1MB), ($size/1MB)));" ^
  "  }" ^
  "  $fs.Close();" ^
  "  [void][MiniZip]::zipCloseFileInZip($zf);" ^
  "  [void][MiniZip]::zipClose($zf, $null);" ^
  "  Write-Host '';" ^
  "  exit 0;" ^
  "} catch { exit 1 }"
exit /b 0
