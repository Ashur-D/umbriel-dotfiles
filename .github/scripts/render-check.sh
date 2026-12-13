#!/bin/bash
# Renders the whole chezmoi tree for one machine config and lints the output.
# Usage: render-check.sh '<json data>'   (same keys as [data] in chezmoi.toml)
set -euo pipefail

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/home" "$work/out"
printf '{"data": %s}\n' "$1" > "$work/config.json"

echo "::group::Render"
# The warning about .chezmoi.toml.tmpl is expected: CI supplies the data directly.
HOME="$work/home" chezmoi --config "$work/config.json" --config-format json \
    --source . --destination "$work/home" --cache "$work/cache" \
    --persistent-state "$work/state.boltdb" \
    archive --format tar > "$work/tree.tar"
tar -xmf "$work/tree.tar" -C "$work/out"
find "$work/out" -type f | sed "s|$work/out/||" | sort
echo "::endgroup::"

cd "$work/out"
fail=0

echo "::group::Shell"
for f in .chezmoiscripts/*.sh .bashrc .bash_profile; do
    bash -n "$f" || fail=1
    # SC1090/SC1091: sourcing files that only exist on the real machine.
    shellcheck --shell=bash --severity=warning --exclude=SC1090,SC1091 "$f" || fail=1
done
echo "::endgroup::"

echo "::group::TOML / JSON / Lua"
while IFS= read -r f; do
    python3 -c 'import sys, tomllib; tomllib.load(open(sys.argv[1], "rb"))' "$f" \
        || { echo "::error file=$f::invalid TOML"; fail=1; }
done < <(find . -name '*.toml')
if [ -f .config/fastfetch/config.jsonc ]; then
    python3 -m json.tool .config/fastfetch/config.jsonc >/dev/null \
        || { echo "::error::invalid fastfetch config"; fail=1; }
fi
while IFS= read -r f; do
    luajit -b "$f" /dev/null || { echo "::error file=$f::invalid Lua"; fail=1; }
done < <(find . -name '*.lua')
echo "::endgroup::"

exit "$fail"
