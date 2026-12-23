#!/bin/bash
# End-to-end test of the meta-package lifecycle in the packages script.
# Runs as root in a throwaway Arch container (it creates a user, edits sudoers
# and installs packages). Never run it on a real machine.
#
# Uses tiny repo-only test modules and a stub `yay` (no AUR), then checks:
#   1. enabling modules installs packages + meta-packages, packages marked asdeps
#   2. disabling a module and answering "n" removes its meta-package but keeps
#      the packages
#   3. re-enabling it brings the meta-package back
#   4. disabling it and answering "y" uninstalls the packages
#   5. the NVIDIA driver matches the installed kernels, and changes with them
# A module with only services (no packages) and PKGEXT='.pkg.tar' in the
# user's makepkg.conf are included on purpose: both used to break the script.
set -euo pipefail

[ -f /.dockerenv ] || [ -n "${CI:-}" ] || { echo "refusing to run outside a container/CI" >&2; exit 2; }

REPO="${1:-$PWD}"
USER_NAME=e2e
fail=0

pacman -Syu --noconfirm --needed chezmoi base-devel sudo util-linux >/dev/null
id "$USER_NAME" >/dev/null 2>&1 || useradd -m "$USER_NAME"
echo "$USER_NAME ALL=(ALL) NOPASSWD: ALL" > "/etc/sudoers.d/$USER_NAME"
echo "PKGEXT='.pkg.tar'" > "/home/$USER_NAME/.makepkg.conf"
cp -R "$REPO" "/home/$USER_NAME/repo"
# Non-empty wallpaper dir, so the script's last step skips the download.
mkdir -p "/home/$USER_NAME/Pictures/wallpapers" && touch "/home/$USER_NAME/Pictures/wallpapers/.keep"
chown -R "$USER_NAME" "/home/$USER_NAME"

# Stub yay: install the non-flag arguments from the official repos. -y like the
# real `yay -Syu`, so repos the script just enabled ([multilib]) get synced.
cat > /usr/local/bin/yay <<'EOF'
#!/bin/sh
pkgs=""
for a in "$@"; do
    case $a in -*|None) ;; *) pkgs="$pkgs $a" ;; esac
done
exec sudo pacman -Sy --needed --noconfirm $pkgs
EOF
chmod +x /usr/local/bin/yay

render() { # $1 = JSON list of enabled modules, $2 = hasNvidia
    local data
    data=$(printf '{"modules": {"core": {"packages": ["tree", "jq", "xdg-user-dirs"]}, "extra": {"packages": ["bc", "nano"]}, "svc": {"services": ["x.service"]}}, "enabled": %s, "hasNvidia": %s, "nvidiaOnly": true, "hasAmd": false, "hasIntel": false}' "$1" "${2:-false}")
    su "$USER_NAME" -c "cd ~/repo && chezmoi execute-template --source home --override-data '$data' \
        < home/.chezmoiscripts/run_onchange_before_10-packages.sh.tmpl > /tmp/run.sh"
}
run_noninteractive() { su "$USER_NAME" -c "bash /tmp/run.sh" </dev/null; }
run_answer() { script -qec "su $USER_NAME -c 'bash /tmp/run.sh'" /dev/null <<<"$1"; }

words() { tr '\n' ' ' | xargs; }
metas()     { pacman -Qgq umbriel-dotfiles 2>/dev/null | sort | words; }
installed() { for p in tree jq bc nano; do pacman -Q "$p" >/dev/null 2>&1 && echo "$p"; done | words; }
asdeps()    { pacman -Qdq tree jq bc nano 2>/dev/null | sort | words; }

check() { # name actual expected
    if [ "$2" = "$3" ]; then
        echo "  ok   $1: '$2'"
    else
        echo "::error::$1: expected '$3', got '$2'"
        fail=1
    fi
}

echo "::group::1. enable extra + svc"
render '["extra", "svc"]'; run_noninteractive
echo "::endgroup::"
check "metas"     "$(metas)"     "umbriel-dotfiles-core umbriel-dotfiles-extra umbriel-dotfiles-svc"
check "installed" "$(installed)" "tree jq bc nano"
check "asdeps"    "$(asdeps)"    "bc jq nano tree"

echo "::group::2. disable extra + svc, answer n"
render '[]'; run_answer n
echo "::endgroup::"
check "metas"     "$(metas)"     "umbriel-dotfiles-core"
check "installed" "$(installed)" "tree jq bc nano"

echo "::group::3. re-enable extra"
render '["extra"]'; run_noninteractive
echo "::endgroup::"
check "metas"     "$(metas)"     "umbriel-dotfiles-core umbriel-dotfiles-extra"
check "installed" "$(installed)" "tree jq bc nano"

echo "::group::4. disable extra, answer y"
render '[]'; run_answer y
echo "::endgroup::"
check "installed" "$(installed)" "tree jq"
check "metas"     "$(metas)"     "umbriel-dotfiles-core"

# Stand-ins for the kernels and drivers (the real ones are huge), in a local repo
# that comes first. The drivers copy the real depends, provides and conflicts.
FAKE=/srv/fake
fake() { # name version [.PKGINFO lines...]
    local d; d=$(mktemp -d)
    mkdir -p "$FAKE" "$d/usr/lib/modules/$1"
    printf '%s\n' "pkgname = $1" "pkgver = $2" "arch = any" "size = 0" "${@:3}" > "$d/.PKGINFO"
    case $1 in linux*-headers | *nvidia* | lib*) ;; *) echo "$1" > "$d/usr/lib/modules/$1/pkgbase" ;; esac
    (cd "$d" && bsdtar -cf "$FAKE/$1.pkg.tar" .PKGINFO usr)
}
real() { bsdtar -xOf /var/lib/pacman/sync/extra.db "$1-[0-9]*/desc"; }
version() { real "$1" | sed -n '/^%VERSION%$/{n;p}'; }
relations() {
    real "$1" | awk 'BEGIN { k["%DEPENDS%"] = "depend"; k["%PROVIDES%"] = "provides"; k["%CONFLICTS%"] = "conflict" }
        /^%/ { key = k[$0]; next } NF && key { print key " = " $0 }'
}
for p in linux linux-lts linux-zen; do fake "$p" 1-1; fake "$p-headers" 1-1; done
for p in libglvnd libva-nvidia-driver lib32-nvidia-utils; do fake "$p" 1-1; done
fake nvidia-utils "$(version nvidia-utils)"
for p in nvidia-open nvidia-open-lts nvidia-open-dkms; do
    mapfile -t rel < <(relations "$p")
    fake "$p" "$(version "$p")" "${rel[@]}"
done
fake linux-cachyos-eac 1-1
fake linux-cachyos-eac-nvidia-open 1-1 "depend = linux-cachyos-eac=1-1" "provides = NVIDIA-MODULE"
publish() { # also drops cached copies, since a new version keeps its file name
    rm -f /var/cache/pacman/pkg/*.pkg.tar
    repo-add -q "$FAKE/fake.db.tar.gz" "$FAKE"/*.pkg.tar
    pacman -Sy >/dev/null
}
sed -i "/^\[core\]/i [fake]\nSigLevel = Never\nServer = file://$FAKE\n" /etc/pacman.conf
publish

by_hand() { pacman "$@" --noconfirm >/dev/null && echo ok || echo failed; }
drivers() { pacman -Qq | grep -E 'nvidia-open|^linux.*-headers$' | grep -v '^linux-api' | words; }
# Prints the script's exit code; its output goes to the log group.
nvidia_run() { render '[]' true; if run_noninteractive >&2; then echo 0; else echo $?; fi; }

echo "::group::5a. default kernel, with the driver archinstall picks for it"
by_hand -S linux nvidia-open
rc=$(nvidia_run)
echo "::endgroup::"
check "exit code" "$rc"        "0"
check "driver"    "$(drivers)" "nvidia-open"

echo "::group::5b. add linux-zen, which has no ready-made driver"
by_hand -S linux-zen
rc=$(nvidia_run)
echo "::endgroup::"
check "exit code" "$rc"        "0"
check "driver"    "$(drivers)" "linux-headers linux-zen-headers nvidia-open-dkms"

echo "::group::5c. remove linux-zen, but the new driver fails to download"
by_hand -R linux-zen
rm -f /var/cache/pacman/pkg/nvidia-open.pkg.tar
mv "$FAKE/nvidia-open.pkg.tar" /tmp
rc=$(nvidia_run)
mv /tmp/nvidia-open.pkg.tar "$FAKE"
echo "::endgroup::"
check "exit code"        "$rc"        "1"
check "old driver stays" "$(drivers)" "linux-headers linux-zen-headers nvidia-open-dkms"

echo "::group::5d. try again, and answer y"
render '[]' true
if run_answer y; then rc=0; else rc=$?; fi
echo "::endgroup::"
check "exit code" "$rc"        "0"
check "driver"    "$(drivers)" "nvidia-open"

echo "::group::5e. fresh linux-lts, with the driver archinstall picks for it"
drivers | xargs pacman -Rdd --noconfirm umbriel-dotfiles-gpu linux >/dev/null
by_hand -S linux-lts linux-lts-headers nvidia-open-dkms
rc=$(nvidia_run)
echo "::endgroup::"
check "exit code" "$rc"        "0"
check "driver"    "$(drivers)" "linux-lts-headers nvidia-open-lts"

echo "::group::5f. fresh default kernel, no driver yet"
drivers | xargs pacman -Rdd --noconfirm umbriel-dotfiles-gpu linux-lts >/dev/null
by_hand -S linux
rc=$(nvidia_run)
echo "::endgroup::"
check "exit code" "$rc"        "0"
check "driver"    "$(drivers)" "nvidia-open"

echo "::group::5g. add the anti-cheat kernel and its driver by hand (README), then remove them"
eac=(linux-cachyos-eac linux-cachyos-eac-nvidia-open)
by_hand -S "${eac[@]}"
rc=$(nvidia_run)
echo "::endgroup::"
check "exit code" "$rc"                        "0"
check "driver"    "$(drivers)"                 "linux-cachyos-eac-nvidia-open nvidia-open"
check "removal"   "$(by_hand -R "${eac[@]}")"  "ok"

echo "::group::5h. swapping the driver must not remove anything else unasked"
fake libfoo 1-1; fake libbar 1-1; publish
by_hand -S libfoo libbar linux-zen
fake libfoo 2-1 "conflict = libbar"; publish
rc=$(nvidia_run)
echo "::endgroup::"
check "exit code" "$rc"                                 "1"
check "kept"      "$(pacman -Qq libbar 2>/dev/null)"    "libbar"

exit "$fail"
