@echo off
setlocal
set "BASE=%~dp0"
if "%BASE:~-1%"=="\" set "BASE=%BASE:~0,-1%"

echo ============================================================
echo  No-Admin Portable Android Emulator - One-Click Setup
echo ============================================================
echo  This script downloads and configures:
echo   - Portable QEMU for Windows (extracted without admin)
echo   - Android-x86 9.0-r2 (uncompressed VirtIO fast-boot layout)
echo   - Patched initrd-fast.img (fast dexopt + auto ADB)
echo   - Sparse virtual disks for snapshots and persistent install
echo.
echo  No administrator privileges are required.
echo  Disk space needed: ~5 GB free.
echo ============================================================
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%BASE%\scripts\setup.ps1" -BaseDir "%BASE%"
if errorlevel 1 (
  echo.
  echo Setup failed with exit code %errorlevel%.
  pause
  exit /b %errorlevel%
)

echo.
pause
endlocal
