# Nyx

Plugin em Shell para a [Iris](https://github.com/KillovSky/Iris) 2.0. Roda em um processo separado e usa os recursos da Iris pela rede: recebe as mensagens por Socket.IO e age pela API REST. Não é preciso alterar o código da Iris.

## Requisitos

- Bash 5 ou superior, `curl`, `jq` 1.6 ou superior e [websocat](https://github.com/vi/websocat) 1.13.
- Iris 2.0 em execução, com o plugin `iris/terminal` ativo (porta HTTP 3000 por padrão).

## Instalação

1. Em `settings/config.json`, preencha `commands.owners` com o seu número (DDI e DDD, só dígitos).
2. Informe a senha da Iris (`secretKey`) pela variável `IRIS_PASSWORD`. Se o usuário não for `User`, defina também `IRIS_USERNAME`.
3. Instale e execute:

```bash
export IRIS_PASSWORD='sua-senha'
bash run.sh
```

Envie `!shping` em um chat para testar.

## Comandos

| Comando | O que faz |
|---|---|
| `!shmenu` | Lista os comandos |
| `!shping` | Reage e responde |
| `!shenv` | Mostra os dados da mensagem |
| `!shgrupo` | Resumo do grupo |
| `!shapi <ação> {json}` | Qualquer ação do catálogo (dono) |
| `!evalsh <código>` | Executa e escreve só no terminal (dono, `permissions.eval`) |
| `!runcode <código>` | Executa código (dono, `permissions.eval`) |

Os comandos de dono exigem que o remetente esteja em `commands.owners`. Em grupos que usam LID, cadastre o número do LID (veja `senderId` em `!shenv`).

## Criando um comando

```bash
# commands/general.sh
cmd_hello() {
    reply "$1" "Olá, $(field "$1" senderName)!"
}
register ola cmd_hello
```

Qualquer recurso da Iris é uma chamada do catálogo:

```bash
api presence "$(jq -c '{chatId, presence: "composing"}' <<<"$1")"
```

As ações, os campos de cada mensagem e as opções de configuração estão em [docs/PARAMETROS.md](docs/PARAMETROS.md). O funcionamento da conexão está em [docs/PROTOCOLO.md](docs/PROTOCOLO.md).

## Segurança

- Ações que alteram grupos, contas ou configuração ficam bloqueadas até `permissions.admin`.
- `permissions.exec` libera um shell **no servidor da Iris**; `permissions.eval` libera a execução de código na máquina do plugin. Ligue somente se precisar.
- Fora de `localhost`, use HTTPS.

## Estrutura

```
run.sh               ponto de entrada
lib/                 configuração, API, eventos, mensagem e despacho
commands/            comandos
settings/            configuração e catálogo de ações
docs/                referência
```

## Limitações

- As mensagens são tratadas uma por vez. Um comando com mais de 60 s faz a Iris derrubar a conexão.
- O `websocat` recebe a sessão como argumento, visível a outros usuários da máquina em `ps`. Evite servidores compartilhados.

## Licença

MIT. Veja [LICENSE](LICENSE).
