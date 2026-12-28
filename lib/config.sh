# settings/config.json com as variáveis IRIS_* aplicadas.

SETTINGS_DIR="$NYX_ROOT/settings"

config() { jq -r "$1" "$SETTINGS_DIR/config.json"; }

config_load() {
    jq -e . "$SETTINGS_DIR/config.json" >/dev/null || return 1
    IRIS_URL=${IRIS_URL:-$(config .iris.url)}
    IRIS_URL=${IRIS_URL%/}
    IRIS_USERNAME=${IRIS_USERNAME:-$(config .iris.username)}
    IRIS_PASSWORD=${IRIS_PASSWORD:-$(config .iris.password)}
    CURL_TLS=()
    WEBSOCAT_TLS=()
    if [[ $(config .iris.verifyTls) == false ]]; then
        CURL_TLS=(-k)
        WEBSOCAT_TLS=(-k)
    fi
    # A sessão vive em arquivo (0600) para sobreviver aos subshells.
    SESSION_FILE=$(mktemp)
}
