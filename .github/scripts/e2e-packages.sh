#!/bin/bash
# End-to-end test of the meta-package lifecycle in the packages script.
# Runs as root in a throwaway Arch container (it creates a user, edits sudoers
# and installs packages). Never run it on a real machine.
#
# Uses tiny repo-only test modules and a stub `yay` (no AUR), then checks:
#   1. enabling modules installs packages + meta-packages, packages marked asdeps
#   2. disabling a module non-interactively removes its meta-package but keeps
#      the packages and remembers them as pending
#   3. answering "n" keeps them pending
#   4. answering "y" uninstalls them and clears pending
# A module with only services (no packages) and PKGEXT='.pkg.tar' in the
# user's makepkg.conf are included on purpose: both used to break the script.
set -euo pipefail

[ -f /.dockerenv ] || [ -n "${CI:-}" ] || { echo "refusing to run outside a container/CI" >&2; exit 2; }

REPO="${1:-$PWD}"
USER_NAME=e2e
STATE="/home/$USER_NAME/.local/state/umbriel"
fail=0

pacman -Syu --noconfirm --needed chezmoi base-devel sudo util-linux >/dev/null
id "$USER_NAME" >/dev/null 2>&1 || useradd -m "$USER_NAME"
echo "$USER_NAME ALL=(ALL) NOPASSWD: ALL" > "/etc/sudoers.d/$USER_NAME"
echo "PKGEXT='.pkg.tar'" > "/home/$USER_NAME/.makepkg.conf"
cp -R "$REPO" "/home/$USER_NAME/repo"
# Non-empty wallpaper dir, so the script's last step skips the download.
mkdir -p "/home/$USER_NAME/Pictures/wallpapers" && touch "/home/$USER_NAME/Pictures/wallpapers/.keep"
chown -R "$USER_NAME" "/home/$USER_NAME"

# Stub yay: install the non-flag arguments from the official repos.
cat > /usr/local/bin/yay <<'EOF'
#!/bin/sh
pkgs=""
for a in "$@"; do
    case $a in -*|None) ;; *) pkgs="$pkgs $a" ;; esac
done
exec sudo pacman -S --needed --noconfirm $pkgs
EOF
chmod +x /usr/local/bin/yay

render() { # $1 = JSON list of enabled modules
    local data
    data=$(printf '{"modules": {"core": {"packages": ["tree", "jq", "xdg-user-dirs"]}, "extra": {"packages": ["bc", "nano"]}, "svc": {"services": ["x.service"]}}, "enabled": %s, "hasNvidia": false, "hasAmd": false, "hasIntel": false}' "$1")
    su "$USER_NAME" -c "cd ~/repo && chezmoi execute-template --source home --override-data '$data' \
        < home/.chezmoiscripts/run_onchange_before_10-packages.sh.tmpl > /tmp/run.sh"
}
run_noninteractive() { su "$USER_NAME" -c "bash /tmp/run.sh" </dev/null; }
run_answer() { script -qec "su $USER_NAME -c 'bash /tmp/run.sh'" /dev/null <<<"$1"; }

words() { tr '\n' ' ' | xargs; }
metas()     { pacman -Qgq umbriel-dotfiles 2>/dev/null | sort | words; }
installed() { for p in tree jq bc nano; do pacman -Q "$p" >/dev/null 2>&1 && echo "$p"; done | words; }
asdeps()    { pacman -Qdq tree jq bc nano 2>/dev/null | sort | words; }
pending()   { sort "$STATE/pending-orphans" 2>/dev/null | words; }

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
check "pending"   "$(pending)"   ""

echo "::group::2. disable extra + svc, non-interactive"
render '[]'; run_noninteractive
echo "::endgroup::"
check "metas"     "$(metas)"     "umbriel-dotfiles-core"
check "installed" "$(installed)" "tree jq bc nano"
check "pending"   "$(pending)"   "bc nano"

echo "::group::3. re-run, answer n"
run_answer n
echo "::endgroup::"
check "installed" "$(installed)" "tree jq bc nano"
check "pending"   "$(pending)"   "bc nano"

echo "::group::4. re-run, answer y"
run_answer y
echo "::endgroup::"
check "installed" "$(installed)" "tree jq"
check "pending"   "$(pending)"   ""
check "metas"     "$(metas)"     "umbriel-dotfiles-core"

exit "$fail"
