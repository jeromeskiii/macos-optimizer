# ============================================================
#  vm-json.sh — verified get/set helpers for MuMu vm.json
#  Source with VM_JSON set to the target file path.
#  Requires: bash, /usr/bin/sed (BSD), grep, head
# ============================================================

# Read a numeric key from vm.json
vm_get() {
    local key="$1"
    [ -f "${VM_JSON:-}" ] || return 1
    sed -n "s/.*\"${key}\"[[:space:]]*:[[:space:]]*\([-0-9]*\).*/\1/p" "$VM_JSON" | head -1
}

# Read a boolean key from vm.json
vm_get_bool() {
    local key="$1"
    [ -f "${VM_JSON:-}" ] || return 1
    grep -o "\"${key}\"[[:space:]]*:[[:space:]]*[a-z]*" "$VM_JSON" \
        | head -1 | sed 's/.*:[[:space:]]*//'
}

# Write a numeric key; fail if read-back does not match (MED-03)
vm_set() {
    local key="$1" val="$2" got
    [ -f "${VM_JSON:-}" ] || return 1
    /usr/bin/sed -i '' -E "s/(\"${key}\"[[:space:]]*:[[:space:]]*)[-0-9]+/\1${val}/" "$VM_JSON"
    got=$(vm_get "$key")
    if [ "$got" != "$val" ]; then
        echo "  vm_set failed: ${key} wanted=${val} got=${got:-empty}" >&2
        return 1
    fi
    return 0
}

# Write a boolean key; fail if read-back does not match (MED-03)
vm_set_bool() {
    local key="$1" val="$2" got
    [ -f "${VM_JSON:-}" ] || return 1
    case "$val" in true|false) ;; *)
        echo "  vm_set_bool: invalid boolean '${val}'" >&2
        return 1
        ;;
    esac
    /usr/bin/sed -i '' -E \
        "s/(\"${key}\"[[:space:]]*:[[:space:]]*)true/\1${val}/; s/(\"${key}\"[[:space:]]*:[[:space:]]*)false/\1${val}/" \
        "$VM_JSON"
    got=$(vm_get_bool "$key")
    if [ "$got" != "$val" ]; then
        echo "  vm_set_bool failed: ${key} wanted=${val} got=${got:-empty}" >&2
        return 1
    fi
    return 0
}

# BSD sed leaves .!PID!name temp files behind — sweep them up
vm_cleanup() {
    local dir
    dir=$(dirname "${VM_JSON:-.}")
    rm -f "${dir}"/'.!'*'!vm.json' 2>/dev/null
    true
}
