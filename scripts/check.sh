#!/usr/bin/env bash
# Local checks before committing: render every chezmoi script/template, syntax
# check the shell, parse TOML, and validate the Umbriel and Noctalia configs.
#
# Usage: ./scripts/check.sh
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1

fail=0
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT

pass() { printf 'ok   %s\n' "$*"; }
fail_msg() { printf 'FAIL %s\n' "$*" >&2; fail=1; }
note() { printf '\n==> %s\n' "$*"; }

have() { command -v "$1" >/dev/null 2>&1; }

if ! have chezmoi; then
    echo "chezmoi is required to render the templates" >&2
    exit 1
fi

# --- Chezmoi scripts: render, bash -n, optional shellcheck -------------------
note "Chezmoi scripts"
for src in home/.chezmoiscripts/*.tmpl; do
    name=$(basename "${src%.tmpl}")
    out="$tmp/$name"

    if ! chezmoi execute-template <"$src" >"$out" 2>"$tmp/render.err"; then
        fail_msg "render $src"
        sed 's/^/     /' "$tmp/render.err" >&2
        continue
    fi
    pass "render $name"

    if bash -n "$out" 2>"$tmp/syntax.err"; then
        pass "bash -n $name"
    else
        fail_msg "bash -n $name"
        sed 's/^/     /' "$tmp/syntax.err" >&2
    fi

    if have shellcheck; then
        if shellcheck -S warning "$out"; then
            pass "shellcheck $name"
        else
            fail_msg "shellcheck $name"
        fi
    fi
done

if ! have shellcheck; then
    echo "     (shellcheck not installed; skipped)"
fi

# --- TOML -------------------------------------------------------------------
note "TOML files"
python3 - "$PWD" <<'PY'
import pathlib
import sys
import tomllib

root = pathlib.Path(sys.argv[1])
files = sorted((root / "home").rglob("*.toml"))
bad = 0
for path in files:
    try:
        with path.open("rb") as handle:
            tomllib.load(handle)
    except Exception as exc:  # noqa: BLE001 - report any parse error
        rel = path.relative_to(root)
        print(f"FAIL {rel}: {exc}", file=sys.stderr)
        bad = 1
if not bad:
    print(f"ok   {len(files)} TOML files")
sys.exit(bad)
PY
[ $? -ne 0 ] && fail=1

# --- Umbriel config ---------------------------------------------------------
note "Umbriel config"
if have umbriel; then
    umb="$tmp/umbriel"
    mkdir -p "$umb"
    cp -R home/dot_config/umbriel/. "$umb/"
    rm -f "$umb/general.toml.tmpl"
    if chezmoi execute-template <home/dot_config/umbriel/general.toml.tmpl >"$umb/general.toml" 2>"$tmp/umb-render.err"; then
        if umbriel config validate -c "$umb/config.toml" >"$tmp/umb-validate.out" 2>&1; then
            pass "umbriel config validate"
        else
            fail_msg "umbriel config validate"
            sed 's/^/     /' "$tmp/umb-validate.out" >&2
        fi
    else
        fail_msg "render home/dot_config/umbriel/general.toml.tmpl"
        sed 's/^/     /' "$tmp/umb-render.err" >&2
    fi
else
    echo "     (umbriel not installed; skipped)"
fi

# --- Noctalia config --------------------------------------------------------
note "Noctalia config"
if have noctalia; then
    if noctalia config validate "$PWD/home/dot_config/noctalia/config.toml" >"$tmp/noctalia.out" 2>&1; then
        pass "noctalia config validate"
    else
        fail_msg "noctalia config validate"
        sed 's/^/     /' "$tmp/noctalia.out" >&2
    fi
else
    echo "     (noctalia not installed; skipped)"
fi

# --- Result -----------------------------------------------------------------
if [ "$fail" -ne 0 ]; then
    printf '\nchecks failed\n' >&2
    exit 1
fi
printf '\nall checks passed\n'
