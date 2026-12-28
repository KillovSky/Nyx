# !shapi <ação> {json}
cmd_api() {
    local arg action params result
    arg=$(field "$1" arg)
    action=${arg%% *}
    params=${arg#"$action"}
    params=${params# }
    if [[ $action == media ]]; then
        result="$(api media "$params" | wc -c) bytes" || return
    else
        result=$(api "$action" "$params") || return
    fi
    reply "$1" "${result:0:3500}"
}

# Executa o código em outro Bash, sem a senha no ambiente. A saída vai para o terminal.
cmd_eval() {
    if [[ $(config .permissions.eval) != true ]]; then
        reply "$1" "Eval desativado (permissions.eval)."
        return
    fi
    env -u IRIS_PASSWORD timeout 30 bash -c "$(field "$1" arg)" 2>&1
}

# Como cmd_eval, mas responde com a saída.
cmd_run() {
    local result
    if [[ $(config .permissions.eval) != true ]]; then
        cmd_eval "$1"
        return
    fi
    result=$(cmd_eval "$1")
    reply "$1" "${result:-(sem saída)}"
}

register shapi cmd_api owner
register evalsh cmd_eval owner
register runcode cmd_run owner
