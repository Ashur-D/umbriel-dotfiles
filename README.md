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
```

## Modules

Everything installable lives in `home/.chezmoidata/modules.toml`. A module bundles:

| Key | Meaning |
|---|---|
| `packages` | packages installed via `yay-bin` |
| `services` | systemd services enabled via `systemctl` (optional) |
| `requires_multilib` | abort before installing if `[multilib]` is off (optional) |

`core` is always on. Optional modules (`desktop`, `gaming`, `dev`, `cli`, `system`, `rice`) are chosen at `chezmoi init`. Modules control packages, services, and optional app configs (e.g. Zed is skipped when `dev` is off). Deselecting a module does not uninstall its packages or disable its services.

**Add a module:** add a `[modules.<name>]` block in `modules.toml`. **Remove one:** delete its block. No script needs editing.

## Layout

| Path | Purpose |
|---|---|
| `home/.chezmoidata/modules.toml` | Modules, NVIDIA packages, launcher-hidden apps |
| `home/.chezmoi.toml.tmpl` | `init` prompts, GPU and primary monitor detection |
| `home/.chezmoiignore.tmpl` | Ignored runtime/generated files and disabled module configs |
| `home/.chezmoiscripts/` | Packages + wallpapers (`yay-bin`), launcher overrides + systemd services |
| `home/dot_config/…` | App configs (`modify_` scripts for Starship and Fastfetch preserve Noctalia's live palette) |

## Notes

* **Networking:** Managed via NetworkManager (Ethernet + Wi-Fi). If `iwd` or `systemd-networkd` is already enabled/active, the services script skips NetworkManager and prints manual switch instructions so it never drops your connection.
* **NVIDIA:** Auto-detected via `/sys/bus/pci/devices`. Installs `nvidia-open-dkms` (GTX 16 / RTX 20+) plus headers for every installed kernel, and `lib32-nvidia-utils` when `[multilib]` is enabled.
* **Multilib:** The `gaming` module requires `[multilib]` in `/etc/pacman.conf`. The package script stops with instructions before installing anything if it is missing.
* **Wallpapers:** On first install (when `~/Pictures/wallpapers` is empty), the package script downloads [Ashur-D/wallpapers](https://github.com/Ashur-D/wallpapers) once. Existing files are left alone.
* **Noctalia config:** `~/.config/noctalia/config.toml` is the source of truth. Changes made in Noctalia's settings window write to `~/.local/state/noctalia/settings.toml`, which overrides `config.toml`. Copy anything you want to keep into `config.toml`, then delete `settings.toml`.

<details>
<summary>Optional: CachyOS repos, kernel & packages</summary>

1. Add the [CachyOS optimized repos](https://wiki.cachyos.org/features/optimized_repos/) before `chezmoi init --apply`:
   ```sh
   curl https://mirror.cachyos.org/cachyos-repo.tar.xz -o cachyos-repo.tar.xz
   tar xvf cachyos-repo.tar.xz && cd cachyos-repo && sudo ./cachyos-repo.sh
   ```
2. Install whichever CachyOS packages you want via `pacman`:
   * **Kernel & tuning:** `sudo pacman -S linux-cachyos linux-cachyos-headers cachyos-settings` *(add `linux-cachyos-lts linux-cachyos-lts-headers` for an LTS fallback)*
   * **Process priority:** `sudo pacman -S ananicy-cpp cachyos-ananicy-rules && sudo systemctl enable --now ananicy-cpp`
   * **GUI tools:** `sudo pacman -S cachyos-hello cachyos-kernel-manager cachyos-packageinstaller`
   * **Extras:** `cachyos-gaming-meta` (`proton-cachyos`, `gamemode`, `mangohud`, `gamescope`), `cachyos-rate-mirrors`, `scx-scheds`
   * **Fortnite / EAC v2** *(UEFI + Secure Boot + TPM 2.0)*: `sudo pacman -S linux-cachyos-eac linux-cachyos-eac-nvidia-open cachyos-eac-signing-key sbctl tpm2-tools && sudo eac-setup`

</details>

## Packages

<details>
<summary>Core (always installed)</summary>

* **Compositor & Shell:** `umbriel-git`, `noctalia`
* **Terminal, Shell & Tools:** `kitty`, `starship`, `luciole`, `neovim`, `chezmoi`, `xdg-user-dirs`
* **Audio & Power:** `pipewire-alsa`, `pipewire-pulse`, `wireplumber`, `power-profiles-daemon`
* **Networking:** `networkmanager`
* **Capture, Fonts & GTK:** `wl-clipboard`, `gpu-screen-recorder`, `bibata-cursor-theme-bin`, `maplemono-ttf`, `noto-fonts`, `noto-fonts-emoji`, `adw-gtk-theme`
* **Security & Keyring:** `oo7`
* **Services:** `NetworkManager.service`, `power-profiles-daemon.service`

</details>

<details>
<summary>NVIDIA (auto-detected, GTX 16 / RTX 20+)</summary>

* **Drivers:** `nvidia-open-dkms`, `nvidia-utils`, `libva-nvidia-driver`, `<kernel>-headers`
* **Multilib (if enabled):** `lib32-nvidia-utils`

</details>

<details>
<summary>Optional modules</summary>

* **`desktop`:** `zen-browser-bin`, `discord`, `obsidian`, `localsend`, `spotifast-bin`, `mpv`, `imv`
* **`gaming`** *(requires `[multilib]`)*: `steam`, `gale`, `epic-games-launcher-bin`
* **`dev`:** `zed`, `lazygit`, `git`, `openssh`, `t3code-nightly-bin`
* **`cli`:** `eza`, `zoxide`, `fzf`, `fd`, `ripgrep`
* **`system`:** `btop`, `systemctl-tui`, `netsonar-bin`, `efibootmgr`, `lact-git`
* **`rice`:** `shader-slang`, `fastfetch`, `catnap-git`, `weathr`, `rustormy-bin`, `cbonsai`, `terminal-rain-lightning`, `scope-tui`, `astroterm`, `asciinema`

</details>
