# umbriel-dotfiles

Arch Linux + [Umbriel](https://docs.noctalia.dev/umbriel/) compositor + Noctalia shell, managed with [chezmoi](https://www.chezmoi.io/).

## Install

On a fresh Arch install, as your regular user (not root):

```sh
sudo pacman -S --needed git chezmoi
chezmoi init --apply Ashur-D/umbriel-dotfiles
```

`init` asks which modules to enable and detects an Nvidia GPU, then applies everything: packages, drivers, services, and configs.

## Day to day

```sh
chezmoi diff        # what would change
chezmoi apply       # apply it
```

## Modules

Everything installable lives in `home/.chezmoidata/modules.toml`. A module bundles:

| Key | Meaning |
|---|---|
| `packages` | packages installed via yay-bin |
| `services` | systemd services enabled via systemctl (optional) |
| `requires_multilib` | abort before installing anything if `[multilib]` is off (optional) |

`core` is always on. The rest are chosen at `init` (`desktop`, `gaming`, `dev`, `cli`, `system`, `media`, `rice`). Change the selection by running `chezmoi init` again.

Modules control packages, services, and optional app configs (e.g. Zed is only deployed when `dev` is enabled). Deselecting a module does not uninstall its packages or disable its services.

Optional modules: `desktop`, `gaming` (needs `[multilib]`), `dev`, `cli`, `system`, `media`, `rice`. The exact package list for each is in `modules.toml`.

**Add a module:** add a `[modules.<name>]` block there. **Remove one:** delete its block. No script needs editing.

If you previously ran chezmoi on an older version of this repo, run `chezmoi init` once to update your machine settings.

## Layout

| Path | Purpose |
|---|---|
| `home/.chezmoidata/modules.toml` | Modules, Nvidia packages, launcher-hidden apps |
| `home/.chezmoi.toml.tmpl` | `init` questions, GPU and primary monitor detection |
| `home/.chezmoiignore.tmpl` | Ignored runtime/generated files and disabled module configs |
| `home/.chezmoiexternal.toml` | External repos pulled in by chezmoi (wallpapers) |
| `home/.chezmoiscripts/` | `run_onchange_before_10-packages.sh.tmpl` (yay-bin, packages), `run_after_10-launcher.sh.tmpl` (hidden apps), `run_onchange_after_20-yazi-plugins.sh.tmpl`, `run_after_90-services.sh.tmpl` |
| `home/dot_config/…` | App configs (`modify_` scripts for Starship and Fastfetch preserve Noctalia's live palette) |

## Notes

* **Networking:** Managed via NetworkManager (Ethernet + Wi-Fi). If `iwd` or `systemd-networkd` is already running on the machine, the services script skips NetworkManager and prints instructions to prevent dropping your connection.
* **Multilib:** The `gaming` module needs the `[multilib]` repo (Steam and 32-bit libraries). The package script stops with instructions before installing anything if it is missing.
* **Wallpapers:** `home/.chezmoiexternal.toml` downloads [Ashur-D/wallpapers](https://github.com/Ashur-D/wallpapers) into `~/Pictures/wallpapers` (weekly refresh). Noctalia reads from that folder. Other files you put there are left alone.
* **Noctalia config:** `~/.config/noctalia/config.toml` is the only source of truth. The settings window saves changes to `~/.local/state/noctalia/settings.toml`, which overrides `config.toml`. Run `noctalia-sync` to see what drifted, `noctalia-sync edit` to copy anything you want to keep into chezmoi, and `noctalia-sync clear` to delete `settings.toml` and re-apply.
