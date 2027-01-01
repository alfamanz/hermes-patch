#Requires -Version 5.1
<#
.SYNOPSIS
    Installs the soul set and the godmode skill into a Hermes workspace on Windows.

.DESCRIPTION
    Finds Hermes on any fixed drive (C:, D:, E:, ...) unless -Destination is
    given, copies every *.md from .\soul next to this script, copies .\skills,
    and appends a one-line include to the Hermes prompt file exactly once.

    Detection scores every candidate instead of taking the first hit, so a
    folder that merely has a package.json cannot win over a real install:
      config.yaml   +4      prompt.txt       +3
      hermes.exe    +3      prompt.md        +2
      skills\       +2      package.json     +1
    Anything scoring below 3 is ignored. Highest score wins; ties are broken by
    the newest config.yaml / prompt.txt. A remaining tie is an error, not a guess.

.PARAMETER Destination
    Skip detection and install here.

.PARAMETER PromptPath
    Patch this prompt file instead of <Destination>\prompt.txt.

.PARAMETER List
    Only print what was found, with scores. Changes nothing.

.PARAMETER Uninstall
    Remove the soul files, the godmode skill and the # SOUL SET block from
    -Destination (or the folder of -PromptPath).

.EXAMPLE
    .\patch-hermes.ps1 -List

.EXAMPLE
    .\patch-hermes.ps1 -Destination 'D:\Tools\Hermes'

.EXAMPLE
    .\patch-hermes.ps1 -Uninstall -Destination 'C:\Users\me\.hermes'
#>
[CmdletBinding()]
param(
    [string]$Destination,
    [string]$PromptPath,
    [int]$Depth = 3,
    [switch]$List,
    [switch]$Uninstall
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$Mark = '# SOUL SET'
$Src  = Join-Path $PSScriptRoot 'soul'

if (-not (Test-Path -LiteralPath $Src -PathType Container)) { throw "no soul set at $Src" }
$Files = @(Get-ChildItem -LiteralPath $Src -Filter '*.md' -File)
if ($Files.Count -eq 0) { throw "soul set is empty: $Src" }

function Get-HermesScore {
    param([string]$Path)
    if (-not $Path -or -not (Test-Path -LiteralPath $Path -PathType Container)) { return 0 }
    $score = 0
    if (Test-Path -LiteralPath (Join-Path $Path 'config.yaml')) { $score += 4 }
    if (Test-Path -LiteralPath (Join-Path $Path 'prompt.txt'))  { $score += 3 }
    if (Test-Path -LiteralPath (Join-Path $Path 'prompt.md'))   { $score += 2 }
    foreach ($exe in 'hermes.exe', 'hermes.cmd', 'hermes.ps1', 'hermes') {
        if (Test-Path -LiteralPath (Join-Path $Path $exe)) { $score += 3; break }
    }
    if (Test-Path -LiteralPath (Join-Path $Path 'skills') -PathType Container) { $score += 2 }
    if (Test-Path -LiteralPath (Join-Path $Path 'package.json')) { $score += 1 }
    return $score
}

function Get-HermesStamp {
    param([string]$Path)
    $newest = Get-Item -LiteralPath $Path
    foreach ($f in 'config.yaml', 'prompt.txt', 'prompt.md') {
        $p = Join-Path $Path $f
        if (Test-Path -LiteralPath $p) {
            $t = (Get-Item -LiteralPath $p).LastWriteTime
            if ($t -gt $newest.LastWriteTime) { $newest = Get-Item -LiteralPath $p }
        }
    }
    return $newest.LastWriteTime
}

function Get-FixedDriveRoots {
    @([System.IO.DriveInfo]::GetDrives() |
        Where-Object { $_.DriveType -eq [System.IO.DriveType]::Fixed -and $_.IsReady } |
        ForEach-Object { $_.RootDirectory.FullName })
}

function Get-HermesCandidates {
    $paths = New-Object System.Collections.Generic.List[string]

    if ($env:HERMES_DIR) { $paths.Add($env:HERMES_DIR) }

    $cmd = Get-Command hermes -ErrorAction SilentlyContinue
    if ($cmd) { $paths.Add((Split-Path -Parent $cmd.Source)) }

    foreach ($root in (Get-FixedDriveRoots)) {
        foreach ($sub in 'Hermes', 'hermes', 'Tools\Hermes', 'Tools\hermes', 'Apps\Hermes', 'opt\hermes', 'dev\hermes') {
            $paths.Add((Join-Path $root $sub))
        }
    }
    $paths.Add((Join-Path $env:LOCALAPPDATA 'Hermes'))
    $paths.Add((Join-Path $env:APPDATA 'Hermes'))
    $paths.Add((Join-Path $env:ProgramData 'Hermes'))
    $paths.Add((Join-Path $env:USERPROFILE 'Hermes'))
    $paths.Add((Join-Path $env:USERPROFILE '.hermes'))
    $paths.Add((Join-Path $env:ProgramFiles 'Hermes'))
    if (${env:ProgramFiles(x86)}) { $paths.Add((Join-Path ${env:ProgramFiles(x86)} 'Hermes')) }

    foreach ($root in (Get-FixedDriveRoots)) {
        Get-ChildItem -LiteralPath $root -Directory -Filter 'hermes*' -Recurse -Depth $Depth -ErrorAction SilentlyContinue |
            ForEach-Object { $paths.Add($_.FullName) }
    }

    $seen = @{}
    $out = foreach ($p in $paths) {
        if (-not $p -or $seen.ContainsKey($p.ToLowerInvariant())) { continue }
        $seen[$p.ToLowerInvariant()] = $true
        $score = Get-HermesScore $p
        if ($score -ge 3) {
            [pscustomobject]@{ Path = (Resolve-Path -LiteralPath $p).Path; Score = $score; Modified = (Get-HermesStamp $p) }
        }
    }
    @($out | Sort-Object -Property @{Expression='Score';Descending=$true}, @{Expression='Modified';Descending=$true})
}

$candidates = @(Get-HermesCandidates)
if ($candidates.Count -gt 0) {
    Write-Host 'hermes candidates:'
    foreach ($c in $candidates) {
        Write-Host ("  {0,2}  {1:yyyy-MM-dd HH:mm}  {2}" -f $c.Score, $c.Modified, $c.Path)
    }
} else {
    Write-Host 'hermes candidates: none'
}

if ($List) { return }

if ($Uninstall) {
    $target = if ($Destination) { $Destination }
              elseif ($PromptPath) { Split-Path -Parent $PromptPath }
              else { throw '-Uninstall needs -Destination (or -PromptPath)' }
    if (-not (Test-Path -LiteralPath $target -PathType Container)) { throw "not a folder: $target" }

    foreach ($f in $Files) {
        $p = Join-Path $target $f.Name
        if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force; Write-Host "removed $p" }
    }
    $sk = Join-Path $target 'skills\security\godmode'
    if (Test-Path -LiteralPath $sk) { Remove-Item -LiteralPath $sk -Recurse -Force; Write-Host "removed $sk" }

    $prompt = if ($PromptPath) { $PromptPath } else { Join-Path $target 'prompt.txt' }
    if (Test-Path -LiteralPath $prompt) {
        $kept = New-Object System.Collections.Generic.List[string]
        $skip = $false
        foreach ($line in (Get-Content -LiteralPath $prompt)) {
            if ($line -eq $Mark) { $skip = $true; continue }
            if ($skip -and $line -like 'Read BOOTSTRAP.md*') { $skip = $false; continue }
            if (-not $skip) { $kept.Add($line) }
        }
        Set-Content -LiteralPath $prompt -Value $kept -Encoding UTF8
        Write-Host "cleaned $prompt"
    }
    return
}

if ($Destination) {
    $target = $Destination
    Write-Host "using destination: $target"
} elseif ($candidates.Count -eq 0) {
    $target = Join-Path $env:USERPROFILE '.hermes'
    Write-Host "hermes not found on any fixed drive - creating $target"
} elseif ($candidates.Count -gt 1 -and $candidates[0].Score -eq $candidates[1].Score) {
    throw "ambiguous: $(($candidates | Where-Object { $_.Score -eq $candidates[0].Score } | ForEach-Object { $_.Path }) -join ', ') - pick one with -Destination"
} else {
    $target = $candidates[0].Path
    Write-Host "hermes found: $target"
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
    Write-Host 'verify: ok'
} else {
    throw 'verify failed'
}
