# uninstall.ps1 — remove autostart and (optionally) components added by the rice.
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1
#   .\scripts\uninstall.ps1 -RestoreDefaults
#   .\scripts\uninstall.ps1 -RemoveApps -Yes
param(
    [switch]$RemoveApps,
    [switch]$RestoreDefaults,
    [switch]$Yes
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $scriptDir 'lib.ps1')
$env:JADE_REPO_ROOT = (Get-RepoRoot $scriptDir)
$paths = Get-RicePaths

Write-Host "`n  Jade Monochrome - uninstaller" -ForegroundColor White

if (-not $Yes) {
    $msg = 'This will stop YASB/THide and remove their autostart entries.'
    if ($RemoveApps) { $msg += ' It will also uninstall YASB, THide, Nilesoft Shell and Flow Launcher.' }
    if ($RestoreDefaults) { $msg += ' It will restore the newest backup of your previous config.' }
    $answer = Read-Host "$msg`nContinue? (y/N)"
    if ($answer -notmatch '^y') { Write-Warn 'Cancelled.'; return }
}

# 1. Stop running components
Write-Step 'Stopping components'
foreach ($proc in @('yasb','thide')) {
    Get-Process $proc -ErrorAction SilentlyContinue | ForEach-Object {
        Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue
        Write-Ok "Stopped $proc"
    }
}

# 2. Remove autostart
Write-Step 'Removing autostart'
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
foreach ($name in @('YASB','THide')) {
    if ((Get-ItemProperty -Path $runKey -Name $name -ErrorAction SilentlyContinue)) {
        Remove-ItemProperty -Path $runKey -Name $name -Force -ErrorAction SilentlyContinue
        Write-Ok "Removed Run entry $name"
    }
}
$yasbc = Join-Path $env:ProgramFiles 'YASB\yasbc.exe'
if (Test-Path -LiteralPath $yasbc) { & $yasbc disable-autostart 2>$null | Out-Null; Write-Ok 'YASB autostart disabled' }

# 3. Restore previous config from newest backup
if ($RestoreDefaults) {
    Write-Step 'Restoring previous configuration'
    $restore = Join-Path $scriptDir 'restore.ps1'
    if (Test-Path -LiteralPath $restore) { & $restore } else { Write-Warn 'restore.ps1 not found.' }
}

# 4. Unregister Nilesoft Shell
Write-Step 'Unregistering Nilesoft Shell'
$shellExe = Join-Path $paths.NilesoftDir 'shell.exe'
if (Test-Path -LiteralPath $shellExe) {
    Invoke-Native $shellExe @('-unregister') -Quiet | Out-Null
    Write-Ok 'Nilesoft Shell unregistered'
}

# 5. Optionally uninstall apps (never removes Windows Terminal)
if ($RemoveApps) {
    Write-Step 'Uninstalling applications'
    $winget = Get-Command winget -ErrorAction SilentlyContinue
    if (-not $winget) {
        Write-Warn 'winget not available. Remove the apps from Settings > Apps.'
    } else {
        foreach ($id in @('AmN.yasb','Nilesoft.Shell','Flow-Launcher.Flow-Launcher')) {
            Write-Info "Uninstalling $id ..."
            Invoke-Native 'winget' @('uninstall','--id',$id,'--exact','--silent','--accept-source-agreements') | Out-Null
        }
        # THide (MSI / portable)
        $thide = Get-FirstExisting @(
            (Join-Path $env:LOCALAPPDATA 'Programs\THide\thide.exe'),
            (Join-Path $env:ProgramFiles 'THide\thide.exe'))
        if ($thide) {
            $uninst = Get-ChildItem 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall','HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall' -ErrorAction SilentlyContinue |
                ForEach-Object { Get-ItemProperty $_.PSPath } |
                Where-Object { $_.DisplayName -match 'THide|Taskbar Hide' } | Select-Object -First 1
            if ($uninst -and $uninst.UninstallString) {
                Write-Info 'Running THide uninstaller ...'
                Start-Process cmd.exe -ArgumentList "/c $($uninst.UninstallString) /qn" -Wait -WindowStyle Hidden
            }
            Write-Info "You can also delete $([IO.Path]::GetDirectoryName($thide)) manually."
        }
    }
}

Write-Step 'Uninstall complete'
Write-Host 'A sign-out/in refreshes the taskbar, context menu and cursor state.' -ForegroundColor Gray
