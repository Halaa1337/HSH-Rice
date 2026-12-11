# Third-Party Notices

This repository packages a personal Windows 11 rice called **Jade Monochrome**.
The scripts, registry files and documentation are MIT licensed (see `LICENSE`).
Everything else belongs to its upstream authors, listed below.

---

## Applications

| Component | Version | License | Source |
| --------- | ------- | ------- | ------ |
| **YASB Reborn** | 2.0.9 | MIT (per upstream `pyproject.toml`) | https://github.com/amnweb/yasb |
| **THide** | 0.1.3 | MIT | https://github.com/amnweb/thide |
| **Nilesoft Shell** | 1.9.18 | Freeware / proprietary | https://nilesoft.org |
| **Flow Launcher** | 2.1.4 | MIT | https://github.com/Flow-Launcher/Flow.Launcher |
| **Windows Terminal** | 1.25 | MIT | https://github.com/microsoft/terminal |
| **Arke** (optional) | 0.12.3 | AGPL-3.0 | https://github.com/Koimsurai/Arke |

Applications are **not** bundled. `install.ps1` fetches them from winget or the
official GitHub release pages. Their licenses apply to their own code.

## Theme / configuration credits

- **YASB "Akira" theme** — the `styles.css` in `yasb/` is based on the Akira
  theme by **MrDLingters** (Akira-YASB). Credit to the original author.
- **Nilesoft Shell configuration** — custom `shell.nss` / `imports/*.nss`
  for the Jade palette, built on the upstream Nilesoft Shell examples.
- **Flow Launcher "Monochrome Dark"** theme — included verbatim in
  `flow-launcher/Monochrome Dark.xaml`.

## Fonts — SIL Open Font License 1.1

Bundled in `fonts/`, licenses in `licenses/`:

| Font | Files | Upstream |
| ---- | ----- | -------- |
| **JetBrains Mono Nerd Font (Propo)** | Regular, SemiBold, Bold, Italic | https://github.com/ryanoasis/nerd-fonts (JetBrains Mono by JetBrains) |
| **Space Mono Nerd Font** | Regular, Bold | https://github.com/ryanoasis/nerd-fonts (Space Mono by Colophon Foundry) |

Both are distributed under the SIL Open Font License 1.1. The full license
texts are in `licenses/JetBrainsMono-OFL.txt` and `licenses/SpaceMono-OFL.txt`.

## Wallpaper

- `wallpapers/green.jpeg` — sourced from the **jadetam/dotfiles** rice
  collection. The original author's redistribution terms are not stated
  explicitly; it is included here as part of a personal rice with credit.
  If you are the rights holder and want it removed, open an issue.

## Cursors — NOT included

- **Material Design Rounded Dark Cursors** by **Arteffect10520**
  (DeviantArt: https://www.deviantart.com/artefact10520/art/Material-Design-Rounded-Dark-Cursors-966666334).
  Redistribution rights are unclear, so the binaries are **not** in this repo.
  See `cursors/README.md` for manual installation and the exact role mapping.

## Windows

Windows 11, File Explorer and the registry are © Microsoft Corporation. This
repository only stores per-user visual preferences; it does not modify system
files or security settings.
