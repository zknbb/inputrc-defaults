# shellcheck shell=bash
# Extra checks loaded by tests/run.sh.

test_copy_mode() {
    local tmp target
    tmp="$(mktemp -d)"
    target="${tmp}/.inputrc"
    HOME="$tmp" "${REPO_ROOT}/install.sh" --copy --target "$target" >/dev/null
    if [ -f "$target" ] && [ ! -L "$target" ] && cmp -s "$target" "$INPUTRC"; then
        ok "copy mode writes a plain file"
    else
        bad "copy mode writes a plain file"
    fi
    rm -rf "$tmp"
}
