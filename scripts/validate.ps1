<#
.SYNOPSIS
    Проверяет целостность и синтаксис всех скриптов и конфигов проекта SimpliOS.
#>
$ErrorActionPreference = "Stop"
$ProjectDir = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$Errors = @()

function Add-Err($msg) {
    $script:Errors += $msg
    Write-Host "[FAIL] $msg" -ForegroundColor Red
}

function Add-Ok($msg) {
    Write-Host "[ OK ] $msg" -ForegroundColor Green
}

Write-Host "=== Проверка проекта SimpliOS: $ProjectDir ===" -ForegroundColor Cyan

# 1. Проверка синтаксиса всех PowerShell-скриптов
Get-ChildItem -Path $ProjectDir -Recurse -Filter "*.ps1" | ForEach-Object {
    $tokens = $null
    $parseErrors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($_.FullName, [ref]$tokens, [ref]$parseErrors)
    if ($parseErrors -and $parseErrors.Count -gt 0) {
        foreach ($e in $parseErrors) {
            Add-Err "PS1 синтаксис $($_.Name): $($e.Message)"
        }
    } else {
        Add-Ok "PowerShell синтаксис: $($_.Name)"
    }
}

# 2. Проверка наличия и заголовков Bash-скриптов (и bash -n, если bash доступен)
$BashFiles = @(
    (Join-Path $ProjectDir "build.sh")
)
$BashFiles += Get-ChildItem -Path (Join-Path $ProjectDir "config\hooks\normal") -Filter "*.hook.chroot" | ForEach-Object { $_.FullName }
$BashFiles += Get-ChildItem -Path (Join-Path $ProjectDir "config\includes.chroot\usr\local\bin") -File | ForEach-Object { $_.FullName }

$BashExe = Get-Command "bash.exe" -ErrorAction SilentlyContinue
if (-not $BashExe -and (Test-Path "C:\Program Files\Git\bin\bash.exe")) {
    $BashExe = Get-Item "C:\Program Files\Git\bin\bash.exe"
}

foreach ($bf in $BashFiles) {
    if (-not (Test-Path $bf)) {
        Add-Err "Отсутствует скрипт: $bf"
        continue
    }
    $firstLine = (Get-Content -Path $bf -TotalCount 1)
    if ($firstLine -notmatch "^#!/usr/bin/env bash") {
        Add-Err "Некорректный shebang в $bf : $firstLine"
    }
    if ($BashExe) {
        $tmpLf = [System.IO.Path]::GetTempFileName()
        try {
            $raw = [System.IO.File]::ReadAllText($bf) -replace "`r`n", "`n"
            [System.IO.File]::WriteAllText($tmpLf, $raw, (New-Object System.Text.UTF8Encoding($false)))
            $out = & $BashExe.FullName -n $tmpLf 2>&1
            if ($LASTEXITCODE -ne 0) {
                Add-Err "Bash синтаксис $(Split-Path -Leaf $bf): $out"
            } else {
                Add-Ok "Bash синтаксис (bash -n): $(Split-Path -Leaf $bf)"
            }
        } finally {
            Remove-Item -Force -ErrorAction SilentlyContinue $tmpLf
        }
    } else {
        Add-Ok "Bash shebang проверен: $(Split-Path -Leaf $bf)"
    }
}

# 3. Проверка .desktop файлов
Get-ChildItem -Path (Join-Path $ProjectDir "config") -Recurse -Filter "*.desktop" | ForEach-Object {
    $content = Get-Content -Path $_.FullName -Raw
    if ($content -notmatch "\[Desktop Entry\]" -or $content -notmatch "Type=" -or $content -notmatch "Name=") {
        Add-Err "Некорректный .desktop файл: $($_.FullName)"
    } elseif ($content -notmatch "(Exec=|URL=)") {
        Add-Err "Нет Exec= или URL= в .desktop файле: $($_.FullName)"
    } else {
        Add-Ok ".desktop файл корректен: $($_.Name)"
    }
}

# 4. Проверка XML (SVG-логотип)
try {
    [xml](Get-Content -Path (Join-Path $ProjectDir "config\includes.chroot\etc\calamares\branding\simplios\logo.svg") -Raw) | Out-Null
    Add-Ok "SVG-логотип (XML) корректен"
} catch {
    Add-Err "Ошибка XML в logo.svg: $_"
}

# 5. Проверка JSON-политики Google Chrome внутри хука 0200
$ChromeHook = Get-Content -Path (Join-Path $ProjectDir "config\hooks\normal\0200-install-google-chrome.hook.chroot") -Raw
if ($ChromeHook -match "(?s)simplios\.json <<'EOF'\r?\n(.*?)\r?\nEOF") {
    try {
        $Matches[1] | ConvertFrom-Json | Out-Null
        Add-Ok "JSON-политика Google Chrome корректна"
    } catch {
        Add-Err "Невалидный JSON в 0200-install-google-chrome.hook.chroot: $_"
    }
} else {
    Add-Err "Не найден блок simplios.json в хуке Google Chrome"
}

# 6. Проверка XML fontconfig внутри хука 0100
$LocaleHook = Get-Content -Path (Join-Path $ProjectDir "config\hooks\normal\0100-locale-keyboard-timezone.hook.chroot") -Raw
if ($LocaleHook -match "(?s)local\.conf <<'EOF'\r?\n(.*?)\r?\nEOF") {
    try {
        $xmlClean = $Matches[1] -replace "<!DOCTYPE[^>]+>", ""
        [xml]$xmlClean | Out-Null
        Add-Ok "XML fontconfig в 0100 хуке корректен"
    } catch {
        Add-Err "Невалидный XML fontconfig в 0100 хуке: $_"
    }
} else {
    Add-Err "Не найден блок local.conf в 0100 хуке"
}

# 7. Проверка перекрёстных ссылок на внутренние файлы SimpliOS
$RequiredIncludes = @(
    "config\includes.chroot\usr\local\bin\simplios-first-login",
    "config\includes.chroot\usr\local\bin\simplios-run-exe",
    "config\includes.chroot\usr\local\bin\simplios-install-bottles",
    "config\includes.chroot\usr\share\simplios\welcome\index.html",
    "config\includes.chroot\etc\calamares\branding\simplios\branding.desc",
    "config\includes.chroot\etc\calamares\branding\simplios\show.qml",
    "config\includes.chroot\etc\skel\.config\kdeglobals",
    "config\includes.chroot\etc\skel\.config\kxkbrc",
    "config\includes.chroot\etc\skel\.config\kwinrc",
    "config\includes.chroot\etc\skel\.config\kglobalshortcutsrc",
    "config\includes.chroot\etc\skel\.config\dolphinrc",
    "config\includes.chroot\etc\skel\.config\mimeapps.list",
    "config\includes.chroot\etc\skel\.config\autostart\simplios-first-login.desktop"
)

foreach ($rel in $RequiredIncludes) {
    $full = Join-Path $ProjectDir $rel
    if (Test-Path $full) {
        Add-Ok "Файл на месте: $rel"
    } else {
        Add-Err "Отсутствует обязательный файл: $rel"
    }
}

Write-Host ""
if ($Errors.Count -gt 0) {
    Write-Host "Найдено ошибок: $($Errors.Count)" -ForegroundColor Red
    exit 1
} else {
    Write-Host "ВСЕ ПРОВЕРКИ ПРОЙДЕНЫ УСПЕШНО!" -ForegroundColor Green
    exit 0
}
