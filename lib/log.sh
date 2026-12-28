log() {
    local level=$1
    shift
    printf '%(%Y-%m-%d %H:%M:%S)T %-5s %s\n' -1 "$level" "$*" >&2
}

die() {
    log ERROR "$*"
    exit 1
}
