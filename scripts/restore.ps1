# restore.ps1 — restore files and registry values from a backup.
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\scripts\restore.ps1
#   powershell -ExecutionPolicy Bypass -File .\scripts\restore.ps1 -BackupPath .\backups\20261211-101735-backup
param(
    [string]$BackupPath,
    [switch]$NoRegistry
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $scriptDir 'lib.ps1')
$env:JADE_REPO_ROOT = (Get-RepoRoot $scriptDir)
$paths = Get-RicePaths

if (-not (Test-Admin)) {
    Write-Warn 'Not running as Administrator. File restores may fail.'
}

# Pick the newest backup if none supplied.
if (-not $BackupPath) {
    if (-not (Test-Path -LiteralPath $paths.BackupRoot)) {
        throw "No backups found in $($paths.BackupRoot). Run backup.ps1 first."
    }
    $BackupPath = (Get-ChildItem -LiteralPath $paths.BackupRoot -Directory |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
}
if (-not (Test-Path -LiteralPath $BackupPath)) { throw "Backup not found: $BackupPath" }

Write-Step "Restoring from $BackupPath"

function Restore-File {
    param([string]$From, [string]$To)
    $src = Join-Path $BackupPath $From
    if (Test-Path -LiteralPath $src) {
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $To) | Out-Null
        Copy-Item -LiteralPath $src -Destination $To -Force
        Write-Ok "Restored $To"
    }
}

Restore-File 'yasb-config.yaml'                  (Join-Path $paths.YasbDir 'config.yaml')
Restore-File 'yasb-styles.css'                   (Join-Path $paths.YasbDir 'styles.css')
Restore-File 'nilesoft-shell.nss'                (Join-Path $paths.NilesoftDir 'shell.nss')
Restore-File 'flow-Monochrome-Dark.xaml'         (Join-Path $paths.FlowThemeDir 'Monochrome Dark.xaml')
Restore-File 'terminal-settings.json'            $paths.TerminalSettings
Restore-File 'flow-settings.json'                $paths.FlowSettings

$imports = Join-Path $BackupPath 'nilesoft-imports'
if (Test-Path -LiteralPath $imports) {
    Copy-Item -LiteralPath (Join-Path $imports '*') -Destination (Join-Path $paths.NilesoftDir 'imports') -Recurse -Force
    Write-Ok 'Restored Nilesoft imports'
}

if (-not $NoRegistry) {
    Restore-RegistryFromBackup -BackupPath $BackupPath
    Write-Info 'Registry restored. Sign out/in for cursor and theme changes to fully apply.'
}

# Nudge running components to reload.
$yasbc = Join-Path $env:ProgramFiles 'YASB\yasbc.exe'
if (Test-Path -LiteralPath $yasbc) { & $yasbc reload 2>$null | Out-Null; Write-Ok 'YASB reloaded' }

Write-Step 'Restore complete'
