# shellcheck shell=bash
# Shared helpers for install.sh and the test harness.

binding_lines() {
    local file="$1"
    grep -E '^"' "$file" || true
}

key_sequences() {
    local file="$1"
    binding_lines "$file" | sed -E 's/^"([^"]+)".*/\1/'
}

duplicate_keys() {
    local file="$1"
    key_sequences "$file" | sort | uniq -d
}

has_binding() {
    local file="$1"
    local seq="$2"
    key_sequences "$file" | grep -Fxq -- "$seq"
}

count_bindings() {
    local file="$1"
    key_sequences "$file" | wc -l | tr -d ' '
}

set_directives() {
    local file="$1"
    grep -E '^set ' "$file" | awk '{print $2}' | sort
}

binding_target() {
    local file="$1"
    local seq="$2"
    binding_lines "$file" | grep -F -- "\"${seq}\":" | sed -E 's/.*:[[:space:]]*//'
}

profile_names() {
    local file="$1"
    grep -E '^\[profiles\.' "$file" | sed -E 's/^\[profiles\.([^]]+)\]/\1/'
}
