@echo off
setlocal
set "BASE=%~dp0"
if "%BASE:~-1%"=="\" set "BASE=%BASE:~0,-1%"

echo ============================================================
echo  Save Instant-Resume Snapshot ("ready")
echo ============================================================
echo  This freezes and saves your running Android emulator state
echo  so "Start-Android-Instant.bat" can resume in ~3 seconds.
echo  (Android will pause briefly for ~15-45 seconds while saving.)
echo ============================================================
echo.

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$ErrorActionPreference='Stop';" ^
  "try { $tcp = New-Object System.Net.Sockets.TcpClient('127.0.0.1', 4444) } catch { Write-Host 'ERROR: No running Android emulator found on monitor port 4444.' -ForegroundColor Red; Write-Host 'Start Start-Android-Live.bat (or Start-Android-Instant.bat) first.'; exit 1 };" ^
  "$st = $tcp.GetStream(); $w = New-Object System.IO.StreamWriter($st); $w.NewLine = [char]10; $w.AutoFlush = $true;" ^
  "Start-Sleep -Milliseconds 500;" ^
  "$buf = New-Object byte[] 8192; while ($st.DataAvailable) { $null = $st.Read($buf, 0, $buf.Length) };" ^
  "Write-Host 'Saving snapshot ready... please wait...';" ^
  "$w.WriteLine('savevm ready');" ^
  "$out = ''; $ok = $false;" ^
  "for ($i=1; $i -le 90; $i++) { Start-Sleep -Seconds 2; while ($st.DataAvailable) { $n = $st.Read($buf, 0, $buf.Length); if ($n -gt 0) { $out += [Text.Encoding]::ASCII.GetString($buf, 0, $n) } }; if ($out -match '\(qemu\)') { $ok = $true; break } };" ^
  "$tcp.Close();" ^
  "if ($ok) { Write-Host 'SUCCESS! Snapshot saved. You can now use Start-Android-Instant.bat for ~3-second boots!' -ForegroundColor Green } else { Write-Host 'Timed out waiting for QEMU monitor.' -ForegroundColor Yellow }"

echo.
pause
endlocal
