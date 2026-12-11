# Jade Monochrome — a Windows 11 Rice

A monochrome, low-contrast Windows 11 desktop built around a 36 px YASB status
bar, a hidden native taskbar, a custom Nilesoft Shell context menu and a Jade
terminal palette. This repository is a **1:1 export** of the live system: the
configs, fonts and wallpaper are the ones actually in use, not a mock-up.

> Windows 11 Pro · build 26200 · 1920×1080 @ 120 Hz · 100 % scaling
> Accent `#b2b2b2` · Surface `#18181b` · Text `#e5e7eb` · Terminal Jade `#0F1E23`

---

## Screenshots

| Desktop | YASB bar |
| ------- | -------- |
| ![Desktop](screenshots/desktop.png) | ![Taskbar](screenshots/taskbar.png) |

| File Explorer | Context menu |
| ------------- | ------------ |
| ![Explorer](screenshots/explorer.png) | ![Context menu](screenshots/context-menu.png) |

| Control center | Arke (optional file manager) |
| -------------- | ---------------------------- |
| ![Control center](screenshots/control-center.png) | ![Arke](screenshots/file-manager-arke.png) |

---

## What's inside

```
Jade-Windows-Rice/
├── screenshots/              Real captures of the running desktop
├── wallpapers/green.jpeg     Active wallpaper
├── fonts/                    JetBrainsMono NFP + SpaceMono NFP (OFL)
├── yasb/                     config.yaml + styles.css (the bar)
├── nilesoft-shell/           shell.nss + imports/*.nss (context menu)
├── flow-launcher/            Monochrome Dark.xaml (launcher theme)
├── configs/                  windows.reg, terminal + Flow fragments
├── cursors/                  Manual install notes (binaries not shipped)
├── licenses/                 OFL license texts
├── scripts/                  install / export / backup / restore / uninstall
├── requirements.txt          Component + version manifest
├── THIRD_PARTY_NOTICES.md    Credits and licensing
└── LICENSE                   MIT (scripts/docs)
```

## Software stack

| Layer | App | Version | Install |
| ----- | --- | ------- | ------- |
| Status bar / dock | **YASB Reborn** | 2.0.9 | `winget install AmN.yasb` |
| Native taskbar hiding | **THide** | 0.1.3 | GitHub release (MSI) |
| Context menu | **Nilesoft Shell** | 1.9.18 | `winget install Nilesoft.Shell` |
| Launcher | **Flow Launcher** | 2.1.4 | `winget install Flow-Launcher.Flow-Launcher` |
| Terminal | **Windows Terminal** | 1.25 | `winget install Microsoft.WindowsTerminal` |
| File manager (optional) | **Arke** | 0.12.3 | https://github.com/Koimsurai/Arke |

**Not used:** this rice does **not** rely on Windhawk, ExplorerPatcher,
TranslucentTB, Rainmeter, StartAllBack or any tiling WM. An earlier
`GlazeWM` entry appears in an old install log but is not present on the live
system and is not part of this export.

## Design at a glance

- **Surface** `#18181b`, **text** `#e5e7eb`, **accent** `#b2b2b2`.
- YASB bar: bottom, full width, 36 px, `JetBrainsMono NFP` 16 px.
- Widgets: home, separators, taskbar, audio visualizer (dots), media, volume,
  clock, language, quick launcher, systray, notifications, control center.
- Windows Terminal: `Jade` scheme, `SpaceMono Nerd Font` 12, opacity 90,
  hidden scrollbar, vintage cursor.
- Nilesoft Shell: background `#18181b`, text `#e5e7eb`, `JetBrainsMono NFP` 16.
- Flow Launcher: **Monochrome Dark**, `Alt + Space`, Noto Sans 16.
- Windows: dark mode, transparency off, custom visual effects, extensions and
  hidden files shown, This PC as the Explorer start page.

---

## Install

> Requires Windows 11 (build 22000+) and an **Administrator** PowerShell.
> The installer backs up any existing config first and never touches Windows
> security, Defender or system files.

```powershell
# From the repository root
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1
```

What `install.ps1` does, in order:

1. Checks Windows version, architecture and admin rights.
2. Creates a timestamped backup in `backups\<date>` (registry + configs).
3. Installs missing components:
   - YASB, Flow Launcher, Nilesoft Shell, Windows Terminal via `winget`.
   - THide from the latest `amnweb/thide` GitHub release (MSI).
4. Installs the bundled fonts (per-user or machine-wide).
5. Copies `yasb/`, `nilesoft-shell/`, `flow-launcher/` and the wallpaper to
   their live locations.
6. Applies `configs/windows.reg` (dark mode, Explorer, taskbar, effects).
7. Applies the Jade Terminal scheme and Flow Launcher visual settings.
8. Enables autostart for YASB, THide and Flow Launcher.
9. Verifies each step and prints a summary.

Useful switches:

```powershell
# Preview without changing anything
.\scripts\install.ps1 -DryRun

# Skip component installation, only restore configs
.\scripts\install.ps1 -SkipApps

# Skip autostart registration
.\scripts\install.ps1 -NoAutostart
```

### Manual steps that cannot be automated

- **Cursors** — download and apply "Material Design Rounded Dark Cursors"
  yourself; see [`cursors/README.md`](cursors/README.md). Binaries are not
  redistributed.
- **THide** hides the native taskbar; if you prefer to keep it, do not run
  THide or disable it in `install.ps1` (`-SkipApps` then start it manually).

## Backup / restore / uninstall

```powershell
# Back up current configs + registry values
.\scripts\backup.ps1

# Restore the most recent backup
.\scripts\restore.ps1

# Restore a specific backup folder
.\scripts\restore.ps1 -BackupPath .\backups\20261211-101735

# Remove autostart, stop components, optionally uninstall apps
.\scripts\uninstall.ps1
```

`restore.ps1` reverts the files and registry values that `install.ps1`
changed. `uninstall.ps1` stops YASB/THide, removes their autostart entries,
and (with `-RemoveApps`) uninstalls the components installed by winget.

## Re-exporting (maintainers)

`export.ps1` reads the live system and refreshes this repository's assets and
configs, so the repo always matches the running desktop:

```powershell
.\scripts\export.ps1
```

## Non-exportable components

| Item | Why | What to do |
| ---- | --- | ---------- |
| Material Design Rounded Dark Cursors | Unclear redistribution license | Install manually (see `cursors/README.md`) |
| Arke | Optional AGPL file manager; not required for the look | Install from upstream if you want it |
| Windows Terminal without MSYS2 | The audited default profile points at `C:/msys64` | The installer keeps your own profiles; add MSYS2 only if desired |

No passwords, tokens, documents, browser data or personal account details are
included. Screenshots were captured on the live desktop with personal entries
redacted.

## Credits

See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md). Highlights:

- YASB **Akira** theme by **MrDLingters**
- Wallpaper from the **jadetam/dotfiles** collection
- Cursors by **Arteffect10520**
- **JetBrains Mono** and **Space Mono** Nerd Fonts (OFL)

## License

Scripts, registry files and docs: **MIT** (`LICENSE`).
Bundled fonts: **SIL OFL 1.1** (`licenses/`).
Apps, wallpaper and cursors keep their upstream terms.
