@echo off
setlocal
set "BASE=%~dp0"
if "%BASE:~-1%"=="\" set "BASE=%BASE:~0,-1%"

REM === Configurable Emulator Settings ===
set "RAM_MB=3072"
set "CPU_CORES=4"
set "RESOLUTION=1280x720"

if not exist "%BASE%\disks\android-snapshot.qcow2" (
  "%BASE%\qemu\qemu-img.exe" create -f qcow2 "%BASE%\disks\android-snapshot.qcow2" 4G >nul
)

echo ============================================================
echo  Android-x86 9.0 (Fast Uncompressed VirtIO - No Admin)
echo ============================================================
echo  RAM: %RAM_MB% MB ^| CPU Cores: %CPU_CORES% ^| Display: %RESOLUTION%
echo  ADB Forward: 127.0.0.1:5555 -^> guest:5555
echo  Fast Boot: Uncompressed system.img + dexopt=extract
echo.
echo  TIP: Once Android finishes booting to the Home screen,
echo       double-click "Save-Instant-Snapshot.bat" to save a
echo       snapshot. After that, use "Start-Android-Instant.bat"
echo       to jump straight to the Home screen in ~3 seconds!
echo.
echo  Keys: Esc = Back ^| Ctrl+Alt+G = Release mouse
echo ============================================================
echo.

"%BASE%\qemu\qemu-system-x86_64.exe" ^
  -name "Android-x86 9.0 (No Admin)" ^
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
  -append "root=/dev/ram0 ROOT=/dev/vda RAMDISK=/dev/vdb androidboot.selinux=permissive nomodeset UVESA_MODE=%RESOLUTION% SETUPWIZARD=0 SRC= DATA= console=ttyS0"

if errorlevel 1 (
  echo.
  echo Emulator exited with error code %errorlevel%.
  echo Make sure another QEMU Android window is not already running.
  pause
)
endlocal
