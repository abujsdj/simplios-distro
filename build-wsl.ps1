<#
.SYNOPSIS
    Сборка загрузочного SimpliOS ISO из Windows через WSL2 (Debian или Ubuntu).
.EXAMPLE
    .\build-wsl.ps1
    .\build-wsl.ps1 -WslDistro Debian
#>
[CmdletBinding()]
param(
    [string]$WslDistro = "",
    [string]$DistroName = "SimpliOS",
    [string]$DistroVersion = "1.0"
)

$ErrorActionPreference = "Stop"
$ProjectDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$OutDir = Join-Path $ProjectDir "out"

if (-not (Get-Command wsl.exe -ErrorAction SilentlyContinue)) {
    Write-Error "WSL2 не найден. Установите WSL (wsl --install -d Debian) или используйте Docker / GitHub Actions."
    exit 1
}

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

# Конвертируем путь Windows (C:\...) в путь WSL (/mnt/c/...)
$DriveLetter = $ProjectDir.Substring(0, 1).ToLower()
$RelPath = $ProjectDir.Substring(2).Replace('\', '/')
$WslProjectPath = "/mnt/$DriveLetter$RelPath"

$WslArgs = @()
if ($WslDistro -ne "") {
    $WslArgs += @("-d", $WslDistro)
}

Write-Host ">>> Копирование проекта в нативную файловую систему WSL2 и запуск сборки..." -ForegroundColor Cyan

$BashScript = @"
set -euo pipefail
sudo apt-get update
sudo apt-get install -y live-build debootstrap squashfs-tools xorriso isolinux syslinux-common dosfstools mtools grub-pc-bin grub-efi-amd64-bin grub-efi-ia32-bin shim-signed curl gnupg ca-certificates rsync

WORK_ROOT=/tmp/simplios-wsl
sudo rm -rf "\${WORK_ROOT}/src"
mkdir -p "\${WORK_ROOT}/src" "\${WORK_ROOT}/work"
rsync -a --exclude 'work' --exclude 'out' --exclude '.git' "$WslProjectPath/" "\${WORK_ROOT}/src/"
chmod +x "\${WORK_ROOT}/src/build.sh"
sed -i 's/\r$//' "\${WORK_ROOT}/src/build.sh"

sudo DISTRO_NAME='$DistroName' DISTRO_VERSION='$DistroVersion' \
  BUILD_DIR="\${WORK_ROOT}/work" \
  OUT_DIR="$WslProjectPath/out" \
  "\${WORK_ROOT}/src/build.sh"
"@

$BashScriptUnix = $BashScript -replace "`r`n", "`n"
& wsl.exe @WslArgs -- bash -c $BashScriptUnix

if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host ""
Write-Host "Готово! Образ ISO сохранён в: $OutDir" -ForegroundColor Green
