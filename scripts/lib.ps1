# lib.ps1 — shared helpers for the Jade Windows Rice scripts.
# Dot-source this file from the other scripts. Windows PowerShell 5.1+.

$ErrorActionPreference = 'Stop'

# Run an external program without letting its stderr text terminate the script.
# Returns the process exit code. Output is echoed through Write-Info.
function Invoke-Native {
    param(
        [string]$FilePath,
        [string[]]$Arguments,
        [switch]$Quiet
    )
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $out  = & $FilePath @Arguments 2>&1
        $code = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prev
    }
    if (-not $Quiet) {
        $out | ForEach-Object { Write-Info (("$_" | Out-String).Trim()) }
    }
    return $code
}

function Get-RepoRoot {
    param([string]$ScriptDir)
    return (Split-Path -Parent $ScriptDir)
}

function Write-Step { param([string]$Message) Write-Host "`n==> $Message" -ForegroundColor Cyan }
function Write-Ok   { param([string]$Message) Write-Host "  [ok] $Message"  -ForegroundColor Green }
function Write-Warn { param([string]$Message) Write-Host "  [!!] $Message"  -ForegroundColor Yellow }
function Write-Info { param([string]$Message) Write-Host "  [--] $Message"  -ForegroundColor DarkGray }

function Test-Admin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $pr = New-Object Security.Principal.WindowsPrincipal($id)
    return $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Get-OSBuild {
    return [int](Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').CurrentBuildNumber
}

# Returns a hashtable of the live config locations this rice touches.
function Get-RicePaths {
    $repo = $env:JADE_REPO_ROOT
    if (-not $repo) { $repo = (Get-Location).Path }
    return @{
        Repo             = $repo
        BackupRoot       = Join-Path $repo 'backups'
        YasbDir          = Join-Path $env:USERPROFILE '.config\yasb'
        NilesoftDir      = Join-Path $env:ProgramFiles 'Nilesoft Shell'
        FlowThemeDir     = Join-Path $env:APPDATA 'FlowLauncher\Themes'
        FlowSettings     = Join-Path $env:APPDATA 'FlowLauncher\Settings\Settings.json'
        WallpaperDir     = Join-Path $env:USERPROFILE 'Pictures\Wallpapers\Jade'
        TerminalSettings = Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'
        FontsDir         = Join-Path $env:WINDIR 'Fonts'
        FontUserDir      = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
    }
}

$script:RegKeys = @(
    'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize',
    'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced',
    'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects',
    'HKCU\Control Panel\Desktop',
    'HKCU\Software\Microsoft\Windows\DWM'
)

# Copy a file if it exists, into a destination directory, preserving name.
function Copy-IfExists {
    param([string]$Source, [string]$DestinationDir)
    if (Test-Path -LiteralPath $Source) {
        New-Item -ItemType Directory -Force -Path $DestinationDir | Out-Null
        Copy-Item -LiteralPath $Source -Destination $DestinationDir -Force
        return $true
    }
    return $false
}

# Create a timestamped backup of all live rice state. Returns the backup path.
function New-RiceBackup {
    param([hashtable]$Paths, [string]$Label = 'backup')
    $stamp  = Get-Date -Format 'yyyyMMdd-HHmmss'
    $target = Join-Path $Paths.BackupRoot "$stamp-$Label"
    New-Item -ItemType Directory -Force -Path $target | Out-Null

    $manifest = @{ created = (Get-Date).ToString('o'); items = @() }

    # Files
    $fileMap = @{
        (Join-Path $Paths.YasbDir 'config.yaml')      = 'yasb-config.yaml'
        (Join-Path $Paths.YasbDir 'styles.css')       = 'yasb-styles.css'
        (Join-Path $Paths.NilesoftDir 'shell.nss')    = 'nilesoft-shell.nss'
        (Join-Path $Paths.FlowThemeDir 'Monochrome Dark.xaml') = 'flow-Monochrome-Dark.xaml'
        $Paths.TerminalSettings                       = 'terminal-settings.json'
        $Paths.FlowSettings                           = 'flow-settings.json'
    }
    foreach ($src in $fileMap.Keys) {
        if (Test-Path -LiteralPath $src) {
            Copy-Item -LiteralPath $src -Destination (Join-Path $target $fileMap[$src]) -Force
            $manifest.items += $fileMap[$src]
        }
    }

    # Nilesoft imports folder
    $imports = Join-Path $Paths.NilesoftDir 'imports'
    if (Test-Path -LiteralPath $imports) {
        Copy-Item -LiteralPath $imports -Destination (Join-Path $target 'nilesoft-imports') -Recurse -Force
        $manifest.items += 'nilesoft-imports/'
    }

    # Registry export
    foreach ($key in $script:RegKeys) {
        $leaf = ($key -replace '^HKCU\\', '' -replace '[\\/:*?"<>|]', '_')
        $out  = Join-Path $target "reg-$leaf.reg"
        Invoke-Native 'reg.exe' @('export', $key, $out, '/y') -Quiet | Out-Null
    }
    $manifest.items += 'registry/*.reg'

    $manifest | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $target 'manifest.json') -Encoding UTF8
    Write-Ok "Backup written to $target"
    return $target
}

# Restore registry .reg files from a backup folder (interactive-safe).
function Restore-RegistryFromBackup {
    param([string]$BackupPath)
    $regs = Get-ChildItem -LiteralPath $BackupPath -Filter 'reg-*.reg' -ErrorAction SilentlyContinue
    foreach ($r in $regs) {
        $code = Invoke-Native 'reg.exe' @('import', $r.FullName) -Quiet
        if ($code -eq 0) { Write-Ok "Imported $($r.Name)" }
        else { Write-Warn "Could not import $($r.Name)" }
    }
}

function Get-FirstExisting {
    param([string[]]$Candidates)
    foreach ($c in $Candidates) { if ($c -and (Test-Path -LiteralPath $c)) { return $c } }
    return $null
}
