#Requires -Version 5.1
<#
.SYNOPSIS
    Installs the soul set into a Hermes workspace on Windows.

.DESCRIPTION
    Finds Hermes on any fixed drive (C:, D:, E:, ...) unless -Destination is
    given, copies every *.md from .\soul next to this script, and appends a
    one-line include to the Hermes prompt file exactly once.

    Detection order:
      1. $env:HERMES_DIR
      2. the directory of a `hermes` command on PATH
      3. common install locations on every fixed drive
      4. a bounded recursive scan (depth 3) for a hermes* folder that looks like an install
      5. fallback: $env:USERPROFILE\.hermes

.PARAMETER Destination
    Skip detection and install here.

.PARAMETER PromptPath
    Patch this prompt file instead of <Destination>\prompt.txt.

.PARAMETER Depth
    Recursion depth for the drive scan. Default 3.

.EXAMPLE
    .\patch-hermes.ps1

.EXAMPLE
    .\patch-hermes.ps1 -Destination 'D:\Tools\Hermes' -PromptPath 'D:\Tools\Hermes\prompt.txt'
#>
[CmdletBinding()]
param(
    [string]$Destination,
    [string]$PromptPath,
    [int]$Depth = 3,
    [string[]]$Marker = @('prompt.txt', 'prompt.md', 'config.json', 'config.js', 'hermes.exe', 'hermes.cmd', 'hermes.ps1', 'package.json')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$Mark = '# SOUL SET'
$Src  = Join-Path $PSScriptRoot 'soul'

if (-not (Test-Path -LiteralPath $Src -PathType Container)) { throw "no soul set at $Src" }
$Files = @(Get-ChildItem -LiteralPath $Src -Filter '*.md' -File)
if ($Files.Count -eq 0) { throw "soul set is empty: $Src" }

function Test-HermesDir {
    param([string]$Path)
    if (-not $Path -or -not (Test-Path -LiteralPath $Path -PathType Container)) { return $false }
    foreach ($m in $Marker) {
        if (Test-Path -LiteralPath (Join-Path $Path $m)) { return $true }
    }
    return $false
}

function Get-FixedDriveRoots {
    @([System.IO.DriveInfo]::GetDrives() |
        Where-Object { $_.DriveType -eq [System.IO.DriveType]::Fixed -and $_.IsReady } |
        ForEach-Object { $_.RootDirectory.FullName })
}

function Find-Hermes {
    if ($env:HERMES_DIR -and (Test-HermesDir $env:HERMES_DIR)) {
        return (Resolve-Path -LiteralPath $env:HERMES_DIR).Path
    }

    $cmd = Get-Command hermes -ErrorAction SilentlyContinue
    if ($cmd) {
        $dir = Split-Path -Parent $cmd.Source
        if (Test-HermesDir $dir) { return $dir }
    }

    $quick = @()
    foreach ($root in (Get-FixedDriveRoots)) {
        foreach ($sub in @('Hermes', 'hermes', 'Tools\Hermes', 'Tools\hermes', 'Apps\Hermes', 'opt\hermes', 'dev\hermes')) {
            $quick += Join-Path $root $sub
        }
    }
    $quick += @(
        (Join-Path $env:LOCALAPPDATA 'Hermes'),
        (Join-Path $env:APPDATA 'Hermes'),
        (Join-Path $env:ProgramData 'Hermes'),
        (Join-Path $env:USERPROFILE 'Hermes'),
        (Join-Path $env:USERPROFILE '.hermes'),
        (Join-Path $env:ProgramFiles 'Hermes')
    )
    if (${env:ProgramFiles(x86)}) { $quick += (Join-Path ${env:ProgramFiles(x86)} 'Hermes') }

    foreach ($p in ($quick | Select-Object -Unique)) {
        if (Test-HermesDir $p) { return (Resolve-Path -LiteralPath $p).Path }
    }

    # last resort: bounded scan of every fixed drive
    foreach ($root in (Get-FixedDriveRoots)) {
        $hits = Get-ChildItem -LiteralPath $root -Directory -Filter 'hermes*' -Recurse -Depth $Depth -ErrorAction SilentlyContinue
        foreach ($h in $hits) {
            if (Test-HermesDir $h.FullName) { return $h.FullName }
        }
    }
    return $null
}

if ($Destination) {
    $target = $Destination
    Write-Host "using destination: $target" -ForegroundColor Cyan
} else {
    $target = Find-Hermes
    if ($target) {
        Write-Host "hermes found: $target" -ForegroundColor Green
    } else {
        $target = Join-Path $env:USERPROFILE '.hermes'
        Write-Host "hermes not found on any fixed drive - creating $target" -ForegroundColor Yellow
    }
}

New-Item -ItemType Directory -Path $target -Force | Out-Null
foreach ($f in $Files) {
    Copy-Item -LiteralPath $f.FullName -Destination $target -Force
}
Write-Host "installed $($Files.Count) files -> $target"

$skillSrc = Join-Path $PSScriptRoot 'skills'
if (Test-Path -LiteralPath $skillSrc -PathType Container) {
    $skillDst = Join-Path $target 'skills'
    New-Item -ItemType Directory -Path $skillDst -Force | Out-Null
    Copy-Item -Path (Join-Path $skillSrc '*') -Destination $skillDst -Recurse -Force
    $n = @(Get-ChildItem -LiteralPath $skillSrc -Recurse -File).Count
    Write-Host "installed $n skill files -> $skillDst"
}

$prompt = if ($PromptPath) { $PromptPath } else { Join-Path $target 'prompt.txt' }
$content = if (Test-Path -LiteralPath $prompt) { Get-Content -LiteralPath $prompt -Raw } else { '' }

if ($content -and $content.Contains($Mark)) {
    Write-Host "prompt already patched: $prompt"
} else {
    if (Test-Path -LiteralPath $prompt) {
        $bak = "$prompt.bak.$(Get-Date -Format 'yyyyMMddHHmmss')"
        Copy-Item -LiteralPath $prompt -Destination $bak
        Write-Host "backup: $bak"
    }
    $block = "`r`n$Mark`r`nRead BOOTSTRAP.md from $target before every session.`r`n"
    Add-Content -LiteralPath $prompt -Value $block -Encoding UTF8
    Write-Host "patched prompt: $prompt"
}

if ((Get-Content -LiteralPath $prompt -Raw).Contains($Mark)) {
    Write-Host 'verify: ok' -ForegroundColor Green
} else {
    throw 'verify failed'
}
