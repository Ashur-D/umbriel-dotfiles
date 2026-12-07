# umbriel-dotfiles

Arch Linux + [Umbriel](https://docs.noctalia.dev/umbriel/) compositor + [Noctalia](https://noctalia.dev/) shell, managed with [chezmoi](https://www.chezmoi.io/).

## Install

On a fresh Arch install (as your regular user, not root):

```sh
sudo pacman -S --needed git chezmoi
chezmoi init --apply Ashur-D/umbriel-dotfiles
```

`chezmoi init` auto-detects NVIDIA GPUs and your primary display, prompts for optional modules (`desktop`, `gaming`, `dev`, `cli`, `system`, `rice`), installs packages via `yay-bin`, enables services, and deploys configs.

## Usage

```sh
chezmoi diff        # preview changes
chezmoi apply       # apply changes
chezmoi init        # change modules, GPU, or monitor settings
```

All packages and modules live in [`home/.chezmoidata/modules.toml`](home/.chezmoidata/modules.toml). Add or remove a `[modules.<name>]` block there—no script needs editing.

## Notes

* **Networking:** Enables `NetworkManager`. If `iwd` or `systemd-networkd` is already active, it skips switching so your connection isn't dropped.
* **NVIDIA & Multilib:** Installs `nvidia-open-dkms` (GTX 16 / RTX 20+) + kernel headers when detected, and `lib32-nvidia-utils` if `[multilib]` is enabled. The `gaming` module requires `[multilib]` in `/etc/pacman.conf`.
* **Wallpapers:** Downloaded once on first install from [Ashur-D/wallpapers](https://github.com/Ashur-D/wallpapers) into `~/Pictures/wallpapers` if empty.
* **Noctalia settings:** `~/.config/noctalia/config.toml` is the source of truth. UI changes save to `~/.local/state/noctalia/settings.toml` (which overrides `config.toml`); copy anything you want to keep into `config.toml`, then delete `settings.toml`.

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

<details>
<summary>Optional: CachyOS repos, kernel & packages</summary>

1. Add the [CachyOS optimized repos](https://wiki.cachyos.org/features/optimized_repos/) before `chezmoi init --apply`:
   ```sh
   curl https://mirror.cachyos.org/cachyos-repo.tar.xz -o cachyos-repo.tar.xz
   tar xvf cachyos-repo.tar.xz && cd cachyos-repo && sudo ./cachyos-repo.sh
   ```
2. Install whichever CachyOS packages you want via `pacman`:

   **Kernel & tuning** *(add `linux-cachyos-lts linux-cachyos-lts-headers` for an LTS fallback)*:
   ```sh
   sudo pacman -S linux-cachyos linux-cachyos-headers cachyos-settings
   ```

   **Process priority** *(auto-boosts games & foreground apps)*:
   ```sh
   sudo pacman -S ananicy-cpp cachyos-ananicy-rules
   sudo systemctl enable --now ananicy-cpp
   ```

   **GUI tools:**
   ```sh
   sudo pacman -S cachyos-hello cachyos-kernel-manager cachyos-packageinstaller
   ```

   **Extras** *(gaming bundle, mirror ranker, `sched_ext` schedulers)*:
   ```sh
   sudo pacman -S cachyos-gaming-meta cachyos-rate-mirrors scx-scheds
   ```

   **Fortnite / EAC v2** *(requires UEFI + Secure Boot + TPM 2.0)*:
   ```sh
   sudo pacman -S linux-cachyos-eac linux-cachyos-eac-nvidia-open cachyos-eac-signing-key sbctl tpm2-tools
   sudo eac-setup
   ```

</details>
