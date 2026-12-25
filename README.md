# No-Admin Portable Android Emulator (QEMU + Android-x86)

A self-contained, **zero-administrator-rights** Android 9.0 emulator for Windows 10/11 powered by portable **QEMU** and **Android-x86 9.0-r2** — designed to run on locked-down/standard Windows accounts without needing WHPX, Hyper-V, AEHD, HAXM, or UAC prompts.

## Features
- **Zero Admin Required:** Automatically downloads and extracts portable QEMU (and portable 7-Zip if not installed) into the local folder with no installer prompts or kernel drivers.
- **Fast Software Emulation (`TCG`):**
  - Extracts the uncompressed `system.img` natively on Windows and mounts it over `virtio-blk` (eliminating on-the-fly SquashFS decompression inside QEMU).
  - Patches `initrd-fast.img` to set `pm.dexopt.*=extract`, skipping heavy `dex2oat` class verification on first boot.
  - Multi-threaded TCG (`-accel tcg,thread=multi`) with seamless USB tablet mouse and DirectSound audio.
- **~3-Second Instant Resume Snapshots:** Boot once, click `Save-Instant-Snapshot.bat`, and resume straight to your Android home screen (with apps and state) in seconds via `Start-Android-Instant.bat`.
- **ADB Ready:** Automatically forwards `127.0.0.1:5555` for `adb install` and `adb shell`.

## Requirements
- Windows 10 or Windows 11 (64-bit) — standard user account (no admin needed)
- ~5 GB free disk space (for extracted QEMU, ISO, and uncompressed `system.img`)
- 4+ GB free RAM (default VM allocates 3 GB; configurable at the top of the `.bat` files)

## Quick Start

### 1. Run One-Click Setup
Clone or download this repository, then double-click **`Setup.bat`** (or run `.\Setup.bat` in a terminal).

`Setup.bat` automatically downloads and prepares QEMU, Android-x86 9.0-r2, the uncompressed `system.img`, the patched `initrd-fast.img`, and sparse `qcow2` disks without requiring admin privileges.

### 2. First Boot
Double-click **`Start-Android-Live.bat`**.
- First boot in software CPU emulation takes **~5–10 minutes** on the `android` logo.
- When prompted **Select a Home app**, choose **Quickstep → Always**.
- If a **Calibration** screen appears, press **`Esc`** to dismiss it.

### 3. Save an Instant-Resume Snapshot (Recommended)
Once Android is at the Home screen (or anytime later after installing apps):
1. Double-click **`Save-Instant-Snapshot.bat`** and wait ~15–45 seconds until it prints `SUCCESS!`.
2. From then on, double-click **`Start-Android-Instant.bat`** to jump straight back to your saved Android state in **~3–5 seconds**.

## All Scripts Included
| Script | Purpose |
| --- | --- |
| `Setup.bat` | One-click no-admin downloader and setup (`scripts/setup.ps1`) |
| `Start-Android-Live.bat` | Boots Android 9.0 with uncompressed `virtio-blk` `system.img` + `initrd-fast.img` |
| `Save-Instant-Snapshot.bat` | Saves the live VM RAM + state to the `ready` snapshot |
| `Start-Android-Instant.bat` | Resumes straight to your saved `ready` snapshot in ~3–5 seconds |
| `Install-Android-To-Disk.bat` | Traditional installer onto the 16 GB sparse `disks/android-disk.qcow2` |
| `Start-Android-Installed.bat` | Boots from `disks/android-disk.qcow2` after installing |
| `Connect-ADB.bat` | Connects `adb` to `127.0.0.1:5555` for installing APKs or shell access |

## Controls & Shortcuts
- **Mouse:** Seamless USB tablet cursor (press **`Ctrl+Alt+G`** if ever captured)
- **Back:** **`Esc`**
- **Home:** Bottom nav bar circle (or **`Windows`** key)
- **Root Shell:** **`Alt+F1`** (press **`Alt+F7`** to return to the Android UI)

## Installing APKs via ADB
1. Double-click **`Connect-ADB.bat`**.
   - If ADB reports `offline` or connection refused, press `Alt+F1` inside Android, run `setprop service.adb.tcp.port 5555 && stop adbd && start adbd`, press `Alt+F7`, and re-run `Connect-ADB.bat`.
2. Install APKs from Windows:
   ```cmd
   adb -s 127.0.0.1:5555 install C:\path\to\app.apk
   ```

## Optional Speedup (If Admin Is Available Later)
If you ever run on a machine with administrator access, enable **Windows Hypervisor Platform** in *Turn Windows features on or off* and change `-accel tcg,thread=multi` to `-accel whpx` in the launcher `.bat` files for near-native speed.

## Credits & Licenses
The launcher scripts and setup tooling in this repository are licensed under the [MIT License](LICENSE). Third-party binaries downloaded at setup time (**QEMU**, **Android-x86**, and **7-Zip**) are not redistributed in this repository and remain subject to their respective open-source licenses.
