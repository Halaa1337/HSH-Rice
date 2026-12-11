# backup.ps1 — snapshot the current rice state before making changes.
# Usage:  powershell -ExecutionPolicy Bypass -File .\scripts\backup.ps1
param(
    [string]$Label = 'backup'
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $scriptDir 'lib.ps1')
$env:JADE_REPO_ROOT = (Get-RepoRoot $scriptDir)

$paths = Get-RicePaths
Write-Step 'Backing up current rice state'
Write-Info "Repository : $($paths.Repo)"
Write-Info "Destination: $($paths.BackupRoot)"

$target = New-RiceBackup -Paths $paths -Label $Label

# Keep only the 10 most recent backups.
$all = Get-ChildItem -LiteralPath $paths.BackupRoot -Directory | Sort-Object LastWriteTime -Descending
if ($all.Count -gt 10) {
    $all | Select-Object -Skip 10 | ForEach-Object {
        Remove-Item -LiteralPath $_.FullName -Recurse -Force
        Write-Info "Pruned old backup $($_.Name)"
    }
}

Write-Step 'Backup complete'
Write-Host "Restore with: .\scripts\restore.ps1 -BackupPath `"$target`"" -ForegroundColor Gray
