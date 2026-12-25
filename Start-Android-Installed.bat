@echo off
setlocal
set "BASE=%~dp0"
if "%BASE:~-1%"=="\" set "BASE=%BASE:~0,-1%"

REM === Configurable Emulator Settings ===
set "RAM_MB=3072"
set "CPU_CORES=4"

if not exist "%BASE%\disks\android-disk.qcow2" (
  echo Virtual disk not found: "%BASE%\disks\android-disk.qcow2"
  echo Run Install-Android-To-Disk.bat first to install Android to disk.
  pause
  exit /b 1
)

echo ============================================================
echo  Android-x86 9.0 (Installed Disk - Persistent Storage)
echo ============================================================
echo  RAM: %RAM_MB% MB ^| CPU Cores: %CPU_CORES%
echo  ADB Forward: 127.0.0.1:5555 -^> guest:5555
echo.
echo  TIP: At the GRUB menu, press 'e' on the first entry and add
echo       "nomodeset UVESA_MODE=1280x720" to the linux/kernel line
echo       if the screen stays black, then press Ctrl+X or F10.
echo ============================================================
echo.

"%BASE%\qemu\qemu-system-x86_64.exe" ^
  -name "Android-x86 9.0 (Installed - No Admin)" ^
  -machine pc ^
  -accel tcg,thread=multi ^
  -cpu qemu64,+ssse3,+sse4.1,+sse4.2,+popcnt ^
  -smp %CPU_CORES% ^
  -m %RAM_MB% ^
  -vga std ^
  -display sdl,show-cursor=on ^
  -device qemu-xhci ^
  -device usb-tablet ^
  -device usb-kbd ^
  -audiodev dsound,id=snd0 ^
  -device AC97,audiodev=snd0 ^
  -netdev user,id=net0,hostfwd=tcp:127.0.0.1:5555-:5555 ^
  -device virtio-net-pci,netdev=net0 ^
  -drive file="%BASE%\disks\android-disk.qcow2",format=qcow2,if=ide ^
  -boot c

if errorlevel 1 (
  echo.
  echo Emulator exited with error code %errorlevel%.
  pause
)
endlocal
