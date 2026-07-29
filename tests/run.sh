#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INPUTRC="${REPO_ROOT}/.inputrc"
# shellcheck source=../lib/bindings.sh
. "${REPO_ROOT}/lib/bindings.sh"

PASS=0
FAIL=0

ok() {
    PASS=$((PASS + 1))
    printf 'ok   %s\n' "$1"
}

bad() {
    FAIL=$((FAIL + 1))
    printf 'FAIL %s\n' "$1"
}

assert_true() {
    local label="$1"
    shift
    if "$@"; then ok "$label"; else bad "$label"; fi
}

test_inputrc_present() {
    assert_true "inputrc exists" test -f "$INPUTRC"
}

test_binding_count() {
    local count
    count="$(count_bindings "$INPUTRC")"
    if [ "$count" -ge 8 ]; then ok "binding count ${count}"; else bad "binding count ${count}"; fi
}

test_no_duplicate_keys() {
    local dups
    dups="$(duplicate_keys "$INPUTRC")"
    if [ -z "$dups" ]; then ok "no duplicate key sequences"; else bad "duplicate keys: ${dups}"; fi
}

test_history_search_bindings() {
    assert_true "up arrow searches history" has_binding "$INPUTRC" '\e[A'
    assert_true "down arrow searches history" has_binding "$INPUTRC" '\e[B'
}

test_include_first() {
    local first
    first="$(grep -vE '^[[:space:]]*(#|$)' "$INPUTRC" | head -n 1)"
    if [ "$first" = '$include /etc/inputrc' ]; then ok "include directive comes first"; else bad "include directive comes first"; fi
}

test_set_directives() {
    local sets
    sets="$(set_directives "$INPUTRC")"
    if printf '%s\n' "$sets" | grep -qx 'editing-mode'; then ok "editing-mode is set"; else bad "editing-mode is set"; fi
}

test_profiles_toml() {
    local file="${REPO_ROOT}/config/profiles.toml"
    if ! command -v python3 >/dev/null 2>&1; then
        ok "toml check skipped"
        return 0
    fi
    if ! python3 -c 'import tomllib' >/dev/null 2>&1; then
        ok "toml check skipped"
        return 0
    fi
    if python3 - "$file" <<'PY'
import sys
import tomllib

with open(sys.argv[1], "rb") as handle:
    data = tomllib.load(handle)
assert "profiles" in data
assert "full" in data["profiles"]
PY
    then
        ok "profiles.toml parses"
    else
        bad "profiles.toml parses"
    fi
}

test_dry_run() {
    local tmp
    tmp="$(mktemp -d)"
    HOME="$tmp" "${REPO_ROOT}/install.sh" --dry-run --target "${tmp}/.inputrc" >/dev/null
    if [ ! -e "${tmp}/.inputrc" ]; then ok "dry run writes nothing"; else bad "dry run writes nothing"; fi
    rm -rf "$tmp"
}

test_install_link() {
    local tmp
    tmp="$(mktemp -d)"
    HOME="$tmp" "${REPO_ROOT}/install.sh" --target "${tmp}/.inputrc" >/dev/null
    HOME="$tmp" "${REPO_ROOT}/install.sh" --target "${tmp}/.inputrc" >/dev/null
    if [ -L "${tmp}/.inputrc" ] && [ "$(readlink -f "${tmp}/.inputrc")" = "$INPUTRC" ]; then
        ok "install links and is idempotent"
    else
        bad "install links and is idempotent"
    fi
    rm -rf "$tmp"
}

for extra in "${REPO_ROOT}"/tests/extra/*.sh; do
    [ -e "$extra" ] || continue
    # shellcheck source=/dev/null
    . "$extra"
done

for fn in $(declare -F | awk '{print $3}' | grep '^test_'); do
    "$fn"
done

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
