@echo off
setlocal
set "BASE=%~dp0"
if "%BASE:~-1%"=="\" set "BASE=%BASE:~0,-1%"

set "RAM_MB=3072"
set "CPU_CORES=4"

echo ============================================================
echo  Android-x86 9.0 Installer (Portable QEMU - No Admin)
echo  Target Virtual Disk: %BASE%\disks\android-disk.qcow2 (16 GB)
echo ============================================================
echo  Quick Install Steps:
echo   1. Choose "Create/Modify partitions" -^> No GPT
echo   2. New -^> Primary -^> Accept size -^> Bootable -^> Write (type "yes") -^> Quit
echo   3. Select sda1 -^> Format as ext4 -^> Yes
echo   4. Install boot loader GRUB? -^> Yes
echo   5. Install /system as read-write? -^> Yes
echo   6. When finished, choose "Reboot" or close the window,
echo      then launch "Start-Android-Installed.bat".
echo ============================================================
echo.

if not exist "%BASE%\disks\android-disk.qcow2" (
  echo Creating 16 GB virtual disk...
  "%BASE%\qemu\qemu-img.exe" create -f qcow2 "%BASE%\disks\android-disk.qcow2" 16G
)

"%BASE%\qemu\qemu-system-x86_64.exe" ^
  -name "Android-x86 9.0 Installer" ^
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
  -drive file="%BASE%\disks\android-disk.qcow2",format=qcow2,if=ide ^
  -cdrom "%BASE%\images\android-x86_64-9.0-r2.iso" ^
  -kernel "%BASE%\images\boot\kernel" ^
  -initrd "%BASE%\images\boot\initrd.img" ^
  -append "root=/dev/ram0 INSTALL=1 DEBUG="

if errorlevel 1 (
  echo.
  echo Installer exited with error code %errorlevel%.
  pause
)
endlocal
