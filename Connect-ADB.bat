@echo off
setlocal

REM Auto-detect adb.exe from standard Android SDK locations or PATH
set "ADB="
if defined ANDROID_HOME if exist "%ANDROID_HOME%\platform-tools\adb.exe" set "ADB=%ANDROID_HOME%\platform-tools\adb.exe"
if not defined ADB if defined ANDROID_SDK_ROOT if exist "%ANDROID_SDK_ROOT%\platform-tools\adb.exe" set "ADB=%ANDROID_SDK_ROOT%\platform-tools\adb.exe"
if not defined ADB if exist "%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" set "ADB=%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe"
if not defined ADB (
  where adb.exe >nul 2>&1
  if not errorlevel 1 set "ADB=adb.exe"
)

if not defined ADB (
  echo Could not find adb.exe!
  echo Install Android Platform-Tools and add it to PATH or set ANDROID_HOME:
  echo   https://developer.android.com/tools/releases/platform-tools
  pause
  exit /b 1
)

echo ============================================================
echo  Connecting ADB to Portable QEMU Android Emulator
echo  Using: %ADB%
echo ============================================================
echo  Make sure the emulator is running and booted.
echo  If connection is refused, enable ADB over TCP inside Android:
echo    1. Press Alt+F1 inside the emulator window
echo    2. Run: setprop service.adb.tcp.port 5555 ^&^& stop adbd ^&^& start adbd
echo    3. Press Alt+F7 to return to the Android UI
echo ============================================================
echo.

"%ADB%" connect 127.0.0.1:5555
echo.
"%ADB%" devices
echo.
echo Examples:
echo   "%ADB%" -s 127.0.0.1:5555 install C:\path\to\app.apk
echo   "%ADB%" -s 127.0.0.1:5555 shell
echo.
pause
endlocal
