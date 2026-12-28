# Ciclo de vida da Nyx: dependências, limpeza e reconexão.

require_tools() {
    local tool
    for tool in curl jq websocat; do
        command -v "$tool" >/dev/null || die "Instale o '$tool' e tente novamente."
    done
}

main() {
    local updater='' delay_limit=60 status
    require_tools
    config_load || die "settings/config.json ilegível."

    if (( $(config .updates.intervalSeconds) > 0 )); then
        update_watch "$(config .updates.intervalSeconds)" &
        updater=$!
    fi
    trap '[[ -z $updater ]] || kill "$updater" 2>/dev/null; rm -f "$SESSION_FILE"' EXIT
    trap 'exit 0' INT TERM

    RETRY_DELAY=1
    while true; do
        events_stream
        status=$?
        (( status != AUTH_FAILED )) || exit 1
        log WARN "Sem conexão. Nova tentativa em ${RETRY_DELAY}s."
        sleep "$RETRY_DELAY"
        RETRY_DELAY=$(( RETRY_DELAY * 2 < delay_limit ? RETRY_DELAY * 2 : delay_limit ))
    done
}
