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
| **Terminal, Prompt & Files** | Kitty, Starship, Luciole |
| **Editors** | Neovim, Zed and Winc *(dev module)* |
| **Audio & Networking** | PipeWire, WirePlumber, NetworkManager |
| **Theme & Fonts** | `adw-gtk-theme`, Bibata cursor, Maple Mono, Noto |

## Quick Start

When installing Arch with `archinstall`, set the network configuration to **Use Network Manager**. The other options enable `systemd-networkd`, which would run alongside NetworkManager and can hold up boot for 2 minutes.

On a fresh Arch install (as your regular user, not root):

```bash
sudo pacman -S --needed git chezmoi
chezmoi init --apply Ashur-D/umbriel-dotfiles
```

`chezmoi init` auto-detects GPUs (NVIDIA, AMD, Intel) and your primary display, prompts for optional modules (`desktop`, `gaming`, `dev`, `cli`, `system`, `rice`), installs packages via `yay-bin`, enables services, and deploys configs.

## Daily Usage

```bash
chezmoi update      # pull & apply latest changes
chezmoi diff        # preview pending changes
chezmoi apply       # apply changes
chezmoi init        # reconfigure modules, GPU, or monitor settings
```

All packages and modules are defined in [`home/.chezmoidata/modules.toml`](home/.chezmoidata/modules.toml). Add or remove a `[modules.<name>]` block there—no scripts need editing.

Each module is installed as a meta-package (`umbriel-dotfiles-<name>`), so disabling a module or deleting a package from a list uninstalls it on the next `chezmoi apply` (you're asked to confirm first). `pacman -Qg umbriel-dotfiles` shows what's installed.

Packages are installed with `yay -Syu`, so whenever the package lists or your module selection change, the next apply also upgrades the whole system.

## Good to Know

*   **Networking:** Enables `NetworkManager`.
*   **GPUs:** Auto-detects NVIDIA (open drivers for GTX 16 / RTX 20+, matched to your installed kernels, `nvidia-prime` on hybrid laptops, and Wayland suspend/resume set up), AMD, and Intel. With NVIDIA, run `chezmoi apply` after installing another kernel and before rebooting into it, so it gets a driver.
*   **Login:** Sets up the [Noctalia Greeter](https://github.com/noctalia-dev/noctalia-greeter) on `greetd`, active from the next reboot. It won't replace a display manager you already use (it warns instead).
*   **Wallpapers:** Cloned once on first install from [Ashur-D/wallpapers](https://github.com/Ashur-D/wallpapers) into `~/Pictures/wallpapers` if the folder is empty.

> [!NOTE]
> **Noctalia settings:** `~/.config/noctalia/config.toml` is the source of truth. Changes made in the UI are written to `~/.local/state/noctalia/settings.toml` and override `config.toml`—copy anything you want to keep into `config.toml`, then delete `settings.toml`.

## Modules

Exact package lists live in [`modules.toml`](home/.chezmoidata/modules.toml).

| Module | What it adds |
| :--- | :--- |
| **`core`** *(always on)* | Compositor and shell, terminal tools, audio, networking, fonts, GTK theme, keyring |
| **GPU** *(auto-detected)* | NVIDIA, AMD and/or Intel drivers, plus 32-bit libraries (`[multilib]` is enabled automatically) |
| **`desktop`** | Browser, chat, notes, media players |
| **`gaming`** | Steam and game launchers |
| **`dev`** | Zed, Winc, git tooling, SSH |
| **`cli`** | Modern replacements for `ls`, `cd`, `find`, `grep`, plus a file manager |
| **`system`** | Monitoring, service and GPU control tools |
| **`rice`** | fastfetch and terminal eye candy |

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

   **Fortnite / EAC v2** *(requires UEFI + Secure Boot + TPM 2.0; with NVIDIA, your normal kernel must be `linux`, `linux-lts` or a CachyOS one, not `linux-zen`)*:
   ```bash
   sudo pacman -S linux-cachyos-eac linux-cachyos-eac-nvidia-open cachyos-eac-signing-key sbctl tpm2-tools
   sudo eac-setup
   ```

</details>

## Reminder: Disable the Old Realtek Wi-Fi

On a fresh install, block the onboard Realtek RTL8821CE wifi driver (`rtw88_8821ce`) so only the Intel AX210 is used. The BIOS (Gigabyte B560 DS3H AC) has no setting to turn off that M.2 wifi card, so the only other option is physically removing it.

```bash
sudo tee /etc/modprobe.d/blacklist-rtl8821ce.conf <<'CONF'
# Old RTL8821CE wifi card, replaced by Intel AX210
blacklist rtw88_8821ce
install rtw88_8821ce /bin/false
CONF
```

Reboot (or run `sudo modprobe -r rtw88_8821ce`) to apply.
