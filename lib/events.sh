# Eventos da Iris via Socket.IO (Engine.IO v4) usando websocat.

# Mantém uma conexão até o primeiro erro.
events_stream() {
    local url frame input output pid
    iris_login || return
    url="${IRIS_URL/#http/ws}/socket.io/?EIO=4&transport=websocket"
    # -E encerra junto com o servidor; -B comporta o histórico enviado ao conectar.
    coproc SOCKET {
        exec websocat -t -E -B 16777216 "${WEBSOCAT_TLS[@]}" \
            --header="Cookie: terminal_sid=$(<"$SESSION_FILE")" "$url"
    }
    pid=$SOCKET_PID
    exec {input}<&"${SOCKET[0]}" {output}>&"${SOCKET[1]}"

    while IFS= read -r -t 90 -u "$input" frame; do
        case $frame in
            0*) echo 40 >&"$output" ;;
            2) echo 3 >&"$output" ;;
            40*)
                log INFO "Conectado à Iris."
                RETRY_DELAY=1
                ;;
            41* | 44* | '42["error"'*) break ;;
            '42["whatsapp:message",'*) on_message "${frame:2}" ;;
        esac
    done

    exec {input}<&- {output}>&-
    kill "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    return 1
}

on_message() {
    local env
    local allow
    allow=$(config '.commands.fromMe == true')
    # \u200b marca as respostas dos parceiros, que nunca são reprocessadas.
    env=$(jq -c --argjson allow "$allow" '.[1] | select(.fromMe != true
        or ($allow and ((.body // "") | startswith("\u200b") | not)))' <<<"$1" | build_env) || return 0
    [[ -z $env ]] || dispatch "$env" </dev/null
}
