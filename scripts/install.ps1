# install.ps1 — install and apply the Jade Monochrome Windows 11 rice.
#
# Usage (Administrator PowerShell):
#   powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1
#   .\scripts\install.ps1 -DryRun
#   .\scripts\install.ps1 -SkipApps -NoAutostart
#
# The script backs up existing state first and never disables Windows security.
param(
    [switch]$DryRun,
    [switch]$SkipApps,
    [switch]$SkipFonts,
    [switch]$NoAutostart
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $scriptDir 'lib.ps1')
$env:JADE_REPO_ROOT = (Get-RepoRoot $scriptDir)
$Repo   = $env:JADE_REPO_ROOT
$paths  = Get-RicePaths

# ---------------------------------------------------------------------------
# Pre-flight
# ---------------------------------------------------------------------------
Write-Host "`n  Jade Monochrome - Windows 11 Rice installer" -ForegroundColor White
Write-Host  "  ------------------------------------------" -ForegroundColor DarkGray

$build = Get-OSBuild
if ($build -lt 22000) {
    throw "Windows 11 (build 22000+) is required. Detected build $build."
}
Write-Ok "Windows build $build"

if (-not [Environment]::Is64BitOperatingSystem) { throw 'A 64-bit version of Windows is required.' }
Write-Ok '64-bit OS'

if (-not (Test-Admin)) {
    throw 'Please run this script from an Administrator PowerShell window.'
}
Write-Ok 'Administrator rights'

if ($DryRun) { Write-Warn 'DRY RUN: no changes will be written.' }

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
function Add-OrSet {
    param($Object, [string]$Name, $Value)
    if ($null -eq $Object.PSObject.Properties[$Name]) {
        $Object | Add-Member -NotePropertyName $Name -NotePropertyValue $Value -Force
    } else {
        $Object.$Name = $Value
    }
}

function Install-WingetPackage {
    param([string]$Id, [string]$Name)
    $winget = Get-Command winget -ErrorAction SilentlyContinue
    if (-not $winget) { Write-Warn "winget not found; install $Name manually."; return $false }

    $listed = & winget list --id $Id --exact --accept-source-agreements 2>$null
    if ($LASTEXITCODE -eq 0 -and ($listed -join "`n") -match [regex]::Escape($Id)) {
        Write-Ok "$Name already installed"
        return $true
    }
    if ($DryRun) { Write-Info "[dry] winget install --id $Id"; return $true }

    Write-Info "Installing $Name ($Id) ..."
    $code = Invoke-Native 'winget' @('install','--id',$Id,'--exact','--silent','--accept-package-agreements','--accept-source-agreements')
    if ($code -ne 0) { Write-Warn "$Name install exited with code $code"; return $false }
    Write-Ok "$Name installed"
    return $true
}

function Install-THide {
    $found = Get-FirstExisting @(
        (Get-Command thide -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -ErrorAction SilentlyContinue),
        (Join-Path $env:LOCALAPPDATA 'Programs\THide\thide.exe'),
        (Join-Path $env:ProgramFiles 'THide\thide.exe')
    )
    if ($found) { Write-Ok "THide already installed ($found)"; return $true }
    if ($DryRun) { Write-Info '[dry] download and install THide'; return $true }

    try {
        $rel = Invoke-RestMethod 'https://api.github.com/repos/amnweb/thide/releases/latest' `
            -Headers @{ 'User-Agent' = 'Jade-Windows-Rice' }
    } catch {
        Write-Warn "Could not query THide releases: $($_.Exception.Message)"
        return $false
    }

    $msi = $rel.assets | Where-Object { $_.name -match 'x64.*\.msi$' } | Select-Object -First 1
    $zip = $rel.assets | Where-Object { $_.name -match 'x64.*portable\.zip$' } | Select-Object -First 1
    $tmp = Join-Path $env:TEMP ("thide-" + [guid]::NewGuid().ToString('N'))

    if ($msi) {
        $file = Join-Path $env:TEMP $msi.name
        Write-Info "Downloading $($msi.name) ..."
        Invoke-WebRequest $msi.browser_download_url -OutFile $file -UseBasicParsing
        $p = Start-Process msiexec.exe -ArgumentList "/i `"$file`" /qn /norestart" -Wait -PassThru
        if ($p.ExitCode -eq 0) { Write-Ok 'THide installed via MSI'; return $true }
        Write-Warn "MSI exited $($p.ExitCode); trying portable build."
    }
    if ($zip) {
        $file = Join-Path $env:TEMP $zip.name
        Write-Info "Downloading $($zip.name) ..."
        Invoke-WebRequest $zip.browser_download_url -OutFile $file -UseBasicParsing
        New-Item -ItemType Directory -Force -Path $tmp | Out-Null
        Expand-Archive -LiteralPath $file -DestinationPath $tmp -Force
        $dest = Join-Path $env:LOCALAPPDATA 'Programs\THide'
        New-Item -ItemType Directory -Force -Path $dest | Out-Null
        Copy-Item -Path (Join-Path $tmp '*') -Destination $dest -Recurse -Force
        Write-Ok "THide extracted to $dest"
        return $true
    }
    Write-Warn 'No THide x64 asset found in the latest release.'
    return $false
}

function Install-FontFile {
    param([string]$Path)
    $name = [IO.Path]::GetFileName($Path)
    $dest = Join-Path $env:WINDIR "Fonts\$name"
    $reg  = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts'
    if (-not (Test-Path -LiteralPath $dest)) {
        Copy-Item -LiteralPath $Path -Destination $dest -Force
    }
    $valueName = ($name -replace '\.ttf$','') + ' (TrueType)'
    New-ItemProperty -Path $reg -Name $valueName -Value $name -PropertyType String -Force | Out-Null
    # Make it available to the current session immediately.
    Add-Type -Name GdiFont -Namespace Win32 -MemberDefinition @'
[DllImport("gdi32.dll", CharSet=CharSet.Unicode)]
public static extern int AddFontResource(string lpFileName);
'@ -ErrorAction SilentlyContinue
    [Win32.GdiFont]::AddFontResource($dest) | Out-Null
}

function Set-Wallpaper {
    param([string]$File)
    if (-not (Test-Path -LiteralPath $File)) { return }
    $wp = 'HKCU:\Control Panel\Desktop'
    New-ItemProperty -Path $wp -Name Wallpaper      -Value $File -PropertyType String -Force | Out-Null
    New-ItemProperty -Path $wp -Name WallpaperStyle -Value '10'   -PropertyType String -Force | Out-Null
    New-ItemProperty -Path $wp -Name TileWallpaper  -Value '0'    -PropertyType String -Force | Out-Null
    Add-Type -Name Desk -Namespace Win32 -MemberDefinition @'
[DllImport("user32.dll", CharSet=CharSet.Unicode)]
public static extern int SystemParametersInfo(int uAction, int uParam, string lpvParam, int fuWinIni);
'@ -ErrorAction SilentlyContinue
    [Win32.Desk]::SystemParametersInfo(20, 0, $File, 3) | Out-Null
}

# ---------------------------------------------------------------------------
# 1. Backup
# ---------------------------------------------------------------------------
Write-Step 'Backing up existing configuration'
if ($DryRun) { Write-Info '[dry] would create a timestamped backup' }
else { $backup = New-RiceBackup -Paths $paths -Label 'pre-install' }

# ---------------------------------------------------------------------------
# 2. Applications
# ---------------------------------------------------------------------------
Write-Step 'Installing components'
if ($SkipApps) {
    Write-Warn 'Skipping application installation (-SkipApps)'
} else {
    Install-WingetPackage 'AmN.yasb'                    'YASB Reborn'      | Out-Null
    Install-WingetPackage 'Flow-Launcher.Flow-Launcher' 'Flow Launcher'    | Out-Null
    Install-WingetPackage 'Nilesoft.Shell'              'Nilesoft Shell'   | Out-Null
    Install-WingetPackage 'Microsoft.WindowsTerminal'   'Windows Terminal' | Out-Null
    Install-THide | Out-Null
}

# ---------------------------------------------------------------------------
# 3. Fonts
# ---------------------------------------------------------------------------
Write-Step 'Installing fonts'
if ($SkipFonts) {
    Write-Warn 'Skipping font installation (-SkipFonts)'
} elseif ($DryRun) {
    Write-Info '[dry] would install fonts from fonts/'
} else {
    Get-ChildItem -LiteralPath (Join-Path $Repo 'fonts') -Filter '*.ttf' | ForEach-Object {
        Install-FontFile $_.FullName
        Write-Ok "Font $($_.Name)"
    }
}

# ---------------------------------------------------------------------------
# 4. Configs and assets
# ---------------------------------------------------------------------------
Write-Step 'Deploying configuration and assets'
if ($DryRun) {
    Write-Info '[dry] would copy YASB, Nilesoft, Flow and wallpaper files'
} else {
    New-Item -ItemType Directory -Force -Path $paths.YasbDir      | Out-Null
    New-Item -ItemType Directory -Force -Path $paths.FlowThemeDir | Out-Null
    New-Item -ItemType Directory -Force -Path $paths.WallpaperDir | Out-Null
    New-Item -ItemType Directory -Force -Path (Join-Path $paths.NilesoftDir 'imports') | Out-Null

    Copy-Item (Join-Path $Repo 'yasb\config.yaml') (Join-Path $paths.YasbDir 'config.yaml') -Force
    Copy-Item (Join-Path $Repo 'yasb\styles.css')  (Join-Path $paths.YasbDir 'styles.css')  -Force
    Write-Ok 'YASB config + styles'

    Copy-Item (Join-Path $Repo 'nilesoft-shell\shell.nss') (Join-Path $paths.NilesoftDir 'shell.nss') -Force
    Copy-Item (Join-Path $Repo 'nilesoft-shell\imports\*.nss') (Join-Path $paths.NilesoftDir 'imports') -Force
    Write-Ok 'Nilesoft Shell config + imports'

    Copy-Item (Join-Path $Repo 'flow-launcher\Monochrome Dark.xaml') (Join-Path $paths.FlowThemeDir 'Monochrome Dark.xaml') -Force
    Write-Ok 'Flow Launcher theme'

    Copy-Item (Join-Path $Repo 'wallpapers\green.jpeg') (Join-Path $paths.WallpaperDir 'green.jpeg') -Force
    Write-Ok 'Wallpaper'
}

# ---------------------------------------------------------------------------
# 5. Windows UI settings
# ---------------------------------------------------------------------------
Write-Step 'Applying Windows UI settings'
if ($DryRun) {
    Write-Info '[dry] would import configs\windows.reg and set wallpaper'
} else {
    $code = Invoke-Native 'reg.exe' @('import', (Join-Path $Repo 'configs\windows.reg')) -Quiet
    if ($code -eq 0) { Write-Ok 'Explorer / taskbar / effects registry applied' }
    else { Write-Warn "reg import exited $code" }
    Set-Wallpaper (Join-Path $paths.WallpaperDir 'green.jpeg')
    Write-Ok 'Wallpaper set'
}

# ---------------------------------------------------------------------------
# 6. Windows Terminal - merge Jade scheme + defaults
# ---------------------------------------------------------------------------
Write-Step 'Applying Windows Terminal Jade scheme'
if ($DryRun) {
    Write-Info '[dry] would merge the Jade scheme into Terminal settings'
} elseif (Test-Path -LiteralPath $paths.TerminalSettings) {
    try {
        $frag = Get-Content (Join-Path $Repo 'configs\terminal-settings.json') -Raw | ConvertFrom-Json
        $ts   = Get-Content -LiteralPath $paths.TerminalSettings -Raw | ConvertFrom-Json

        if ($null -eq $ts.PSObject.Properties['schemes']) {
            $ts | Add-Member -NotePropertyName 'schemes' -NotePropertyValue @() -Force
        }
        $ts.schemes = @($ts.schemes | Where-Object { $_.name -ne 'Jade' }) + $frag.schemes[0]

        if ($null -eq $ts.profiles) { Add-OrSet $ts 'profiles' ([pscustomobject]@{}) }
        if ($null -eq $ts.profiles.defaults) { Add-OrSet $ts.profiles 'defaults' ([pscustomobject]@{}) }
        foreach ($p in $frag.profiles.defaults.PSObject.Properties) {
            Add-OrSet $ts.profiles.defaults $p.Name $p.Value
        }

        $ts | ConvertTo-Json -Depth 30 | Set-Content -LiteralPath $paths.TerminalSettings -Encoding UTF8
        Write-Ok 'Jade scheme and profile defaults merged'
    } catch {
        Write-Warn "Could not merge Terminal settings: $($_.Exception.Message)"
    }
} else {
    Write-Warn 'Windows Terminal settings not found; open Terminal once, then re-run.'
}

# ---------------------------------------------------------------------------
# 7. Flow Launcher settings
# ---------------------------------------------------------------------------
Write-Step 'Applying Flow Launcher settings'
if ($DryRun) {
    Write-Info '[dry] would merge Flow Launcher visual settings'
} elseif (Test-Path -LiteralPath $paths.FlowSettings) {
    try {
        $frag = Get-Content (Join-Path $Repo 'configs\flow-launcher-settings.fragment.json') -Raw | ConvertFrom-Json
        $fs   = Get-Content -LiteralPath $paths.FlowSettings -Raw | ConvertFrom-Json
        foreach ($p in $frag.PSObject.Properties) {
            if ($p.Name -notlike '_*') { Add-OrSet $fs $p.Name $p.Value }
        }
        $fs | ConvertTo-Json -Depth 30 | Set-Content -LiteralPath $paths.FlowSettings -Encoding UTF8
        Write-Ok 'Flow Launcher settings merged'
    } catch {
        Write-Warn "Could not merge Flow settings: $($_.Exception.Message)"
    }
} else {
    Write-Warn 'Flow Launcher settings not found; start Flow once, then re-run.'
}

# ---------------------------------------------------------------------------
# 8. Autostart
# ---------------------------------------------------------------------------
Write-Step 'Configuring autostart'
if ($NoAutostart) {
    Write-Warn 'Skipping autostart (-NoAutostart)'
} elseif ($DryRun) {
    Write-Info '[dry] would register YASB, THide and Flow Launcher at logon'
} else {
    $runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'

    $yasbc = Join-Path $env:ProgramFiles 'YASB\yasbc.exe'
    if (Test-Path -LiteralPath $yasbc) {
        & $yasbc enable-autostart 2>$null | Out-Null
        Write-Ok 'YASB autostart enabled'
    } else {
        $yasbExe = Get-FirstExisting @(
            (Join-Path $env:ProgramFiles 'YASB\yasb.exe'),
            (Join-Path $env:LOCALAPPDATA 'Programs\YASB\yasb.exe'))
        if ($yasbExe) {
            New-ItemProperty -Path $runKey -Name 'YASB' -Value "`"$yasbExe`"" -PropertyType String -Force | Out-Null
            Write-Ok 'YASB autostart (Run key)'
        }
    }

    $thide = Get-FirstExisting @(
        (Get-Command thide -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -ErrorAction SilentlyContinue),
        (Join-Path $env:LOCALAPPDATA 'Programs\THide\thide.exe'),
        (Join-Path $env:ProgramFiles 'THide\thide.exe'))
    if ($thide) {
        New-ItemProperty -Path $runKey -Name 'THide' -Value "`"$thide`"" -PropertyType String -Force | Out-Null
        Write-Ok 'THide autostart'
    } else { Write-Warn 'THide executable not found; autostart skipped' }

    Write-Ok 'Flow Launcher autostart is handled by its StartFlowLauncherOnSystemStartup setting'
}

# ---------------------------------------------------------------------------
# 9. Nilesoft registration + component start
# ---------------------------------------------------------------------------
Write-Step 'Registering Nilesoft Shell and starting components'
if ($DryRun) {
    Write-Info '[dry] would register shell.exe and start YASB/THide'
} else {
    $shellExe = Join-Path $paths.NilesoftDir 'shell.exe'
    if (Test-Path -LiteralPath $shellExe) {
        Invoke-Native $shellExe @('-register') -Quiet | Out-Null
        Write-Ok 'Nilesoft Shell registered (restart Explorer to see the menu)'
    }

    $yasbc = Join-Path $env:ProgramFiles 'YASB\yasbc.exe'
    if (Test-Path -LiteralPath $yasbc) { & $yasbc start 2>$null | Out-Null; Write-Ok 'YASB started' }

    $thide = Get-FirstExisting @(
        (Get-Command thide -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -ErrorAction SilentlyContinue),
        (Join-Path $env:LOCALAPPDATA 'Programs\THide\thide.exe'))
    if ($thide -and -not (Get-Process thide -ErrorAction SilentlyContinue)) {
        Start-Process $thide -WindowStyle Hidden; Write-Ok 'THide started'
    }
}

# ---------------------------------------------------------------------------
# 10. Verify
# ---------------------------------------------------------------------------
Write-Step 'Verifying installation'
$checks = @(
    @{ Name = 'YASB config';      Path = (Join-Path $paths.YasbDir 'config.yaml') },
    @{ Name = 'YASB styles';      Path = (Join-Path $paths.YasbDir 'styles.css') },
    @{ Name = 'Nilesoft shell';   Path = (Join-Path $paths.NilesoftDir 'shell.nss') },
    @{ Name = 'Flow theme';       Path = (Join-Path $paths.FlowThemeDir 'Monochrome Dark.xaml') },
    @{ Name = 'Wallpaper';        Path = (Join-Path $paths.WallpaperDir 'green.jpeg') },
    @{ Name = 'Jade scheme';      Path = $paths.TerminalSettings }
)
$allOk = $true
foreach ($c in $checks) {
    if ($DryRun) { Write-Info "[dry] $($c.Name)"; continue }
    if (Test-Path -LiteralPath $c.Path) { Write-Ok $c.Name } else { Write-Warn "Missing: $($c.Name)"; $allOk = $false }
}

if (-not $DryRun) {
    $term = Get-Content -LiteralPath $paths.TerminalSettings -Raw -ErrorAction SilentlyContinue
    if ($term -match '"name"\s*:\s*"Jade"') { Write-Ok 'Jade Terminal scheme present' }
    else { Write-Warn 'Jade scheme not found in Terminal settings' }
}

Write-Step 'Done'
if ($DryRun) {
    Write-Warn 'Dry run finished. Re-run without -DryRun to apply.'
} elseif ($backup) {
    Write-Host "Backup: $backup" -ForegroundColor Gray
    Write-Host 'Sign out and back in (or restart Explorer) to fully apply fonts, cursors and the taskbar.' -ForegroundColor Gray
}
if (-not $allOk) { exit 1 }
