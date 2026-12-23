@echo off
title ECAP - Prepare JL Database
set "ECAP_SELF=%~f0"
set "ECAP_FILE=%~1"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -Command "iex ((Get-Content -LiteralPath $env:ECAP_SELF | Select-Object -Skip 13) -join [char]10)"
if not errorlevel 1 exit /b 0
echo.
echo   This tool could not run on this computer.
echo   Please call ECAP at (917) 914-8655
echo.
pause
exit /b 1
#PSBEGIN
# ECAP - JL Database Export
# Makes a copy of the JL database, compresses it, and locks it so that only ECAP can open it.
# It does not change the JL database and it does not send anything.
#
# Some schools lock PowerShell down ("Constrained Language Mode"). Encryption is not possible there,
# so Ecap-Limited makes a normal zip and says clearly that it is NOT locked.
# Keep Ecap-Limited, Ecap-Say and the last lines to plain cmdlets: no [Type]::Method calls and no New-Object.
$EcapPublicKey = '<RSAKeyValue><Modulus>yM7h2pJ+x6C1h3q27wUOyy7rN3BhehO2sdwXnFipRy5gNv2RMuanKqNiNBpjZInSI/6MQOXKeuNZU8yHg600pqw7RKgudev5HZf1d/vd+OIpjcvhM/p1BrmO9WXuiWiKrNs9XARvMZb3QninsM+XQi/602W5015ZH8xtyFHu1FXGkhl+n+ZZXbbCKr5G1mM4CMrn4Iy7Qg3Snvp7mzieH0EeCyPYyrtb7jLMHjdQGin1/YyNxCnU0ddU1qdzgfDuR4rwL0hRKcrYLY6TMch4j3h7/NMiwA5CDotJMNUw+q+jF0Ro6AM2nSzqKsx2DPPQQe+/q+nQLo68j9LdfdtcBXmq19skzYdNMUjhTdTeDUYvjOa39VRxbmmKoJJDutnuVgiuOVl3M3o73yxyjFpXKMNBGH7HH32aJyOUcqjC+grICieDKXHMXdf5V+KvRnolOjJSOaw+/5W80zatPT8QQ7h3EkUEqb9qNPm6vX3udvy2n+hVXi9isGUVCoKJ3Nnp</Modulus><Exponent>AQAB</Exponent></RSAKeyValue>'
$EcapPhone = '(917) 914-8655'

function Ecap-Say($text, $color) { Write-Host "  $text" -ForegroundColor $color }

# File layout: ECAPJL01 | key id (8) | length (2) | RSA-locked keys | IV (16) | AES-256 data | HMAC-SHA256 (32)
function Ecap-Lock($source, $target, $publicXml) {
  $rng = New-Object System.Security.Cryptography.RNGCryptoServiceProvider
  $aesKey = New-Object byte[] 32; $macKey = New-Object byte[] 32; $iv = New-Object byte[] 16
  $rng.GetBytes($aesKey); $rng.GetBytes($macKey); $rng.GetBytes($iv)
  $rsa = New-Object System.Security.Cryptography.RSACryptoServiceProvider
  $rsa.FromXmlString($publicXml)
  $wrapped = $rsa.Encrypt([byte[]]($aesKey + $macKey), $true)
  $sha = New-Object System.Security.Cryptography.SHA256Managed
  $keyId = [byte[]]($sha.ComputeHash($rsa.ExportParameters($false).Modulus)[0..7])
  $aes = New-Object System.Security.Cryptography.RijndaelManaged
  $aes.KeySize = 256; $aes.BlockSize = 128; $aes.Mode = 'CBC'; $aes.Padding = 'PKCS7'
  $enc = $aes.CreateEncryptor($aesKey, $iv)
  $hmac = New-Object System.Security.Cryptography.HMACSHA256 -ArgumentList @(,$macKey)
  $in = $null; $out = $null
  try {
    $in  = New-Object System.IO.FileStream($source, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
    $out = New-Object System.IO.FileStream($target, [System.IO.FileMode]::Create, [System.IO.FileAccess]::ReadWrite)
    $macStream = New-Object System.Security.Cryptography.CryptoStream($out, $hmac, [System.Security.Cryptography.CryptoStreamMode]::Write)
    $head = [byte[]]([System.Text.Encoding]::ASCII.GetBytes('ECAPJL01') + $keyId + [BitConverter]::GetBytes([uint16]$wrapped.Length) + $wrapped + $iv)
    $macStream.Write($head, 0, $head.Length)
    $aesStream = New-Object System.Security.Cryptography.CryptoStream($macStream, $enc, [System.Security.Cryptography.CryptoStreamMode]::Write)
    $zip = New-Object System.IO.Compression.GZipStream($aesStream, [System.IO.Compression.CompressionMode]::Compress, $true)
    $name = [System.Text.Encoding]::UTF8.GetBytes([System.IO.Path]::GetFileName($source))
    $len = [BitConverter]::GetBytes([uint16]$name.Length)
    $zip.Write($len, 0, 2); $zip.Write($name, 0, $name.Length)
    $buf = New-Object byte[] 4194304; $done = 0; $size = $in.Length
    while (($n = $in.Read($buf, 0, $buf.Length)) -gt 0) {
      $zip.Write($buf, 0, $n); $done += $n
      Write-Host -NoNewline ("`r  Working... {0:N0} MB of {1:N0} MB   " -f ($done / 1MB), ($size / 1MB))
    }
    Write-Host ''
    if ($done -ne $size) { throw 'The database could not be read to the end.' }
    $zip.Close(); $aesStream.FlushFinalBlock()
    try { $macStream.FlushFinalBlock() } catch { }   # finishing the one above usually finishes this one too
    $tag = $hmac.Hash
    if (-not $tag -or $tag.Length -ne 32) { throw 'The file could not be sealed.' }
    $out.Write($tag, 0, $tag.Length)
  } finally {
    if ($in) { $in.Close() }
    if ($out) { $out.Close() }
  }
}

function Ecap-Limited {
  Write-Host ''
  Write-Host '============================================================' -ForegroundColor Cyan
  Write-Host '   ECAP - JL Database Export' -ForegroundColor Cyan
  Write-Host '============================================================' -ForegroundColor Cyan
  Write-Host ''
  $db = (Get-ItemProperty 'HKCU:\Software\VB and VBA Program Settings\Tuition\Databases' -Name Master -ErrorAction SilentlyContinue).Master
  if (-not $db -or -not (Test-Path -LiteralPath $db)) {
    Ecap-Say 'JL WAS NOT FOUND ON THIS COMPUTER.' Red
    Ecap-Say "Questions? Call ECAP at $EcapPhone" Red
    return
  }
  Ecap-Say 'JL database found:' Gray
  Ecap-Say "   $db" Gray
  Write-Host ''
  Ecap-Say 'This computer has a security setting that does not let the tool' Yellow
  Ecap-Say 'lock the file. ECAP must be connected to this computer to take it.' Yellow
  Write-Host ''
  $answer = Read-Host '  Are you on the phone with ECAP now? Type YES to continue'
  if ($answer -ne 'YES') { Ecap-Say "Nothing was made. Please call ECAP at $EcapPhone" Yellow; return }
  $desk = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Shell Folders' -Name Desktop -ErrorAction SilentlyContinue).Desktop
  if (-not $desk -or -not (Test-Path -LiteralPath $desk)) { $desk = "$env:USERPROFILE\Desktop" }
  $tmp = Join-Path $env:TEMP 'ECAP_JL'
  Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
  New-Item $tmp -ItemType Directory | Out-Null
  $name = (Get-Date -Format 'yyyy-MM-dd') + ' JL For ECAP NOT LOCKED.zip'
  $zip = Join-Path $desk $name
  try {
    Ecap-Say 'Copying the database...' Gray
    Copy-Item -LiteralPath $db -Destination $tmp -ErrorAction Stop
    Ecap-Say 'Making the zip file. This can take several minutes.' Gray
    Ecap-Say 'Please do not close this window.' Yellow
    Compress-Archive -Path "$tmp\*" -DestinationPath $zip -Force -ErrorAction Stop
  } catch {
    Remove-Item -LiteralPath $zip -Force -ErrorAction SilentlyContinue
  }
  Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
  if (-not (Test-Path -LiteralPath $zip)) {
    Ecap-Say 'THE FILE COULD NOT BE MADE.' Red
    Ecap-Say "Please call ECAP at $EcapPhone" Red
    return
  }
  Write-Host ''
  Ecap-Say 'DONE. This file is now on your Desktop:' Green
  Ecap-Say "   $name" Yellow
  Write-Host ''
  Ecap-Say 'IT IS NOT LOCKED. Do not email it or upload it.' Red
  Ecap-Say 'ECAP will take it from this computer and delete it.' Red
}

function Ecap-Main {
  Write-Host ''
  Write-Host '============================================================' -ForegroundColor Cyan
  Write-Host '   ECAP - JL Database Export' -ForegroundColor Cyan
  Write-Host '============================================================' -ForegroundColor Cyan
  Write-Host ''
  $db = (Get-ItemProperty 'HKCU:\Software\VB and VBA Program Settings\Tuition\Databases' -Name Master -ErrorAction SilentlyContinue).Master
  if (-not $db -or -not (Test-Path -LiteralPath $db)) {
    Ecap-Say 'JL WAS NOT FOUND ON THIS COMPUTER.' Red
    Ecap-Say 'Please run this on a computer that uses the JL program,' Red
    Ecap-Say 'signed in to Windows as the person who uses JL.' Red
    Ecap-Say "Questions? Call ECAP at $EcapPhone" Red
    return
  }
  Ecap-Say 'JL database found:' Gray
  Ecap-Say "   $db" Gray
  Write-Host ''
  if (Test-Path -LiteralPath ([System.IO.Path]::ChangeExtension($db, '.ldb'))) {
    Ecap-Say 'JL looks open on one of your computers.' Yellow
    Ecap-Say 'It is better to close JL everywhere first.' Yellow
    Read-Host '  When you are ready, press Enter to continue' | Out-Null
    Write-Host ''
  }
  $desk = [Environment]::GetFolderPath('Desktop')
  if (-not $desk -or -not (Test-Path -LiteralPath $desk)) { $desk = "$env:USERPROFILE\Desktop" }
  $name = (Get-Date -Format 'yyyy-MM-dd') + ' JL For ECAP ' + $env:COMPUTERNAME + '.ecap'
  $target = Join-Path $desk $name
  $work = Join-Path ([System.IO.Path]::GetTempPath()) ('ECAP_JL_' + [Guid]::NewGuid().ToString('N'))
  $ok = $false
  try {
    New-Item $work -ItemType Directory -ErrorAction Stop | Out-Null
    Ecap-Say 'Copying the database...' Gray
    Copy-Item -LiteralPath $db -Destination $work -ErrorAction Stop
    $copy = Join-Path $work ([System.IO.Path]::GetFileName($db))
    Ecap-Say 'Compressing and locking the copy. This can take several minutes.' Gray
    Ecap-Say 'Please do not close this window.' Yellow
    Ecap-Lock $copy $target $EcapPublicKey
    $ok = $true
  } catch {
    Write-Host ''
    Ecap-Say 'THE FILE COULD NOT BE MADE.' Red
    Ecap-Say $_.Exception.Message Red
    Ecap-Say "Please call ECAP at $EcapPhone" Red
    if (Test-Path -LiteralPath $target) { Remove-Item -LiteralPath $target -Force -ErrorAction SilentlyContinue }
  } finally {
    if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
  }
  if (-not $ok) { return }
  Write-Host ''
  Write-Host '============================================================' -ForegroundColor Green
  Ecap-Say 'DONE!' Green
  Write-Host ''
  Ecap-Say 'This file is now on your Desktop:' Green
  Ecap-Say "   $name" Yellow
  Ecap-Say ('   ({0:N0} MB)' -f ((Get-Item -LiteralPath $target).Length / 1MB)) Gray
  Write-Host ''
  Ecap-Say 'The file is locked. Only ECAP can open it.' Green
  Ecap-Say "Call ECAP at $EcapPhone to send it to us." Green
  Write-Host '============================================================' -ForegroundColor Green
  Start-Process explorer.exe -ArgumentList ('/select,"{0}"' -f $target)
}

if ($ExecutionContext.SessionState.LanguageMode -eq 'FullLanguage') { Ecap-Main } else { Ecap-Limited }
Write-Host ''
Read-Host '  Press Enter to finish' | Out-Null
exit