#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/bindings.sh
. "${SCRIPT_DIR}/lib/bindings.sh"

SOURCE="${SCRIPT_DIR}/.inputrc"
TARGET="${HOME}/.inputrc"
PROFILE="full"
MODE="link"
DRY_RUN=0
FORCE=0

usage() {
    cat <<'EOF'
Usage: install.sh [options]

  --profile <name>   profile from config/profiles.toml (default: full)
  --target <path>    destination file (default: ~/.inputrc)
  --copy             copy the file instead of symlinking it
  --dry-run          report actions without touching the filesystem
  --force            replace a symlink that points outside this repository
  -h, --help         show this message
EOF
}

log() {
    printf '%s\n' "$*"
}

fail() {
    printf 'error: %s\n' "$*" >&2
    exit 1
}

parse_args() {
    while [ "$#" -gt 0 ]; do
        case "$1" in
            --profile)
                [ "$#" -ge 2 ] || fail "--profile needs a value"
                PROFILE="$2"
                shift 2
                ;;
            --target)
                [ "$#" -ge 2 ] || fail "--target needs a value"
                TARGET="$2"
                shift 2
                ;;
            --copy) MODE="copy"; shift ;;
            --dry-run) DRY_RUN=1; shift ;;
            --force) FORCE=1; shift ;;
            -h|--help) usage; exit 0 ;;
            *) fail "unknown option: $1" ;;
        esac
    done
}

validate_source() {
    [ -f "$SOURCE" ] || fail "missing source file: ${SOURCE}"
    local dups count
    dups="$(duplicate_keys "$SOURCE")"
    [ -z "$dups" ] || fail "duplicate key bindings: ${dups}"
    count="$(count_bindings "$SOURCE")"
    [ "$count" -ge 8 ] || fail "expected at least 8 bindings, found ${count}"
}

validate_profile() {
    local table="${SCRIPT_DIR}/config/profiles.toml"
    [ -f "$table" ] || return 0
    profile_names "$table" | grep -Fxq -- "$PROFILE" || fail "unknown profile: ${PROFILE}"
}

backup_target() {
    [ -e "$TARGET" ] || return 0
    if [ -L "$TARGET" ]; then
        if [ "$(readlink -f "$TARGET")" = "$SOURCE" ]; then
            return 0
        fi
        [ "$FORCE" -eq 1 ] || fail "refusing to replace symlink ${TARGET} (use --force)"
    fi
    local stamp backup
    stamp="$(date -u +%Y%m%dT%H%M%SZ)"
    backup="${TARGET}.bak.${stamp}"
    log "backup: ${backup}"
    [ "$DRY_RUN" -eq 1 ] || cp -p "$TARGET" "$backup"
}

install_target() {
    mkdir -p "$(dirname "$TARGET")"
    if [ "$DRY_RUN" -eq 1 ]; then
        log "would install ${SOURCE} -> ${TARGET} (${MODE}, profile ${PROFILE})"
        return 0
    fi
    if [ "$MODE" = "copy" ]; then
        install -m 0644 "$SOURCE" "$TARGET"
    else
        ln -sfn "$SOURCE" "$TARGET"
    fi
    log "installed ${TARGET}"
}

main() {
    parse_args "$@"
    validate_source
    validate_profile
    backup_target
    install_target
    log "reload with: bind -f ${TARGET}"
}

main "$@"
