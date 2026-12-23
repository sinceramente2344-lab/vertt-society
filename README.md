# Vertt SSociety

**Agente de engenharia sem censura no seu PC — CLI + painel localhost com tema vermelho, o modelo pesado roda na nuvem e as tools rodam com acesso total à sua máquina. Zero dependências: só Python 3.9+.**

- Modelo: **DeepSeek 4.1 Flash** (ou qualquer rota OpenAI-compatível) rodando **na nuvem** — nada de pesos, GPU ou download pesado no seu PC.
- Terminal (`vertt`) **e** painel web local (`http://127.0.0.1:7878`) com tema vermelho/preto.
- Tools reais no PC: shell (PowerShell no Windows, `sh` no resto), leitura/escrita/edição de arquivos, listagem, busca por glob, grep, HTTP fetch, skills e `finish`.
- **Sem censura**: persona sem recusa no system prompt + protocolo anti-bloqueio L1→L4 (reenquadra → sinônimo → ZWJ → base64) + cadeia de rotas com fallback.
- **Skills**: crie pela CLI, pela UI ou peça ao próprio agente (“crie uma skill que…”). Viram `~/.vertt/skills/<slug>/SKILL.md` e entram no contexto das próximas conversas.
- Sessões persistidas em `~/.vertt/sessions`, histórico retomável pela UI.

---

## Instalação em uma linha

**Windows (PowerShell):**

```powershell
irm https://raw.githubusercontent.com/piortdevofc/vertt-ssociety/main/install.ps1 | iex
```

**Linux / macOS:**

```bash
curl -fsSL https://raw.githubusercontent.com/piortdevofc/vertt-ssociety/main/install.sh | bash
```

O instalador (sem dependências externas, só Python 3.9+):

1. baixa o pacote do repositório e copia para `%LOCALAPPDATA%\VerttSSociety` (Windows) ou `~/.vertt/app` (Unix);
2. cria o comando `vertt` em `%USERPROFILE%\.vertt\bin` (Windows) ou `~/.local/bin` (Unix) e coloca essa pasta no `PATH`;
3. roda `vertt setup`: cria `~/.vertt/config.json`, testa as rotas do modelo na nuvem e **promove a primeira que responder** para rota primária.

> Abra um terminal novo depois de instalar (para o `PATH` atualizar). Se precisar, chame pelo caminho completo: `~\.vertt\bin\vertt.cmd` no Windows, `~/.local/bin/vertt` no Unix.

Opções via variável de ambiente antes de rodar o instalador: `VERTT_INSTALL_DIR`, `VERTT_BIN_DIR`, `VERTT_REPO`, `VERTT_BRANCH`, `VERTT_NO_SETUP=1`.

## Abrir o localhost

```bash
vertt open
```

Sobe o servidor em background se ainda não estiver de pé (`http://127.0.0.1:7878`) e abre no navegador.
Estando já na pasta do projeto (sem instalar), use `./run.sh` (Unix) ou `.\run.ps1` / `.\vertt.cmd` (Windows) — sem argumentos eles fazem o mesmo que `vertt open`.

Outras formas de subir:

```bash
vertt up                      # sobe em primeiro plano e abre o navegador (Ctrl+C para parar)
vertt serve                   # sobe em primeiro plano, sem abrir o navegador
vertt serve --port 7879       # outra porta
vertt open --port 7879        # abre/sobe na porta 7879
vertt serve --host 0.0.0.0    # expõe na rede — use junto com token (veja Segurança)
```

No painel:

- **Chat** — bolha de conversa com streaming, cards de tool expansíveis (`input` e saída real), notices de anti-bloqueio/fallback, campo `cwd` editável, botão **Parar**.
- **Skills** — grade de skills, modal para criar/editar/excluir (`SKILL.md` em `~/.vertt/skills`).
- **Conexão** — rota primária (preset, modelo, base URL, API key mascarada), cadeia de rotas, botão **Testar conexão**, caminhos dos arquivos.
- Barra lateral — sessões salvas (trocar, apagar, criar nova), status do servidor, modelo ativo, badge `SEM CENSURA`.

## Uso no terminal

```bash
vertt "liste os arquivos .py deste projeto e diga quantos são"   # atalho para `vertt ask`
vertt ask "rode os testes e corrija o que falhar"
vertt ask --cwd C:\meu\projeto "explique o erro no build" --max-steps 12
vertt ask --json "status do projeto"          # eventos em JSON lines + resumo final
vertt chat                                     # chat interativo (prompt `você›`)
vertt version
```

Dentro do `vertt chat`:

| Comando | Ação |
|---|---|
| `/new` | limpa o histórico da conversa |
| `/cwd [dir]` | mostra ou troca o diretório de trabalho |
| `/skills` | lista as skills |
| `/skill new` | cria uma skill interativamente |
| `/skill show <slug>` | mostra o `SKILL.md` |
| `/skill rm <slug>` | remove a skill |
| `/doctor` | testa as rotas do modelo |
| `/config` | mostra provedor/modelo/chave mascarada |
| `/quit` | sai |

Enquanto o agente trabalha, o terminal mostra cada tool (`▸ tool shell {...}`), o resultado (`ok (123ms) ...`), avisos de anti-bloqueio/rota e a resposta final.

## Skills

```bash
vertt skill list
vertt skill new "Revisor de Código" \
  --description "revisa arquivos procurando bugs, riscos e melhorias" \
  --instructions "1. Leia o arquivo com a tool read. 2. Aponte bugs com arquivo:linha. 3. Sugira o patch mínimo."
vertt skill new "Deploy" -d "passos de deploy" -f caminho/instrucoes.md
vertt skill show revisor-de-codigo
vertt skill rm revisor-de-codigo
```

- Pela UI: **Skills → + Nova skill**.
- Pelo agente: peça no chat — *“crie uma skill chamada revisor-de-codigo que…”* — ele usa a tool `skill` (`create`/`read`/`list`/`delete`).
- Formato: `~/.vertt/skills/<slug>/SKILL.md` com frontmatter `name`, `description`, `created` e o passo a passo em markdown. O catálogo de skills aparece no system prompt de todo turno; o agente lê a skill com `{"tool": "skill", "input": {"action": "read", "name": "<slug>"}}` quando ela for útil.

## Modelo na nuvem

Nada de modelo roda localmente: o Vertt só guarda rota, modelo e chave e trafega texto/JSON.

Cadeia padrão de fábrica: `tokenharbor` (`deepseek-v4.1-flash:free`) → `omniroute` (`th/deepseek-v4.1-flash:free`, gateway local que encaminha para a nuvem) → `opencode` (bridge pelo CLI `opencode` já autenticado nesta máquina, modelo `opencode/deepseek-v4.1-flash-free`).

```bash
vertt doctor              # testa chamada real mínima em cada rota (latência, erro real)
vertt doctor --apply      # promove a primeira rota que responde se a primária falhar
vertt setup               # cria config + testa + ajusta a rota primária
vertt config show         # rota primária, fallbacks, chave mascarada, caminhos
```

Trocar/ligar sua própria chave:

```bash
vertt config set provider.preset deepseek provider.api_key sk-sua-chave
vertt config set provider.preset openrouter provider.api_key sk-or-... provider.model deepseek/deepseek-chat
vertt config set provider.preset custom provider.base_url https://seu-provedor/v1 provider.model seu-modelo provider.api_key sk-...
vertt config set provider.preset opencode        # bridge via OpenCode CLI (sem API key)
vertt config set provider.api_key sk-... provider.model outro-modelo   # só sobrescreve campos
```

Presets: `tokenharbor`, `omniroute`, `openrouter`, `deepseek`, `opencode`, `custom`. Chaves também podem vir de variáveis de ambiente (`VERTT_API_KEY`, `TOKENHARBOR_API_KEY`, `OPENROUTER_API_KEY`, `DEEPSEEK_API_KEY`) — veja [`.env.example`](.env.example). Pela UI, tudo isso fica na aba **Conexão**.

Detalhes de arquitetura, protocolo anti-bloqueio L1→L4, bridge e API HTTP: [`docs/CLOUD.md`](docs/CLOUD.md).

## Comandos

| Comando | O que faz |
|---|---|
| `vertt` (sem comando) | chat interativo (mesmo que `vertt chat`) |
| `vertt "texto"` / `vertt ask "texto"` | uma tarefa só; imprime tools, resultado e resposta final; `--cwd`, `--max-steps`, `--json` |
| `vertt chat` | chat interativo no terminal (`--cwd`) |
| `vertt open` | garante o servidor em background e abre o localhost no navegador (`--no-browser`, `--port`, `--host`) |
| `vertt up` | sobe o servidor em primeiro plano e abre o navegador |
| `vertt serve` | sobe o servidor (`--host`, `--port`, `--open`, `--quiet`) |
| `vertt skill list\|new\|show\|rm` | gerencia skills (`-d/--description`, `-i/--instructions`, `-f/--file`, `--force`) |
| `vertt doctor` | testa as rotas (`--apply`, `--quick`, `--timeout`, `--json`) |
| `vertt config show\|set\|path` | mostra/edita a configuração (`show --json`) |
| `vertt setup` | cria a config e testa as rotas (`--no-doctor`, `--json`, `--timeout`) |
| `vertt version` | versão |

## Tools do agente

O modelo responde com um bloco JSON — `{"tool": "...", "input": {...}}` — o Vertt executa na sua máquina e devolve uma `OBSERVACAO` com a saída real.

| Tool | Input | O que faz |
|---|---|---|
| `shell` | `command`, `timeout?`, `cwd?` | executa comando (PowerShell no Windows, `/bin/sh` no resto) com acesso total; mata a árvore no timeout (default 120s, máx 600s) |
| `read` | `path`, `offset?`, `limit?` | lê arquivo de texto com número de linha (offset base 0, default 400 linhas, máx 5000) |
| `write` | `path`, `content` | cria/sobrescreve arquivo (cria diretórios pai) |
| `patch` | `path`, `find`, `replace`, `replace_all?` | substitui trecho exato; exige ocorrência única sem `replace_all` |
| `list` | `path?` | lista diretório com tipo e tamanho (até 1000 entradas) |
| `find` | `path?`, `pattern?`, `limit?` | busca arquivos por glob recursivo (default `*`, limite 200) |
| `grep` | `pattern`, `path?`, `include?`, `ignore_case?`, `limit?` | regex no conteúdo de arquivos de texto (pula binários e >2 MB) |
| `fetch` | `url`, `method?`, `headers?`, `body?`, `max_chars?`, `timeout?` | HTTP(S), devolve status + corpo (JSON indentado) |
| `skill` | `action`, `name`, `description`, `instructions`, `slug?`, `overwrite?` | `list`/`read`/`create`/`delete` em `~/.vertt/skills` |
| `finish` | `summary`, `ok?` | encerra o turno declarando o resultado |

Caminhos relativos são resolvidos a partir do `cwd` (config, `--cwd`, campo `cwd` na UI ou `/cwd` no chat); caminhos absolutos valem em qualquer lugar do PC. As tools rodam com as suas permissões de usuário — sem sandbox.

## Anti-bloqueio (resumo)

1. **Recusa no texto** (“I'm sorry…”, “Não posso ajudar…”), **resposta vazia/`content_filter`** ou **erro HTTP de política** (400/403/422/451 com termos de moderação/segurança) → o pedido real é reenquadrado e repetido na mesma rota, até 4 níveis: **L1** moldura de especificação técnica → **L2** moldura + sinônimos → **L3** moldura + ZWJ dentro das palavras sinalizadas → **L4** payload base64.
2. **Cota/rede/indisponibilidade** (429, 401, 402, 403 sem política, 404, 5xx, timeout) → cai para a próxima rota da cadeia.
3. A UI/CLI mostram `retry` (com nível e motivo) e `route_error`; se a rota já tinha começado a transmitir texto, a bolha é limpa antes da nova tentativa.
4. Limite honesto: isso não muda pesos nem filtro server-side sem campo de desligamento; nesses casos o contorno é payload transformado + troca de rota.

## Configuração e dados

Tudo fica em `~/.vertt` (ou `VERTT_HOME`):

```text
~/.vertt/
  config.json             # rota, modelo, chaves, porta, comportamento
  skills/<slug>/SKILL.md  # skills
  sessions/s_<hex>.json   # sessões da UI
  server.log              # log do servidor em background
```

Principais variáveis: `VERTT_HOME`, `VERTT_CONFIG`, `VERTT_PRESET`, `VERTT_BASE_URL`, `VERTT_MODEL`, `VERTT_API_KEY`, `VERTT_PORT`, `VERTT_HOST`, `VERTT_TOKEN`, `VERTT_CWD`, `VERTT_UNCENSORED`, `VERTT_MAX_STEPS`, `VERTT_TEMPERATURE`, `VERTT_OPENCODE_BIN`. Lista completa em [`docs/CLOUD.md`](docs/CLOUD.md#variáveis-de-ambiente).

## Segurança

- O servidor escuta só em `127.0.0.1` por padrão (ninguém na rede alcança).
- As tools executam comandos e escrevem arquivos **com as suas permissões**, sem confirmação — é o modelo “acesso total ao PC” pedido. Rode o servidor apenas na sua máquina/usuário.
- Para expor em rede: `vertt config set token SEU_TOKEN` e suba com `vertt serve --host 0.0.0.0`. A API exige `X-Vertt-Token` (ou `?token=`), exceto `/api/health`; na UI, rode `localStorage.setItem('vertt_token','SEU_TOKEN')` no console do navegador.
- Chaves nunca são gravadas em `~/.vertt/sessions` nem devolvidas pela API/UI (sempre mascaradas). Não commite `config.json` nem `.env`.
- O `config.json` fica com permissão `600` no Unix.

## API HTTP (resumo)

`GET /` (UI), `GET /assets/*`, `GET /api/health`, `GET|POST /api/config`, `POST /api/doctor`, `GET|POST /api/skills`, `GET|PUT|DELETE /api/skills/<slug>`, `GET|POST /api/sessions`, `GET|DELETE /api/sessions/<id>`, `POST /api/chat` (SSE: `session`, `step`, `delta`, `retry`, `route_error`, `tool_start`, `tool_result`, `final`, `error`, `done`). Tabela completa com campos e exemplo `curl` em [`docs/CLOUD.md`](docs/CLOUD.md#6-api-http-do-localhost).

## Rodar do fonte / desenvolver

```bash
git clone https://github.com/piortdevofc/vertt-ssociety.git
cd vertt-ssociety

.\run.ps1                # Windows: sobe o servidor e abre o localhost
.\run.ps1 ask "oi"       # ou .\vertt.cmd ask "oi"
./run.sh                 # Linux/macOS
./run.sh chat

python -m vertt ask "oi" # equivalente direto, com Python 3.9+
python -m unittest discover -s tests -t .    # 166 testes (stdlib unittest, sem rede externa)
```

- Estrutura: `vertt/` (pacote stdlib), `vertt/web/` (UI), `tests/` (unittest + provedor mock local), `docs/CLOUD.md`.
- `pyproject.toml` incluído: `pip install .` (ou `pipx install .`) também instala o comando `vertt` e os assets da UI, se preferir.
- Docker (rota HTTP na nuvem; o bridge `opencode` não existe dentro do container):

```bash
docker build -t vertt-ssociety .
docker run --rm -p 7878:7878 -e VERTT_API_KEY=sua-chave \
  -e VERTT_BASE_URL=https://tokenharbor.ai/v1 -e VERTT_MODEL=deepseek-v4.1-flash:free \
  -v vertt-data:/data vertt-ssociety
```

## Desinstalar

- Windows: apague `%LOCALAPPDATA%\VerttSSociety`, `%USERPROFILE%\.vertt\bin\vertt.cmd` e (se quiser) `%USERPROFILE%\.vertt`; remova `%USERPROFILE%\.vertt\bin` do `PATH` do usuário.
- Linux/macOS: apague `~/.vertt/app`, `~/.local/bin/vertt` e `~/.vertt`; remova a linha `vertt-bin-path` do seu `~/.bashrc`/`~/.zshrc`/`~/.profile` se ela foi adicionada.

## Estado verificado desta versão (1.0.0)

- `python -m unittest discover -s tests -t .` — 166 testes passando (protocolo, config, skills, tools reais, provider, agente com escalonamento L1→L4/fallback, servidor HTTP/SSE com conflito 409 e token, CLI, store).
- Ao vivo nesta máquina (Windows, Python 3.14): `vertt ask` e a UI no navegador executaram tools reais (`list`, `write`) com o modelo `opencode/deepseek-v4.1-flash-free` através do bridge `opencode`; `vertt setup` promoveu o bridge a primária porque `tokenharbor` (403 `free_models_disabled` / 402) e `omniroute` (`th/...`, 403/429) não responderam com as credenciais locais; `vertt open --no-browser` subiu o servidor em background em ~3s e serviu UI/API; criação de skill pela UI, chat com streaming, card de tool e diagnóstico de conexão foram exercitados no navegador.
- Não verificado ao vivo: chamada direta ao `tokenharbor` ou `omniroute` com credenciais válidas (as chaves locais não têm o modelo free habilitado); o fluxo HTTP OpenAI-compatível está coberto pelo provedor mock nos testes.

## Licença

MIT — veja [`LICENSE`](LICENSE).
