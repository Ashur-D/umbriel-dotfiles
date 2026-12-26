#!/bin/bash
# End-to-end test of the after-scripts (setup.sh and greeter.sh) under a real
# `chezmoi apply`. Runs as root in a throwaway Arch container (it creates
# users, edits sudoers and writes to /etc). Never run it on a real machine.
#
# sudo is wrapped to log every call; systemctl and the noctalia tools are
# fakes. Checks:
#   1. a first apply sets up greetd, the greeter settings and the PAM lines
#   2. a second apply with no changes makes no sudo calls
#   3. editing greeter.toml re-installs it, without adding the PAM lines twice
#   4. and the apply after that makes no sudo calls again
#   5. a wallpaper download that breaks off leaves nothing behind, and the next
#      apply gets them all, once
# The packages script is left out (e2e-packages.sh covers it).
set -euo pipefail

[ -f /.dockerenv ] || [ -n "${CI:-}" ] || { echo "refusing to run outside a container/CI" >&2; exit 2; }

REPO="${1:-$PWD}"
U=e2e
H=/home/$U
LOG=/tmp/sudo.log
fail=0

pacman -Syu --noconfirm --needed chezmoi sudo >/dev/null
id "$U" >/dev/null 2>&1 || useradd -m "$U"
id greeter >/dev/null 2>&1 || useradd -r greeter
echo "$U ALL=(ALL) NOPASSWD: ALL" > "/etc/sudoers.d/$U"
cp -R "$REPO" "$H/repo"
rm "$H"/repo/home/.chezmoiscripts/run_onchange_before_10-packages.sh.tmpl
printf '{"data": {"enabled": [], "hasNvidia": false, "nvidiaOnly": false, "hasAmd": false, "hasIntel": false, "primaryOutput": "DP-1", "primaryMode": ""}}\n' > "$H/config.json"
chown -R "$U" "$H"

# What the greetd, greeter and oo7 packages would have installed.
mkdir -p /etc/greetd /etc/pam.d /usr/lib/security
printf '[terminal]\nvt = 1\n\n[default_session]\ncommand = "agreety --cmd /bin/sh"\nuser = "greeter"\n' > /etc/greetd/config.toml
printf 'auth       required     pam_securetty.so\naccount    include      login\n' > /etc/pam.d/greetd
touch /usr/lib/security/pam_oo7.so

fake() { printf '#!/bin/bash\n%s\n' "$2" > "/usr/local/bin/$1"; chmod +x "/usr/local/bin/$1"; }
fake sudo 'echo "$*" >> '"$LOG"'; exec /usr/bin/sudo "$@"'
# Remembers enabled units in /tmp/units; no user manager, like a TTY install.
fake systemctl 'd=/tmp/units; mkdir -p $d
[ "$1" = --user ] && exit 1
case $1 in
    is-enabled|is-active) [ -e "$d/${@: -1}" ] ;;
    enable) touch "$d/${@: -1}" ;;
    *) exit 0 ;;
esac'
fake noctalia-greeter-session 'exit 0'
mv /usr/local/bin/noctalia-greeter-session /usr/bin/
fake noctalia-greeter-apply-appearance 'install -d -m 0750 -o greeter -g greeter /var/lib/noctalia-greeter'
fake noctalia-greeter 'exit 0'
fake noctalia 'exit 1' # not running
# Wallpaper download: the first one breaks off halfway, like a dropped connection.
mkdir -p /tmp/w/wallpapers-main/wallpapers
for i in 1 2 3; do head -c 100000 /dev/urandom > "/tmp/w/wallpapers-main/wallpapers/$i.png"; done
tar -czf /tmp/wallpapers.tgz -C /tmp/w wallpapers-main
fake curl 'echo x >> /tmp/curl.log
out=/dev/stdout
while [ $# -gt 0 ]; do [ "$1" = -o ] && out=$2; shift; done
[ "$(wc -l < /tmp/curl.log)" -gt 1 ] || { head -c 150000 /tmp/wallpapers.tgz > "$out"; exit 18; }
cat /tmp/wallpapers.tgz > "$out"'

apply() {
    : > "$LOG"; chmod 666 "$LOG"
    su "$U" -c "chezmoi --config ~/config.json --config-format json --source ~/repo/home apply --no-tty" </dev/null
}
sudo_calls() { grep -c . "$LOG" || true; }
wallpapers() { find "$H/Pictures/wallpapers" -name '*.png' 2>/dev/null | wc -l; }
pam_lines() { grep -c pam_oo7.so /etc/pam.d/greetd || true; }
check() { # name actual expected
    if [ "$2" = "$3" ]; then
        echo "  ok   $1: '$2'"
    else
        echo "::error::$1: expected '$3', got '$2'"
        fail=1
    fi
}

echo "::group::1. first apply"
apply
cat "$LOG"
echo "::endgroup::"
check "greetd command" "$(grep '^command' /etc/greetd/config.toml)" 'command = "/usr/bin/noctalia-greeter-session"'
check "greetd enabled" "$(ls /tmp/units | grep greetd)" "greetd.service"
check "greeter.toml"   "$(sha256sum < /var/lib/noctalia-greeter/greeter.toml)" "$(sha256sum < "$H/.config/noctalia-greeter/greeter.toml")"
check "owner"          "$(stat -c %U /var/lib/noctalia-greeter/greeter.toml)" "greeter"
check "pam lines"      "$(pam_lines)" "2"
check "wallpapers after a broken download" "$(wallpapers)" "0"

echo "::group::2. apply again, nothing changed"
apply
cat "$LOG"
echo "::endgroup::"
check "sudo calls" "$(sudo_calls)" "0"
check "wallpapers" "$(wallpapers)" "3"

echo "::group::3. edit greeter.toml"
echo "# edited" >> "$H/repo/home/dot_config/noctalia-greeter/greeter.toml"
apply
cat "$LOG"
echo "::endgroup::"
check "greeter.toml updated" "$(tail -1 /var/lib/noctalia-greeter/greeter.toml)" "# edited"
check "pam lines"            "$(pam_lines)" "2"

echo "::group::4. apply again"
apply
echo "::endgroup::"
check "sudo calls" "$(sudo_calls)" "0"
check "wallpaper downloads" "$(wc -l < /tmp/curl.log)" "2"

exit "$fail"
