# Avisa quando há outra versão publicada.

REMOTE_PACKAGE="https://raw.githubusercontent.com/KillovSky/Nyx/main/package.json"

update_check() {
    local remote release='[.version, .build_date, .build_name] | join(" ")'
    if ! remote=$(curl -fsS --max-time 10 "$REMOTE_PACKAGE"); then
        log WARN "Não foi possível verificar a versão."
        return
    fi
    [[ $(jq -r "$release" <<<"$remote") == "$(jq -r "$release" "$NYX_ROOT/package.json")" ]] ||
        log INFO "Versão publicada: $(jq -r '"\(.version) \(.homepage)"' <<<"$remote")"
}

update_watch() {
    while true; do
        update_check
        sleep "$1"
    done
}
