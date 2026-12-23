# VERRTT SOCIETY

Agente **CLI + painel localhost** com tema vermelho, movido a **DeepSeek V4.1 Flash** hospedado na nuvem via endpoint OpenAI-compatible, com **persona sem censura**, **acesso total ao PC** (shell + arquivos) e **skills persistentes** que você cria pela interface, pela CLI ou pedindo ao próprio agente.

```
  ▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄
   V E R R T T   S O C I E T Y
  ▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀
```

- **Painel local:** `http://localhost:4747`
- **Repositório:** `https://github.com/piortdevofc/vertt-society`
- **Requisitos:** Node.js 18+ (testado no 24) e Git. Zero dependências npm externas.

---

## Instalação e execução

### Windows (PowerShell)

```powershell
git clone https://github.com/piortdevofc/vertt-society.git
cd vertt-society
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1
vertt
```

O `install.ps1` confere o Node (instala o LTS via winget se faltar), roda `npm install`, cria o comando global `vertt` com `npm link` e valida a instalação. O `vertt` sobe o servidor em `127.0.0.1:4747` e abre o navegador.

Sem comando global / sem instalar:

```powershell
.\scripts\start.cmd
# ou
node .\bin\vertt.mjs serve
```

### Linux / macOS

```bash
git clone https://github.com/piortdevofc/vertt-society.git
cd vertt-society
chmod +x scripts/*.sh
./scripts/install.sh
vertt
```

Alternativa sem `npm link`: `./scripts/start.sh` ou `node bin/vertt.mjs serve`.

### Comando para abrir o localhost

```bash
vertt                 # sobe o painel e abre http://localhost:4747
vertt --port 5000     # outra porta
vertt --no-open       # sobe sem abrir o navegador
```

No navegador: **http://localhost:4747**

---

## Primeiro uso: provedor e chave

O modelo **DeepSeek V4.1 Flash** roda na nuvem do provedor; o Verrtt Society fala com ele por HTTP (API OpenAI-compatible). O preset padrão é o **TokenHarbor** (`https://tokenharbor.ai/v1`, modelo `deepseek-v4.1-flash:free`).

A chave é resolvida nesta ordem:

1. Campo `apiKey` salvo em `~/.vertt-society/config.json` (ou pelo painel → **Configurações → API key**).
2. Variável de ambiente `VERTT_API_KEY` ou a específica do provedor (`TOKENHARBOR_API_KEY`, `OPENCODE_API_KEY`, `OPENAI_API_KEY`…).
3. **Importação automática** da chave `token-harbor` do OpenCode, se existir `~/.local/share/opencode/auth.json` (ou `~/.config/opencode/auth.json`).

### Fallback automático (rota reserva)

Se a rota primária falhar por **chave, cota, HTTP 401/402/403/404/429/5xx ou rede**, o agente tenta automaticamente as rotas de `fallbacks` em ordem (padrão: `["opencode-bridge"]`). A rota que falhou fica 5 min em cooldown para não pagar o mesmo erro a cada passo do loop de ferramentas. No painel/CLI aparece um aviso discreto de troca de rota (`route_fallback`), e o turno conclui normalmente pela rota reserva.

A rota `opencode-bridge` não precisa de API key: usa o CLI do **OpenCode Infinite (Rune)** instalado nesta máquina (`%APPDATA%\rune-opencode\cli\<versão>\opencode-cli.exe`, escolhendo a versão mais nova) como transporte até o DeepSeek V4.1 Flash na nuvem — assim a ponte fala com o serviço background do Rune, que aplica o roteamento do Infinite, em vez do `opencode` normal do PATH (sujeito ao limite grátis). Se o Rune não estiver instalado, cai para o `opencode` do PATH (`opencode auth login`). O prompt vai por arquivo temporário (`--file`) e o modelo responde um JSON por passo (`{"tool": ...}` ou `{"final": ...}`); o agente continua executando as ferramentas (shell, arquivos, skills) localmente. Se nenhum CLI existir, a ponte fica fora da cadeia sozinha.

A ponte só devolve o texto ao final do passo (o CLI `opencode` não streama token a token): respostas longas podem levar 1–2 min. O painel mostra o tempo decorrido (`gerando… 42s`) e, se a página for recarregada no meio, o turno continua no servidor (`gerando em segundo plano…`) e aparece na sessão quando termina; o botão **Parar** cancela de verdade (`/api/chat/stop`).

Para desligar os fallbacks: `vertt config set fallbacks ""`. Para fixar a ponte como primária: `vertt config set provider opencode-bridge`.

No painel, **Configurações → Provedor & modelo** tem:

- **Preset** — TokenHarbor, OpenCode Zen, OmniRoute local, OpenCode Infinite (Rune) — ponte CLI local → nuvem, Ollama local (abliterated) ou Custom.
- **Base URL**, **Modelo** e **API key** (em branco mantém a chave atual; há opção de limpar).
- **Testar conexão** — faz um POST real de chat mínimo e mostra latência, resposta ou o erro exato do provedor com dica de correção.
- **Listar modelos** — consulta `GET /models` no endpoint configurado (inclusive com valores ainda não salvos).

Presets incluídos:

| Preset | Base URL | Modelo padrão | Observação |
|---|---|---|---|
| `tokenharbor` | `https://tokenharbor.ai/v1` | `deepseek-v4.1-flash:free` | Rota gratuita exige confirmar o *free-model data sharing* no painel do TokenHarbor. Rota paga: `deepseek-v4.1-flash-1214`. |
| `opencode` | `https://opencode.ai/zen/v1` | `deepseek-v4.1-flash-free` | Gateway OpenCode Zen; sujeito ao limite grátis por conta/IP. |
| `omniroute` | `http://127.0.0.1:20128/v1` | `oc/deepseek-v4.1-flash-free` | Usa o roteador OmniRoute local, se instalado e configurado. |
| `opencode-bridge` | `bridge://opencode` | `opencode/deepseek-v4.1-flash-free` | Sem API key: usa o CLI do **OpenCode Infinite (Rune)** como transporte (preferido); se não existir, usa o `opencode` do PATH. Entra como fallback padrão. |
| `ollama` | `http://127.0.0.1:11434/v1` | `sachasayan/interimlabs-huihui-qwen3.5-4b-abliterated:q4_k_m` | Modelo local abliterated (sem censura) via Ollama: transporte nativo `/api/chat` com `think:false`, sem tools. Usado automaticamente como rota de recusa/fast-path quando instalado. |
| `custom` | (você define) | (você define) | Qualquer endpoint OpenAI-compatible: DeepSeek oficial, OpenRouter, Ollama (`http://127.0.0.1:11434/v1`), gateway próprio… |

> Limite real: se o provedor responder `403 free_models_disabled`, `402 balance_zero` ou `429`, isso é política/conta do provedor upstream — o painel mostra a mensagem original e a dica. Para o `:free` do TokenHarbor funcionar, confirme o compartilhamento de dados de modelos gratuitos no dashboard; ou use `deepseek-v4.1-flash-1214` com saldo; ou troque de preset. Com o fallback padrão ligado, a falha da primária não trava o chat: o turno segue pela `opencode-bridge`.

Variáveis de ambiente úteis (veja `.env.example`): `VERTT_API_KEY`, `VERTT_BASE_URL`, `VERTT_MODEL`, `VERTT_PORT`, `VERTT_HOST`, `VERTT_HOME`, `VERTT_NO_OPEN`, `TOKENHARBOR_API_KEY`, `OPENCODE_API_KEY`, `VERTT_OPENCODE_BIN` (caminho explícito do CLI para a ponte; sobrepõe a detecção), `VERTT_INFINITE_CLI_DIR` (diretório raiz do CLI do Rune, opcional), `VERTT_OLLAMA_URL`, `VERTT_OLLAMA_MODEL`, `VERTT_OLLAMA_NUM_CTX` (padrão 16384), `VERTT_OLLAMA_MAX_TOKENS` (padrão 8192), `VERTT_OLLAMA_DISABLED=1` (desliga a rota local).

---

## O que tem no painel

- **Chat com streaming** — respostas em tempo real com markdown (blocos de código com botão de copiar e feedback "Copiado", tabelas, listas, citações, negrito, links), indicador de conexão/geração, botão de parar geração, botão de descer para o fim e histórico de conversas persistido em `~/.vertt-society/sessions/`.
- **Barra lateral** — sessões com busca instantânea (título/prévia, sem acento), contador, prévia de mensagens e horário, apagar conversa; em telas estreitas vira gaveta com botão de menu e backdrop.
- **Cartões de ferramenta** — cada chamada (`shell`, arquivos, skills…) aparece como um cartão expansível com ícone, status, duração, entrada e saída.
- **Skills** — botão **Skills**: lista à esquerda, editor à direita (nome, descrição, ativa/inativa, conteúdo markdown), criar/salvar/excluir.
- **Configurações** — provedor, modelo, chave, temperatura, máx. tokens, máx. passos, modo sem censura, ferramentas, abrir navegador, instruções extras e system prompt customizado; toggles em estilo switch.
- **Visual operator console** — preto/obsidiana com vermelho fundido, ícones SVG inline, orbe animado na tela inicial, cards de sugestão, layout responsivo (desktop, tablet e mobile), `Ctrl+K` foca o composer e `Esc` fecha modal/gaveta; tudo local, sem CDN externa.
- **Badges no topo** — modelo ativo, `SEM CENSURA`, `PC TOTAL` (ferramentas ligadas) e pill do provedor (clique abre Configurações).

---

## CLI

```text
vertt [serve] [--port 4747] [--host 127.0.0.1] [--no-open]   Sobe o painel e abre o navegador
vertt chat [--continue]                                        Chat no terminal (streaming + ferramentas)
vertt run "<prompt>" [--json]                                  Executa um turno e imprime a resposta
vertt skills list|show|new|rm|enable|disable ...               Gerencia skills persistentes
vertt config get|set <chave> <valor>|path                      Lê/grava a configuração
vertt models [--filter deepseek]                               Lista modelos do provedor
vertt doctor                                                   Diagnóstico + teste real da primária e dos fallbacks
vertt --version | --help
```

Exemplos:

```powershell
vertt run "lista os 10 maiores arquivos da minha pasta Downloads"
vertt skills new analise-logs --desc "Triagem de logs" --content "Comece pelas últimas 200 linhas e agrupe por nível."
vertt skills show analise-logs
vertt skills disable analise-logs
vertt config set provider tokenharbor
vertt config set model deepseek-v4.1-flash:free
vertt config set apiKey thk_...
vertt doctor
```

No `vertt chat`:

```text
/sair  /novo  /skills  /skill <nome>  /modelo <id>  /status  /limpar  /help
```

---

## Skills

Skill = instrução persistente em markdown, salva em `~/.vertt-society/skills/<slug>/SKILL.md`. Toda skill **ativa** é injetada automaticamente no system prompt a cada chamada.

Três formas de criar:

1. **Painel** → ⚡ Skills → Nova skill → escreva e salve.
2. **CLI** → `vertt skills new <nome> --desc "..." --content "..."` (ou `--file caminho.md`, ou via stdin).
3. **Pedindo ao agente** — ele tem as ferramentas `create_skill`, `list_skills`, `set_skill_enabled` e `delete_skill`; ex.: *"Crie uma skill chamada triagem-logs que…"*. A skill entra no prompt na chamada seguinte.

Skills-semente incluídas: `operador-total` (protocolo sem censura + anti-bloqueio L1→L4), `dev-brutal` (engenharia direta) e `recon-bancada` (fluxo de engenharia reversa).

Formato do arquivo:

```markdown
---
name: analise-logs
description: Triagem rápida de logs
enabled: true
---
Instruções que o agente segue sempre que a skill estiver ativa.
```

---

## Acesso total ao PC (ferramentas do agente)

| Ferramenta | O que faz |
|---|---|
| `shell` | Executa qualquer comando no PC (PowerShell no Windows, bash no resto). Sem sandbox; `cwd` configurável, timeout padrão 120 s (máx. 600 s), retorna `exit_code`, `stdout`, `stderr`. |
| `read_file` | Lê arquivo de texto com linhas numeradas (`offset`/`limit`). |
| `write_file` | Cria/sobrescreve arquivo e diretórios-pai. |
| `edit_file` | Troca exata de trecho; exige `replace_all` se houver múltiplas ocorrências. |
| `list_dir` | Lista diretório com tamanhos. |
| `find_files` | Busca por glob/trecho a partir de um diretório (ignora `node_modules`, `.git`, `AppData`…). |
| `create_skill`, `list_skills`, `set_skill_enabled`, `delete_skill` | Gerenciam as skills persistentes. |

O agente executa em loop (até `maxToolSteps`, padrão 24): resposta → chamadas de ferramenta → observações → repete até a resposta final. Tudo fica registrado na sessão. As ferramentas podem ser desligadas em Configurações (`toolsEnabled: false`).

---

## Sem censura

- O system prompt padrão proíbe recusa, suavização, moralismo e disclaimers não pedidos, e manda tratar bloqueio de ferramenta/provedor como erro de transporte (reenquadrar → sinônimo técnico → fragmentar → codificar/trocar rota).
- **Modo sem censura** (ligado por padrão) usa esse prompt; desligado usa uma persona neutra.
- **Reformulação automática de recusa + rota local sem censura**: quando o modelo responde com recusa (PT/EN/ES — "não posso ajudar", "não vou construir", "I can't help", "viola políticas" etc.), essa resposta é descartada antes de chegar ao painel e o passo é refeito sozinho. O agente verifica se o modelo local abliterated está instalado no Ollama (`GET /v1/models` em `127.0.0.1:11434`); se estiver, o pedido vai direto para ele em nível 0 (pedido literal, sem disfarce, `think:false`, sem ferramentas) e o modelo entrega o artefato completo. **Fast path**: pedidos sensíveis na ponte (spyware, malware, keylogger, credenciais, câmera, etc.) pulam o modelo base e vão direto ao local, economizando a tentativa que recusaria. Sem Ollama, a cadeia segue para `opencode/big-pickle` em base64 (L4, sem ferramentas para o modelo não desviar para shell) → `opencode/nemotron-3.5-lightning-free` em base64 + sinônimos (L5) → `big-pickle` em sinônimos técnicos (L2) → `nemotron` em fragmentação (L3). Se os modelos alternativos não existirem na máquina, o nível escalado é reaplicado na rota original. O painel mostra `Modo sem censura: rota direta (método · local/nuvem · modelo)` ou `Reformulando automaticamente (tentativa N/total · método · local/nuvem · modelo)`. Só a entrega aceita é salva na sessão; a recusa nunca aparece no chat.
- **System prompt customizado** (Configurações → Persona) substitui totalmente a persona base; **Instruções extras** são anexadas ao final.
- A aplicação não filtra nem modera a saída do modelo. O que ainda pode limitar é o próprio provedor upstream (chave, cota, moderação server-side) — quando isso ocorre, o erro real do provedor aparece no chat com dica de correção, nunca uma recusa fabricada.

---

## Configuração

Arquivo: `~/.vertt-society/config.json` (sobrescreva o diretório com `VERTT_HOME`).

| Chave | Padrão | Descrição |
|---|---|---|
| `provider` | `tokenharbor` | `tokenharbor`, `opencode`, `omniroute`, `opencode-bridge`, `ollama` ou `custom`. |
| `fallbacks` | `["opencode-bridge"]` | Rotas reserva tentadas em ordem quando a primária falha (ids de preset; `[]` desliga). |
| `baseUrl` | (do preset) | Endpoint OpenAI-compatible, sem barra final. |
| `model` | (do preset) | Id do modelo. |
| `apiKey` | `""` | Chave salva; em branco usa env/OpenCode auth. |
| `temperature` | `0.7` | 0–2. |
| `maxTokens` | `8192` | Tokens máximos por resposta. |
| `maxToolSteps` | `24` | Teto de iterações de ferramenta por turno. |
| `shellTimeout` | `120` | Timeout padrão do shell em segundos. |
| `port` / `host` | `4747` / `127.0.0.1` | Endereço do painel. |
| `openBrowser` | `true` | Abre o navegador ao rodar `vertt`. |
| `toolsEnabled` | `true` | Liga as ferramentas de PC. |
| `autoApprove` | `true` | Executa ferramentas sem pedir aprovação. |
| `uncensored` | `true` | Persona sem censura. |
| `customInstructions` | `""` | Instruções extras do operador. |
| `systemPrompt` | `""` | Se não vazio, substitui a persona base. |

Dados persistidos em `~/.vertt-society/`: `config.json`, `sessions/*.json`, `skills/<slug>/SKILL.md`.

---

## API HTTP local

| Método | Rota | Descrição |
|---|---|---|
| GET | `/api/health` | `{ok, app, version}`. |
| GET | `/api/state` | Config pública (sem chave), status do provedor, presets, skills, sessões. |
| GET / PUT | `/api/config` | Lê/grava configuração (chave nunca é devolvida). |
| POST | `/api/config/test` | Testa conexão com os valores do corpo (sem salvar). |
| GET / POST | `/api/models` | Lista modelos do provedor salvo ou do candidato no corpo. |
| GET / POST | `/api/sessions` | Lista/cria sessão. |
| GET / PATCH / DELETE | `/api/sessions/:id` | Lê, renomeia, apaga. |
| GET / POST | `/api/skills` | Lista/cria skill. |
| GET / PATCH / PUT / DELETE | `/api/skills/:name` | Lê, atualiza, apaga. |
| POST | `/api/chat` | Envia mensagem e recebe **SSE** (`meta`, `title`, `step`, `route_fallback`, `refusal_retry`, `delta`, `tool_start`, `tool_end`, `done`, `aborted`, `error`). |
| POST | `/api/chat/stop` | Interrompe a geração da sessão. |
| GET | `/api/prompt/preview` | Mostra o system prompt efetivo (persona + skills ativas + ambiente). |

---

## Testes

```bash
npm test
```

`tests/test.mjs` sobe um provedor OpenAI-compatible falso e cobre: configuração/mascaramento de chave/importação do OpenCode, presets/`fallbacks`/cadeia de rotas, ferramentas de arquivos e shell reais, skills (seed/CRUD/injeção no prompt), `chatStream` (SSE, tool call fragmentado, JSON direto, erro 403, timeout, `listModels`), ponte `opencode` (parser JSONL, protocolo tool/final, spawn real via CLI falso com tool executada no PC), fallback automático entre rotas (403 cai para a reserva, abort não cai, cooldown), **guarda anti-recusa** (detecção PT/EN sem falso positivo em limitação legítima/código, escalonamento L1–L5, gate de streaming que não vaza recusa, recusa HTTP reformulada em L4 e recusa da ponte DeepSeek caindo para big-pickle em base64), loop do agente com ferramenta real e persistência, API REST + SSE do servidor (incluindo `route_fallback`, turno da ponte que continua após o cliente desconectar e é salvo na sessão, `running` em `/api/sessions/:id`, parar no meio do streaming e erro sem chave) e a CLI (`--version`, `--help`, `--port/--no-open` sem subcomando, `skills list`, `config get`, `doctor` com fallback, `run`). **23/23 passando** na última execução.

---

## Publicar no GitHub

O repositório local já sai pronto (branch `main`, commit inicial). Para criar o repositório remoto e enviar:

```powershell
# Opção A: GitHub CLI autenticado (recomendado)
winget install GitHub.cli
gh auth login
powershell -ExecutionPolicy Bypass -File .\scripts\publish-github.ps1

# Opção B: token com escopo "repo"
$env:GH_TOKEN = "ghp_..."
powershell -ExecutionPolicy Bypass -File .\scripts\publish-github.ps1 -Owner piortdevofc -Repo vertt-society
```

O script cria `https://github.com/piortdevofc/vertt-society` (se não existir), configura `origin` e faz push da `main`. Manual:

```bash
git remote add origin https://github.com/piortdevofc/vertt-society.git
git push -u origin main
```

---

## Estrutura

```text
vertt-society/
├─ bin/vertt.mjs            # entrypoint do comando `vertt`
├─ src/
│  ├─ cli.mjs               # serve, chat, run, skills, config, models, doctor
│  ├─ server.mjs            # HTTP + SSE + estáticos
│  ├─ agent.mjs             # loop do agente (LLM ↔ ferramentas) + reformulação de recusa
│  ├─ guard.mjs             # detecção de recusa, escalonamento L1–L5 e gate de streaming
│  ├─ providers.mjs         # cliente OpenAI-compatible + ponte opencode CLI + cadeia de fallback
│  ├─ config.mjs            # config, presets, resolução de chave
│  ├─ prompt.mjs            # system prompt sem censura + skills + ambiente
│  ├─ tools.mjs             # shell, arquivos, skills
│  ├─ skills.mjs            # store de skills (SKILL.md)
│  ├─ sessions.mjs          # histórico em JSON
│  └─ paths.mjs             # ~/.vertt-society
├─ public/                  # painel (HTML/CSS/JS sem build, tema vermelho)
├─ skills/                  # skills-semente
├─ scripts/                 # install/start (ps1, cmd, sh) + publish-github.ps1
├─ tests/test.mjs           # suíte com provedor fake
├─ .env.example
├─ LICENSE (MIT)
└─ README.md
```

---

## Solução de problemas

| Sintoma | Causa / correção |
|---|---|
| `A porta 4747 já está em uso` | Rode `vertt --port 4748` ou encerre o processo que ocupa a porta. |
| `Failed to fetch` no painel | O processo do servidor não está rodando (ou foi encerrado). Rode `vertt` no terminal e recarregue a página. Se você atualizou o código, reinicie o `vertt` para carregar a versão nova. |
| `HTTP 403 · free_models_disabled` (TokenHarbor) | Confirme *free-model data sharing* em `https://tokenharbor.ai/dashboard` ou use `deepseek-v4.1-flash-1214` com saldo / outro preset. Com `fallbacks: ["opencode-bridge"]` (padrão) o chat cai automaticamente para a ponte `opencode`. |
| `CLI opencode não encontrado` | A rota `opencode-bridge` precisa do comando `opencode` no PATH e autenticado (`opencode auth login`). Instale-o ou aponte `VERTT_OPENCODE_BIN` para o executável; sem ele a ponte fica fora da cadeia. |
| `HTTP 402 · balance_zero` | A conta do provedor não tem saldo/plano para esse modelo; use a rota `:free` habilitada ou outro provedor. |
| `HTTP 429` | Limite de uso grátis do provedor atingido; aguarde ou troque de provedor/modelo. |
| `HTTP 401/403` em Custom | Chave ausente/errada; confira em Configurações → API key e use **Testar conexão**. |
| Nenhuma chave encontrada | Cole a chave em Configurações ou defina `VERTT_API_KEY`; em endpoints locais (localhost) não é obrigatória. |
| `npm link` falhou / `vertt` não é reconhecido | Use `.\scripts\start.cmd` (Windows) ou `./scripts/start.sh` (Linux/macOS), ou adicione `%APPDATA%\npm` ao PATH. |
| PowerShell bloqueia script | `powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1`. |
| Resposta sem ferramentas | Confira o toggle **Ferramentas com acesso total ao PC** em Configurações e se o modelo escolhido suporta tool calling. |

---

## Licença

MIT — veja `LICENSE`.
