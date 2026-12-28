# Registro e despacho de comandos.

declare -A COMMANDS=() OWNER_ONLY=()
TRIGGERS=("bash test 123 +@" "bashtest123+@")

# register <nome> <função> [owner]
register() {
    COMMANDS[$1]=$2
    [[ ${3:-} != owner ]] || OWNER_ONLY[$1]=1
}

dispatch() {
    local env=$1 body trigger command errors failure
    body=$(field "$env" body)
    for trigger in "${TRIGGERS[@]}"; do
        if [[ ${body,,} == *"$trigger"* ]]; then
            reply "$env" "✔️ OK!"
            return
        fi
    done

    [[ $(field "$env" isCmd) == true ]] || return 0
    command=$(field "$env" command)
    if [[ -z ${COMMANDS["$command"]:-} ]]; then
        [[ $(config .commands.unknownReply) != true ]] || reply "$env" "Esse comando não existe ainda!"
        return 0
    fi
    [[ -z ${OWNER_ONLY["$command"]:-} || $(field "$env" isOwner) == true ]] || return 0

    errors=$(mktemp) || return 1
    if ! "${COMMANDS["$command"]}" "$env" 2>"$errors"; then
        failure=$(sed 's/^.* ERROR //' "$errors" | head -c 500)
        reply "$env" "❌ ${failure:-falha no comando}"
    fi
    cat "$errors" >&2
    rm -f "$errors"
}
