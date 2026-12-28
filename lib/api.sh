# Cliente REST autenticado, guiado pelo catálogo settings/endpoints.json.
# Dados vindos do WhatsApp passam só por jq e stdin, nunca são interpretados pelo shell.

# Status de saída para credenciais recusadas: repetir faz a Iris bloquear o IP.
AUTH_FAILED=2
EMPTY_PARAMS='{}'

iris_login() {
    local response status
    if [[ -z $IRIS_PASSWORD ]]; then
        log ERROR "Defina IRIS_PASSWORD ou iris.password."
        return "$AUTH_FAILED"
    fi
    response=$(U=$IRIS_USERNAME P=$IRIS_PASSWORD jq -n '{username: env.U, password: env.P}' |
        curl -sS "${CURL_TLS[@]}" --max-time 15 -H 'Content-Type: application/json' \
            --data-binary @- -w '\n%{http_code}' "$IRIS_URL/login") || return 1
    status=${response##*$'\n'}
    response=${response%$'\n'*}
    if [[ $status == 401 ]]; then
        log ERROR "Login recusado pela Iris: $response"
        return "$AUTH_FAILED"
    fi
    jq -er .sessionId <<<"$response" >"$SESSION_FILE"
}

# request <método> <rota> <corpo> <arquivo-de-saída>: imprime o status HTTP.
request() {
    local method=${1//$'\r'/}
    local path=${2//$'\r'/}
    local body=$3
    local out_file=$4
    local url="$IRIS_URL$path"
    url=${url//$'\r'/}
    url=${url//$'\n'/}

    local hdr code ret
    hdr=$(mktemp) || return 1
    printf 'header = "Authorization: Bearer %s"\n' "$(tr -d '\r\n' <"$SESSION_FILE")" >"$hdr"

    local curl_hdr="$hdr" curl_out="$out_file"
    if command -v cygpath >/dev/null 2>&1; then
        curl_hdr=$(cygpath -w "$hdr")
        curl_out=$(cygpath -w "$out_file")
    fi

    if [[ -n $body ]]; then
        code=$(printf '%s' "$body" | curl -sS "${CURL_TLS[@]}" --max-time 60 -K "$curl_hdr" -X "$method" \
            -H 'Content-Type: application/json' --data-binary @- \
            -o "$curl_out" -w '%{http_code}' "$url")
    else
        code=$(curl -sS "${CURL_TLS[@]}" --max-time 60 -K "$curl_hdr" -X "$method" \
            -o "$curl_out" -w '%{http_code}' "$url")
    fi
    ret=$?
    rm -f "$hdr"
    printf '%s' "$code" | tr -d '\r\n'
    return "$ret"
}

# prepare <ação> <json>: imprime método, rota e corpo, um por linha.
prepare() {
    local permissions
    permissions=$(jq -c .permissions "$SETTINGS_DIR/config.json") || return 1
    jq -r --arg name "$1" --arg raw "$2" --argjson allowed "$permissions" '
        def fail(message): message + "\n" | halt_error(1);
        (.[$name] // fail("Ação desconhecida: \($name)")) as $spec
        | ($raw | try fromjson catch null) as $input
        | if ($input | type) != "object" then fail("Parâmetros: esperado um objeto JSON") else . end
        | if $spec.permission and $allowed[$spec.permission] != true
          then fail("\u0027\($name)\u0027 exige permissions.\($spec.permission) no config.json") else . end
        | ($input | with_entries(select(.value != null))) as $params
        | ($spec.required - ($params | keys)) as $missing
        | if $missing != [] then fail("\u0027\($name)\u0027 exige: \($missing | join(", "))") else . end
        | reduce ($spec.path | scan("\\{([A-Za-z]+)\\}") | .[0]) as $key
            ({path: $spec.path, params: $params};
             .params[$key] as $value
             | .path |= sub("\\{" + $key + "\\}"; $value | tostring | @uri)
             | del(.params[$key]))
        | if $spec.method == "GET" or $spec.method == "DELETE" then
            (.params | to_entries | map("\(.key)=\(.value | tostring | @uri)") | join("&")) as $query
            | $spec.method, .path + (if $query == "" then "" else "?" + $query end), ""
          else
            $spec.method, .path, (.params | tojson)
          end
    ' "$SETTINGS_DIR/endpoints.json"
}

# api <ação> [json]: executa uma ação (docs/PARAMETROS.md) e imprime a resposta.
api() {
	local action=$1 prepared method path body status out
    prepared=$(prepare "$action" "${2:-$EMPTY_PARAMS}") || return 1
    prepared=${prepared//$'\r'/}
    { read -r method; read -r path; read -r body; } <<<"$prepared"
    method=${method//$'\r'/}
    path=${path//$'\r'/}
    [[ -s $SESSION_FILE ]] || iris_login || return

    out=$(mktemp) || return 1
    status=$(request "$method" "$path" "$body" "$out")
    if [[ $status == 401 ]]; then
        iris_login || { rm -f "$out"; return "$AUTH_FAILED"; }
        status=$(request "$method" "$path" "$body" "$out")
    fi
    if [[ $status != 2* ]]; then
        log ERROR "$action: HTTP $status ($method $path) -> $(cat "$out")"
        rm -f "$out"
        return 1
    fi
    cat "$out"
    rm -f "$out"
}
