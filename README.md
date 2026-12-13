<div align="center">

# umbriel-dotfiles

**Modular Arch Linux dotfiles for [Umbriel](https://docs.noctalia.dev/umbriel/) + [Noctalia](https://noctalia.dev/), managed with [chezmoi](https://www.chezmoi.io/).**

[![Arch Linux](https://img.shields.io/badge/Arch_Linux-1793D1?style=flat-square&logo=arch-linux&logoColor=white)](https://archlinux.org/)
[![chezmoi](https://img.shields.io/badge/managed_with-chezmoi-7A5AF8?style=flat-square)](https://www.chezmoi.io/)

<!-- Uncomment once you add a desktop screenshot:
<img src="assets/preview.png" alt="Desktop preview" width="100%" />
-->

</div>

---

## Stack

| Component | Tool |
| :--- | :--- |
| **Compositor & Shell** | [Umbriel](https://docs.noctalia.dev/umbriel/), [Noctalia](https://noctalia.dev/) |
| **Terminal, Prompt & Files** | Kitty (custom `.slang` shaders), Starship, Luciole |
| **Editors** | Neovim, Zed *(dev module)* |
| **Audio & Networking** | PipeWire, WirePlumber, NetworkManager |
| **Theme & Fonts** | `adw-gtk-theme`, Bibata cursor, Maple Mono, Noto |

## Quick Start

On a fresh Arch install (as your regular user, not root):

```bash
sudo pacman -S --needed git chezmoi
chezmoi init --apply Ashur-D/umbriel-dotfiles
```

`chezmoi init` auto-detects GPUs (NVIDIA, AMD, Intel) and your primary display, prompts for optional modules (`desktop`, `gaming`, `dev`, `cli`, `system`, `rice`), installs packages via `yay-bin`, enables services, and deploys configs.

> [!IMPORTANT]
> Enable `[multilib]` in `/etc/pacman.conf` before running `chezmoi init` if you plan to use the **`gaming`** module or 32-bit GPU libraries (`lib32-*`).

## Daily Usage

```bash
chezmoi update      # pull & apply latest changes
chezmoi diff        # preview pending changes
chezmoi apply       # apply changes
chezmoi init        # reconfigure modules, GPU, or monitor settings
```

All packages and modules are defined in [`home/.chezmoidata/modules.toml`](home/.chezmoidata/modules.toml). Add or remove a `[modules.<name>]` block there—no scripts need editing.

Each module is installed as a meta-package (`umbriel-dotfiles-<name>`), so disabling a module or deleting a package from a list uninstalls it on the next `chezmoi apply` (you're asked to confirm first). `pacman -Qg umbriel-dotfiles` shows what's installed.

## Good to Know

*   **Networking:** Enables `NetworkManager`, but skips switching if `iwd` or `systemd-networkd` is already active so your connection won't drop.
*   **GPUs:** Auto-detects NVIDIA (`nvidia-open-dkms`, matching `<kernel>-headers`, `nvidia-prime` on hybrid laptops, plus Wayland suspend/resume config), AMD (`mesa`, `vulkan-radeon`), and Intel (`mesa`, `vulkan-intel`, `intel-media-driver`).
*   **Wallpapers:** Cloned once on first install from [Ashur-D/wallpapers](https://github.com/Ashur-D/wallpapers) into `~/Pictures/wallpapers` if the folder is empty.

> [!NOTE]
> **Noctalia settings:** `~/.config/noctalia/config.toml` is the source of truth. Changes made in the UI are written to `~/.local/state/noctalia/settings.toml` and override `config.toml`—copy anything you want to keep into `config.toml`, then delete `settings.toml`.

## Packages & Modules

<details>
<summary><strong>Core</strong> — always installed</summary>

| Category | Packages |
| :--- | :--- |
| **Compositor & Shell** | `umbriel-git`, `noctalia` |
| **Terminal & Tools** | `kitty`, `starship`, `luciole`, `neovim`, `chezmoi`, `xdg-user-dirs` |
| **Audio & Power** | `pipewire-alsa`, `pipewire-pulse`, `wireplumber`, `power-profiles-daemon` |
| **Networking** | `networkmanager` |
| **Capture, Fonts & GTK** | `wl-clipboard`, `gpu-screen-recorder`, `bibata-cursor-theme-bin`, `maplemono-ttf`, `noto-fonts`, `noto-fonts-emoji`, `adw-gtk-theme` |
| **Security & Keyring** | `oo7` |
| **Enabled Services** | `NetworkManager.service`, `power-profiles-daemon.service` |

</details>

<details>
<summary><strong>GPU Drivers</strong> — auto-detected</summary>

| Vendor | Packages | Multilib *(if enabled)* |
| :--- | :--- | :--- |
| **NVIDIA** *(GTX 16 / RTX 20+)* | `nvidia-open-dkms`, `nvidia-utils`, `libva-nvidia-driver`, `<kernel>-headers`, `nvidia-prime` *(hybrid)* | `lib32-nvidia-utils` |
| **AMD** | `mesa`, `vulkan-radeon` | `lib32-mesa`, `lib32-vulkan-radeon` |
| **Intel** | `mesa`, `vulkan-intel`, `intel-media-driver` | `lib32-mesa`, `lib32-vulkan-intel` |

NVIDIA also enables `nvidia-suspend`, `nvidia-hibernate`, and `nvidia-resume` services and sets `NVreg_PreserveVideoMemoryAllocations=1` in `/etc/modprobe.d/nvidia-umbriel.conf`.

</details>

<details>
<summary><strong>Optional Modules</strong> — prompted during init</summary>

| Module | Packages |
| :--- | :--- |
| **`desktop`** | `zen-browser-bin`, `discord`, `obsidian`, `localsend`, `spotifast-bin`, `mpv`, `imv` |
| **`gaming`** *(requires `[multilib]`)* | `steam`, `gale`, `epic-games-launcher-bin` |
| **`dev`** | `zed`, `lazygit`, `git`, `openssh`, `t3code-nightly-bin` |
| **`cli`** | `eza`, `zoxide`, `fzf`, `fd`, `ripgrep`, `yazi` |
| **`system`** | `btop`, `systemctl-tui`, `netsonar-bin`, `efibootmgr`, `lact-git` |
| **`rice`** | `shader-slang`, `fastfetch`, `catnap-git`, `weathr`, `rustormy-bin`, `cbonsai`, `terminal-rain-lightning`, `scope-tui`, `astroterm`, `asciinema` |

</details>

## Optional: CachyOS Repos & Kernel

<details>
<summary><strong>Setup instructions & optional CachyOS packages</strong></summary>

1. Add the [CachyOS optimized repos](https://wiki.cachyos.org/features/optimized_repos/) **before** running `chezmoi init --apply`:
   ```bash
   curl https://mirror.cachyos.org/cachyos-repo.tar.xz -o cachyos-repo.tar.xz
   tar xvf cachyos-repo.tar.xz && cd cachyos-repo && sudo ./cachyos-repo.sh
   ```

2. Install whichever CachyOS packages you want via `pacman`:

   **Kernel & tuning** *(add `linux-cachyos-lts linux-cachyos-lts-headers` for an LTS fallback)*:
   ```bash
   sudo pacman -S linux-cachyos linux-cachyos-headers cachyos-settings
   ```

   **Process priority** *(auto-boosts games & foreground apps)*:
   ```bash
   sudo pacman -S ananicy-cpp cachyos-ananicy-rules
   sudo systemctl enable --now ananicy-cpp
   ```

   **GUI tools:**
   ```bash
   sudo pacman -S cachyos-hello cachyos-kernel-manager cachyos-packageinstaller
   ```

   **Extras** *(gaming bundle, mirror ranker, `sched_ext` schedulers)*:
   ```bash
   sudo pacman -S cachyos-gaming-meta cachyos-rate-mirrors scx-scheds
   ```

   **Fortnite / EAC v2** *(requires UEFI + Secure Boot + TPM 2.0)*:
   ```bash
   sudo pacman -S linux-cachyos-eac linux-cachyos-eac-nvidia-open cachyos-eac-signing-key sbctl tpm2-tools
   sudo eac-setup
   ```

</details>
