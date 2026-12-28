# Operações sobre a mensagem (JSON) entregue aos comandos.

# field <env> <chave>
field() { jq -r --arg key "$2" '.[$key] // ""' <<<"$1"; }

# reply <env> <texto>
reply() {
    api send "$(jq -c --arg text "$2" '{chatId, text: ("\u200b" + $text), quotedMsgKey: .key,
        quotedBody: .body, senderParticipant: .senderId}' <<<"$1")" >/dev/null
}

# Lê a mensagem da entrada e acrescenta isCmd, prefix, command, arg, args e isOwner.
build_env() {
    jq -c --argjson commands "$(jq -c .commands "$SETTINGS_DIR/config.json")" '
        def number: tostring | split("@")[0] // "" | split(":")[0] // "";
        (.body // "") as $body
        | ([$commands.prefixes[] | select(. != "" and (. as $p | $body | startswith($p)))][0] // "") as $prefix
        | (if $prefix == "" then {command: "", arg: ""}
           else $body[($prefix | length):] | capture("^\\s*(?<command>\\S*)\\s*(?<arg>[\\s\\S]*)$") end) as $parsed
        | (.senderId | number) as $sender
        | . + {
            isCmd: ($parsed.command != ""),
            prefix: $prefix,
            command: ($parsed.command | ascii_downcase),
            arg: $parsed.arg,
            args: [$parsed.arg | splits("\\s+") | select(. != "")],
            isOwner: any($commands.owners[]; number == $sender)
          }'
}
