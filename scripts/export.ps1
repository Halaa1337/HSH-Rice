# export.ps1 — refresh this repository from the live Windows installation.
# Use after changing the desktop so the repo stays a true 1:1 export.
#
# Usage:  powershell -ExecutionPolicy Bypass -File .\scripts\export.ps1
param(
    [switch]$IncludeFonts
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $scriptDir 'lib.ps1')
$env:JADE_REPO_ROOT = (Get-RepoRoot $scriptDir)
$Repo  = $env:JADE_REPO_ROOT
$paths = Get-RicePaths

Write-Step 'Exporting live rice into the repository'

function Copy-Into {
    param([string]$From, [string]$ToDir, [string]$Label)
    if (Test-Path -LiteralPath $From) {
        New-Item -ItemType Directory -Force -Path $ToDir | Out-Null
        Copy-Item -LiteralPath $From -Destination $ToDir -Force
        Write-Ok "Exported $Label"
    } else {
        Write-Warn "Not found: $From"
    }
}

# --- YASB -------------------------------------------------------------------
$yasbSource = Join-Path $paths.YasbDir 'config.yaml'
if (Test-Path -LiteralPath $yasbSource) {
    $text = Get-Content -LiteralPath $yasbSource -Raw
    # Neutralise personal wallpaper paths so the repo stays shareable.
    $text = $text -replace '(?m)^(\s*image_path:\s*).*$', '$1"~\\Pictures\\Wallpapers\\Jade"'
    Set-Content -LiteralPath (Join-Path $Repo 'yasb\config.yaml') -Value $text -Encoding UTF8
    Write-Ok 'Exported YASB config'
}
Copy-Into (Join-Path $paths.YasbDir 'styles.css') (Join-Path $Repo 'yasb') 'YASB styles'

# --- Nilesoft ---------------------------------------------------------------
Copy-Into (Join-Path $paths.NilesoftDir 'shell.nss') (Join-Path $Repo 'nilesoft-shell') 'Nilesoft shell.nss'
$imports = Join-Path $paths.NilesoftDir 'imports'
if (Test-Path -LiteralPath $imports) {
    Copy-Item (Join-Path $imports '*.nss') (Join-Path $Repo 'nilesoft-shell\imports') -Force
    Write-Ok 'Exported Nilesoft imports'
}

# --- Flow Launcher ----------------------------------------------------------
Copy-Into (Join-Path $paths.FlowThemeDir 'Monochrome Dark.xaml') (Join-Path $Repo 'flow-launcher') 'Flow theme'
if (Test-Path -LiteralPath $paths.FlowSettings) {
    $fs = Get-Content -LiteralPath $paths.FlowSettings -Raw | ConvertFrom-Json
    $frag = [ordered]@{
        _comment = 'Jade Monochrome Flow Launcher visual settings. install.ps1 applies these keys to your existing Settings.json. Theme file lives in flow-launcher/Monochrome Dark.xaml.'
        Theme = $fs.Theme
        QueryBoxFont = $fs.QueryBoxFont
        QueryBoxFontSize = $fs.QueryBoxFontSize
        ResultFont = $fs.ResultFont
        ResultItemFontSize = $fs.ResultItemFontSize
        ResultSubFont = $fs.ResultSubFont
        ResultSubItemFontSize = $fs.ResultSubItemFontSize
        Hotkey = $fs.Hotkey
        BackdropType = $fs.BackdropType
        UseDropShadowEffect = $fs.UseDropShadowEffect
        WindowSize = $fs.WindowSize
        SearchWindowAlign = $fs.SearchWindowAlign
        SearchWindowScreen = $fs.SearchWindowScreen
        ColorScheme = $fs.ColorScheme
        HideOnStartup = $fs.HideOnStartup
        HideNotifyIcon = $fs.HideNotifyIcon
        UseAnimation = $fs.UseAnimation
        StartFlowLauncherOnSystemStartup = $fs.StartFlowLauncherOnSystemStartup
    }
    $frag | ConvertTo-Json -Depth 5 | Set-Content (Join-Path $Repo 'configs\flow-launcher-settings.fragment.json') -Encoding UTF8
    Write-Ok 'Exported Flow Launcher settings fragment'
}

# --- Terminal ---------------------------------------------------------------
if (Test-Path -LiteralPath $paths.TerminalSettings) {
    $ts  = Get-Content -LiteralPath $paths.TerminalSettings -Raw | ConvertFrom-Json
    $jade = @($ts.schemes | Where-Object { $_.name -eq 'Jade' } | Select-Object -First 1)
    $defaults = $ts.profiles.defaults
    $frag = [ordered]@{
        '$comment' = "Jade Monochrome Windows Terminal profile. This is a reference copy of the audited settings. install.ps1 merges only the 'Jade' scheme and the profile defaults into your existing settings.json, leaving your own profiles intact."
        profiles = @{ defaults = $defaults }
        schemes  = $jade
    }
    $frag | ConvertTo-Json -Depth 20 | Set-Content (Join-Path $Repo 'configs\terminal-settings.json') -Encoding UTF8
    Write-Ok 'Exported Terminal Jade scheme + defaults'
}

# --- Wallpaper --------------------------------------------------------------
$wallCandidates = @(
    (Join-Path $env:USERPROFILE '.rice-manager\rices\jade\wallpapers\green.jpeg'),
    (Join-Path $Repo 'wallpapers\green.jpeg')
)
$wall = Get-FirstExisting $wallCandidates
if ($wall) {
    Copy-Into $wall (Join-Path $Repo 'wallpapers') 'wallpaper'
}

# --- Fonts ------------------------------------------------------------------
if ($IncludeFonts) {
    $fontNames = @(
        'JetBrainsMonoNerdFontPropo-Regular.ttf','JetBrainsMonoNerdFontPropo-SemiBold.ttf',
        'JetBrainsMonoNerdFontPropo-Bold.ttf','JetBrainsMonoNerdFontPropo-Italic.ttf',
        'SpaceMonoNerdFont-Regular.ttf','SpaceMonoNerdFont-Bold.ttf')
    foreach ($f in $fontNames) {
        Copy-Into (Join-Path $paths.FontsDir $f) (Join-Path $Repo 'fonts') "font $f"
    }
}

Write-Step 'Export complete'
Write-Host 'Review changes with: git status' -ForegroundColor Gray
