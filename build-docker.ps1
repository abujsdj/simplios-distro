<#
.SYNOPSIS
    Сборка загрузочного SimpliOS ISO из Windows через Docker Desktop.
.EXAMPLE
    .\build-docker.ps1
#>
[CmdletBinding()]
param(
    [string]$DistroName = "SimpliOS",
    [string]$DistroVersion = "1.0"
)

$ErrorActionPreference = "Stop"
$ProjectDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$OutDir = Join-Path $ProjectDir "out"

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Error "Docker не найден. Установите Docker Desktop или используйте build-wsl.ps1 / GitHub Actions."
    exit 1
}

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

Write-Host ">>> Шаг 1/2: Подготовка Docker-образа сборщика (Debian Bookworm + live-build)..." -ForegroundColor Cyan
docker build -t simplios-builder -f (Join-Path $ProjectDir "Dockerfile.builder") $ProjectDir
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host ">>> Шаг 2/2: Сборка ISO-образа внутри Linux-контейнера..." -ForegroundColor Cyan
# Важно: сборка идёт в /tmp/simplios-work (внутри Linux FS), чтобы избежать проблем прав NTFS
$ContainerCmd = @"
set -euo pipefail
rm -rf /tmp/simplios-src /tmp/simplios-work
cp -a /src /tmp/simplios-src
chmod +x /tmp/simplios-src/build.sh
sed -i 's/\r$//' /tmp/simplios-src/build.sh
DISTRO_NAME='$DistroName' DISTRO_VERSION='$DistroVersion' BUILD_DIR=/tmp/simplios-work OUT_DIR=/src/out /tmp/simplios-src/build.sh
"@

docker run --rm --privileged `
    -v "${ProjectDir}:/src" `
    simplios-builder `
    $ContainerCmd

if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host ""
Write-Host "Готово! Проверьте папку: $OutDir" -ForegroundColor Green
