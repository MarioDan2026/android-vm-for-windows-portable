@echo off
setlocal
set "BASE=%~dp0"
if "%BASE:~-1%"=="\" set "BASE=%BASE:~0,-1%"

set "RAM_MB=3072"
set "CPU_CORES=4"
set "RESOLUTION=1280x720"

if not exist "%BASE%\disks\android-snapshot.qcow2" (
  echo Snapshot file not found!
  echo Boot with Start-Android-Live.bat first, then run Save-Instant-Snapshot.bat once Android reaches the Home screen.
  pause
  exit /b 1
)

echo ============================================================
echo  Android-x86 9.0 (INSTANT RESUME from "ready" snapshot)
echo ============================================================
echo  Resuming saved Android state (~3-5 seconds)...
echo  TIP: Run "Save-Instant-Snapshot.bat" anytime to update your
echo       saved state (keeps your open apps and data!).
echo ============================================================
echo.

"%BASE%\qemu\qemu-system-x86_64.exe" ^
  -name "Android-x86 9.0 (Instant Resume - No Admin)" ^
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
  -drive file="%BASE%\images\fast\system.img",format=raw,if=virtio,readonly=on ^
  -drive file="%BASE%\images\fast\ramdisk.img",format=raw,if=virtio,readonly=on ^
  -drive file="%BASE%\disks\android-snapshot.qcow2",format=qcow2,if=ide,index=0 ^
  -kernel "%BASE%\images\boot\kernel" ^
  -initrd "%BASE%\images\boot\initrd-fast.img" ^
  -serial null ^
  -monitor tcp:127.0.0.1:4444,server,nowait ^
  -append "root=/dev/ram0 ROOT=/dev/vda RAMDISK=/dev/vdb androidboot.selinux=permissive nomodeset UVESA_MODE=%RESOLUTION% SETUPWIZARD=0 SRC= DATA= console=ttyS0" ^
  -loadvm ready

if errorlevel 1 (
  echo.
  echo Could not load snapshot "ready" (exit code %errorlevel%).
  echo Run Start-Android-Live.bat first, wait for the Home screen, then run Save-Instant-Snapshot.bat!
  pause
)
endlocal
