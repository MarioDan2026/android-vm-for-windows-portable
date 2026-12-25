param(
    [string]$BaseDir = (Split-Path -Parent $PSScriptRoot),
    [switch]$ForceRebuildInitrd
)

$ErrorActionPreference = "Stop"

$downloadsDir = Join-Path $BaseDir "downloads"
$toolsDir     = Join-Path $BaseDir "tools"
$qemuDir      = Join-Path $BaseDir "qemu"
$imagesDir    = Join-Path $BaseDir "images"
$bootDir      = Join-Path $imagesDir "boot"
$fastDir      = Join-Path $imagesDir "fast"
$disksDir     = Join-Path $BaseDir "disks"

foreach ($d in @($downloadsDir, $toolsDir, $qemuDir, $imagesDir, $bootDir, $fastDir, $disksDir)) {
    New-Item -ItemType Directory -Force -Path $d | Out-Null
}

function Get-7ZipPath {
    $candidates = @(
        (Join-Path $toolsDir "7zip\7z.exe"),
        "C:\Program Files\7-Zip\7z.exe",
        "C:\Program Files (x86)\7-Zip\7z.exe"
    )
    $cmd = Get-Command "7z.exe" -ErrorAction SilentlyContinue
    if ($cmd) { $candidates = @($cmd.Source) + $candidates }

    foreach ($c in $candidates) {
        if ($c -and (Test-Path $c)) { return $c }
    }

    Write-Host "[1/6] 7-Zip not found - downloading portable 7-Zip (no admin)..." -ForegroundColor Cyan
    $sevenZipDir = Join-Path $toolsDir "7zip"
    New-Item -ItemType Directory -Force -Path $sevenZipDir | Out-Null
    $sevenZr = Join-Path $downloadsDir "7zr.exe"
    curl.exe -fL --retry 3 -o $sevenZr "https://www.7-zip.org/a/7zr.exe"
    if ($LASTEXITCODE -ne 0) { throw "Failed to download 7zr.exe" }

    $dlHtml = curl.exe -sL "https://www.7-zip.org/download.html"
    $m = [regex]::Match($dlHtml, 'a/(7z[0-9]+-x64\.exe)')
    $installerName = if ($m.Success) { $m.Groups[1].Value } else { "7z2501-x64.exe" }
    $installerPath = Join-Path $downloadsDir $installerName
    curl.exe -fL --retry 3 -o $installerPath "https://www.7-zip.org/a/$installerName"
    if ($LASTEXITCODE -ne 0) { throw "Failed to download $installerName" }

    & $sevenZr x -y "-o$sevenZipDir" $installerPath 7z.exe 7z.dll | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Failed to extract portable 7z.exe" }
    Remove-Item $installerPath, $sevenZr -Force -ErrorAction SilentlyContinue
    return (Join-Path $sevenZipDir "7z.exe")
}

$sevenZip = Get-7ZipPath
Write-Host "[1/6] Using 7-Zip: $sevenZip" -ForegroundColor Green

# 2. Download & extract portable Windows QEMU (no admin)
$qemuExe = Join-Path $qemuDir "qemu-system-x86_64.exe"
if (-not (Test-Path $qemuExe)) {
    Write-Host "[2/6] Finding latest Windows 64-bit QEMU build..." -ForegroundColor Cyan
    $html = curl.exe -sL "https://qemu.weilnetz.de/w64/"
    $matches = [regex]::Matches($html, 'qemu-w64-setup-[0-9]+\.exe') | ForEach-Object { $_.Value } | Sort-Object -Unique
    if (-not $matches) { throw "Could not find QEMU installer on https://qemu.weilnetz.de/w64/" }
    $latestQemu = $matches | Select-Object -Last 1
    $setupExe = Join-Path $downloadsDir $latestQemu

    Write-Host "      Downloading $latestQemu..." -ForegroundColor Cyan
    curl.exe -fL --retry 3 -o $setupExe "https://qemu.weilnetz.de/w64/$latestQemu"
    if ($LASTEXITCODE -ne 0) { throw "Failed to download QEMU" }

    Write-Host "      Extracting QEMU without admin..." -ForegroundColor Cyan
    & $sevenZip x -y "-o$qemuDir" $setupExe | Select-Object -Last 5
    if ($LASTEXITCODE -ne 0) { throw "Failed to extract QEMU" }

    Remove-Item -Recurse -Force (Join-Path $qemuDir '$PLUGINSDIR') -ErrorAction SilentlyContinue
    Remove-Item -Force $setupExe -ErrorAction SilentlyContinue
} else {
    Write-Host "[2/6] Portable QEMU already installed - skipping download." -ForegroundColor Green
}

# 3. Download Android-x86 9.0-r2 ISO
$isoPath = Join-Path $imagesDir "android-x86_64-9.0-r2.iso"
if (-not (Test-Path $isoPath) -or (Get-Item $isoPath).Length -lt 900000000) {
    Write-Host "[3/6] Downloading Android-x86 9.0-r2 ISO (~921 MB)..." -ForegroundColor Cyan
    curl.exe -fL --retry 3 -o $isoPath "https://sourceforge.net/projects/android-x86/files/Release%209.0/android-x86_64-9.0-r2.iso/download"
    if ($LASTEXITCODE -ne 0) { throw "Failed to download Android-x86 ISO" }
    if ((Get-Item $isoPath).Length -lt 900000000) { throw "Downloaded ISO appears incomplete." }
} else {
    Write-Host "[3/6] Android-x86 9.0-r2 ISO already present - skipping download." -ForegroundColor Green
}

# 4. Extract kernel, initrd.img, ramdisk.img, and uncompressed system.img
$kernelPath  = Join-Path $bootDir "kernel"
$origInitrd  = Join-Path $bootDir "initrd.img"
$ramdiskPath = Join-Path $fastDir "ramdisk.img"
$systemPath  = Join-Path $fastDir "system.img"

if (-not (Test-Path $kernelPath) -or -not (Test-Path $origInitrd)) {
    Write-Host "[4/6] Extracting kernel and initrd.img..." -ForegroundColor Cyan
    & $sevenZip x -y "-o$bootDir" $isoPath kernel initrd.img | Select-Object -Last 4
    if ($LASTEXITCODE -ne 0) { throw "Failed to extract kernel/initrd.img" }
}

if (-not (Test-Path $ramdiskPath) -or -not (Test-Path $systemPath)) {
    Write-Host "[4/6] Extracting ramdisk.img and decompressing system.img (~2.4 GB)..." -ForegroundColor Cyan
    & $sevenZip x -y "-o$fastDir" $isoPath ramdisk.img system.sfs | Select-Object -Last 4
    if ($LASTEXITCODE -ne 0) { throw "Failed to extract ramdisk.img/system.sfs" }

    $sfsPath = Join-Path $fastDir "system.sfs"
    & $sevenZip x -y "-o$fastDir" $sfsPath system.img | Select-Object -Last 4
    if ($LASTEXITCODE -ne 0) { throw "Failed to decompress system.img from system.sfs" }
    Remove-Item -Force $sfsPath -ErrorAction SilentlyContinue
} else {
    Write-Host "[4/6] Uncompressed system.img and boot files already extracted." -ForegroundColor Green
}

# 5. Build patched initrd-fast.img (fast dexopt=extract + auto ADB over TCP)
$fastInitrd = Join-Path $bootDir "initrd-fast.img"
if ($ForceRebuildInitrd -or -not (Test-Path $fastInitrd)) {
    Write-Host "[5/6] Building patched initrd-fast.img (dexopt=extract + auto ADB)..." -ForegroundColor Cyan
    Add-Type -TypeDefinition @"
using System;
using System.IO;
using System.IO.Compression;
using System.Text;

public class AndroidInitrdPatcher {
    static void WriteEntry(Stream s, string name, uint mode, byte[] data) {
        byte[] nameBytes = Encoding.ASCII.GetBytes(name + "\0");
        uint namesize = (uint)nameBytes.Length;
        uint filesize = (uint)(data != null ? data.Length : 0);
        string hdr = string.Format(
            "070701{0:X8}{1:X8}{2:X8}{3:X8}{4:X8}{5:X8}{6:X8}{7:X8}{8:X8}{9:X8}{10:X8}{11:X8}{12:X8}",
            1000, mode, 0, 0, 1, 0, filesize, 0, 0, 0, 0, namesize, 0
        );
        byte[] hdrBytes = Encoding.ASCII.GetBytes(hdr);
        s.Write(hdrBytes, 0, hdrBytes.Length);
        s.Write(nameBytes, 0, nameBytes.Length);
        int pad1 = (4 - ((hdrBytes.Length + nameBytes.Length) % 4)) % 4;
        for (int i = 0; i < pad1; i++) s.WriteByte(0);
        if (filesize > 0) {
            s.Write(data, 0, data.Length);
            int pad2 = (4 - ((int)filesize % 4)) % 4;
            for (int i = 0; i < pad2; i++) s.WriteByte(0);
        }
    }

    public static void CreateOverlay(string origInitrd, string outInitrd, string scriptContent) {
        byte[] origBytes = File.ReadAllBytes(origInitrd);
        using (var ms = new MemoryStream()) {
            using (var gz = new GZipStream(ms, CompressionMode.Compress, true)) {
                WriteEntry(gz, "scripts", 0x41ED, null);
                byte[] scriptBytes = Encoding.ASCII.GetBytes(scriptContent.Replace("\r\n", "\n"));
                WriteEntry(gz, "scripts/9-fastboot", 0x81ED, scriptBytes);
                WriteEntry(gz, "TRAILER!!!", 0, null);
            }
            byte[] overlayGz = ms.ToArray();
            using (var fs = new FileStream(outInitrd, FileMode.Create, FileAccess.Write)) {
                fs.Write(origBytes, 0, origBytes.Length);
                int pad = (4 - (origBytes.Length % 4)) % 4;
                for (int i = 0; i < pad; i++) fs.WriteByte(0);
                fs.Write(overlayGz, 0, overlayGz.Length);
            }
        }
    }
}
"@

    $patchScript = @'
# Fast-boot patch for software QEMU TCG
if [ -f /android/default.prop ]; then
    sed -i \
      -e 's/^pm\.dexopt\.first-boot=.*/pm.dexopt.first-boot=extract/' \
      -e 's/^pm\.dexopt\.boot=.*/pm.dexopt.boot=extract/' \
      -e 's/^pm\.dexopt\.install=.*/pm.dexopt.install=extract/' \
      -e 's/^pm\.dexopt\.bg-dexopt=.*/pm.dexopt.bg-dexopt=extract/' \
      -e 's/^pm\.dexopt\.ab-ota=.*/pm.dexopt.ab-ota=extract/' \
      -e 's/^pm\.dexopt\.inactive=.*/pm.dexopt.inactive=extract/' \
      -e 's/^pm\.dexopt\.shared=.*/pm.dexopt.shared=extract/' \
      /android/default.prop
    echo "dalvik.vm.dex2oat-filter=extract" >> /android/default.prop
    echo "dalvik.vm.image-dex2oat-filter=extract" >> /android/default.prop
    echo "ro.adb.secure=0" >> /android/default.prop
    echo "service.adb.tcp.port=5555" >> /android/default.prop
    echo "persist.adb.tcp.port=5555" >> /android/default.prop
fi
if [ -f /android/init.rc ]; then
    printf '\non boot\n    setprop service.adb.tcp.port 5555\n    start adbd\n' >> /android/init.rc
fi
'@
    [AndroidInitrdPatcher]::CreateOverlay($origInitrd, $fastInitrd, $patchScript)
} else {
    Write-Host "[5/6] initrd-fast.img already built." -ForegroundColor Green
}

# 6. Create sparse qcow2 virtual disks
$qemuImg  = Join-Path $qemuDir "qemu-img.exe"
$snapDisk = Join-Path $disksDir "android-snapshot.qcow2"
$mainDisk = Join-Path $disksDir "android-disk.qcow2"

Write-Host "[6/6] Ensuring virtual disks exist..." -ForegroundColor Cyan
if (-not (Test-Path $snapDisk)) {
    & $qemuImg create -f qcow2 $snapDisk 4G | Out-Null
}
if (-not (Test-Path $mainDisk)) {
    & $qemuImg create -f qcow2 $mainDisk 16G | Out-Null
}

# Clean up empty downloads dir
Remove-Item -Recurse -Force $downloadsDir -ErrorAction SilentlyContinue

Write-Host ""
Write-Host "============================================================" -ForegroundColor Green
Write-Host " Setup Complete! (Zero admin rights used)" -ForegroundColor Green
Write-Host "============================================================" -ForegroundColor Green
Write-Host " Next steps:"
Write-Host "  1. Double-click Start-Android-Live.bat to boot Android 9.0."
Write-Host "  2. Once on the Home screen, run Save-Instant-Snapshot.bat."
Write-Host "  3. After that, use Start-Android-Instant.bat for ~3s boots!"
