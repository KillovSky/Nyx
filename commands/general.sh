# Comandos gerais.

cmd_menu() {
    local prefix name names
    prefix=$(field "$1" prefix)
    names=$(for name in "${!COMMANDS[@]}"; do echo "$prefix$name"; done | sort)
    reply "$1" "Comandos Nyx:
$names"
}

cmd_ping() {
    local reaction
    reaction=$(jq -c '{chatId, msgId: .id, emoji: "🏓", remoteJid: .key.remoteJid, senderId}' <<<"$1")
    api react "$reaction" >/dev/null && reply "$1" "Pong! (Shell)"
}

cmd_env() {
    local text
    text=$(jq . <<<"$1")
    reply "$1" "${text:0:3500}"
}

cmd_group() {
    local group
    if [[ $(field "$1" isGroup) != true ]]; then
        reply "$1" "Use em um grupo."
        return
    fi
    group=$(api group "$(jq -c '{chatId}' <<<"$1")") || return
    reply "$1" "$(jq -r '.group | "\(.name): \(.memberCount) membros, prefixo \(.prefix)"' <<<"$group")"
}

register shmenu cmd_menu
register shping cmd_ping
register shenv cmd_env
register shgrupo cmd_group
