# umbriel-dotfiles

Arch Linux + [Umbriel](https://docs.noctalia.dev/umbriel/) compositor + Noctalia shell, managed with [chezmoi](https://www.chezmoi.io/).

## Install

On a fresh Arch install, as your regular user (not root):

```sh
sudo pacman -S --needed git chezmoi
chezmoi init --apply Ashur-D/umbriel-dotfiles
```

`init` auto-detects an NVIDIA GPU and your primary monitor output, prompts for optional modules and monitor mode, then installs packages, enables services, and deploys configs.

## Day to day

```sh
chezmoi diff        # preview changes
chezmoi apply       # apply changes
chezmoi init        # re-prompt modules, GPU, or monitor settings
noctalia-sync       # inspect Noctalia settings.toml drift
```

## Modules

Everything installable lives in `home/.chezmoidata/modules.toml`. A module bundles:

| Key | Meaning |
|---|---|
| `packages` | packages installed via `yay-bin` |
| `services` | systemd services enabled via `systemctl` (optional) |
| `requires_multilib` | abort before installing if `[multilib]` is off (optional) |

`core` is always on. Optional modules (`desktop`, `gaming`, `dev`, `cli`, `system`, `media`, `rice`) are chosen at `chezmoi init`. Modules control packages, services, and optional app configs (e.g. Zed is skipped when `dev` is off). Deselecting a module does not uninstall its packages or disable its services.

**Add a module:** add a `[modules.<name>]` block in `modules.toml`. **Remove one:** delete its block. No script needs editing.

## Layout

| Path | Purpose |
|---|---|
| `home/.chezmoidata/modules.toml` | Modules, NVIDIA packages, launcher-hidden apps |
| `home/.chezmoi.toml.tmpl` | `init` prompts, GPU and primary monitor detection |
| `home/.chezmoiignore.tmpl` | Ignored runtime/generated files and disabled module configs |
| `home/.chezmoiexternal.toml` | External archives pulled in by chezmoi (wallpapers) |
| `home/.chezmoiscripts/` | Packages (`yay-bin`), launcher overrides, Yazi plugins, systemd services |
| `home/dot_config/…` | App configs (`modify_` scripts for Starship and Fastfetch preserve Noctalia's live palette) |
| `home/dot_local/bin/noctalia-sync` | Inspect (`diff`), `edit`, or `clear` Noctalia runtime overrides |

## Notes

* **Networking:** Managed via NetworkManager (Ethernet + Wi-Fi). If `iwd` or `systemd-networkd` is already enabled/active, the services script skips NetworkManager and prints manual switch instructions so it never drops your connection.
* **NVIDIA:** Auto-detected via `/sys/bus/pci/devices`. Installs `nvidia-open-dkms` (RTX 20-series / Turing+) plus headers for every installed kernel, and `lib32-nvidia-utils` when `[multilib]` is enabled.
* **Multilib:** The `gaming` module requires `[multilib]` in `/etc/pacman.conf`. The package script stops with instructions before installing anything if it is missing.
* **Wallpapers:** `home/.chezmoiexternal.toml` extracts [Ashur-D/wallpapers](https://github.com/Ashur-D/wallpapers) into `~/Pictures/wallpapers` (weekly refresh). Existing files in that folder are left alone.
* **Noctalia config:** `~/.config/noctalia/config.toml` is the source of truth. Changes made in Noctalia's settings window write to `~/.local/state/noctalia/settings.toml`, which overrides `config.toml`. Use `noctalia-sync` to review drift, `noctalia-sync edit` to keep changes in chezmoi, and `noctalia-sync clear` to delete `settings.toml` and re-apply.

## Packages

<details>
<summary>Core (always installed)</summary>

* **Compositor & Shell:** `umbriel-git`, `noctalia`, `xwayland-satellite`
* **Terminal, Shell & Tools:** `kitty`, `starship`, `fastfetch`, `yazi`, `luciole`, `neovim`, `chezmoi`, `xdg-user-dirs`
* **Audio & Power:** `pipewire`, `pipewire-alsa`, `pipewire-pulse`, `wireplumber`, `power-profiles-daemon`, `python-gobject`
* **Networking & Bluetooth:** `networkmanager`, `bluez`
* **Capture, Fonts & GTK:** `wl-clipboard`, `gpu-screen-recorder`, `bibata-cursor-theme-bin`, `maplemono-ttf`, `noto-fonts`, `noto-fonts-emoji`, `adw-gtk-theme`
* **Security & Keyring:** `oo7`, `libsecret`
* **Services:** `NetworkManager.service`, `bluetooth.service`, `power-profiles-daemon.service`

</details>

<details>
<summary>NVIDIA (auto-detected, RTX 20-series / Turing+)</summary>

* **Drivers:** `nvidia-open-dkms`, `nvidia-utils`, `egl-wayland`, `libva-nvidia-driver`, `<kernel>-headers`
* **Multilib (if enabled):** `lib32-nvidia-utils`

</details>

<details>
<summary>Optional modules</summary>

* **`desktop`:** `zen-browser-bin`, `discord`, `obsidian`, `localsend`, `spotifast-bin`
* **`gaming`** *(requires `[multilib]`)*: `steam`, `proton-cachyos-slr`, `gale`
* **`dev`:** `zed`, `lazygit`, `git`, `openssh`, `t3code-nightly-bin`
* **`cli`:** `eza`, `zoxide`, `fzf`, `fd`, `ripgrep`, `7zip`
* **`system`:** `btop`, `systemctl-tui`, `systemd-manager-tui`, `netsonar-bin`, `efibootmgr`, `lact-git`
* **`media`:** `mpv`, `imv`, `stremio`
* **`rice`:** `catnap-git`, `weathr`, `rustormy-bin`, `cbonsai`, `terminal-rain-lightning`, `scope-tui`, `astroterm`, `asciinema`

</details>
