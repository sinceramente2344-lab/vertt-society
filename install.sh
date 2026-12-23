#!/usr/bin/env sh
# Vertt SSociety - instalador para Linux/macOS (Python 3.9+, zero dependencias)
# Uso: curl -fsSL https://raw.githubusercontent.com/piortdevofc/vertt-ssociety/main/install.sh | bash
#
# Variaveis de ambiente opcionais:
#   VERTT_INSTALL_DIR  pasta de instalacao (default: ~/.vertt/app)
#   VERTT_BIN_DIR      pasta do comando vertt (default: ~/.local/bin)
#   VERTT_REPO         repo GitHub (default: piortdevofc/vertt-ssociety)
#   VERTT_BRANCH       branch (default: main)
#   VERTT_NO_SETUP=1   pula o "vertt setup" (teste de rotas do modelo)

set -eu

REPO="${VERTT_REPO:-piortdevofc/vertt-ssociety}"
BRANCH="${VERTT_BRANCH:-main}"
INSTALL_DIR="${VERTT_INSTALL_DIR:-$HOME/.vertt/app}"
BIN_DIR="${VERTT_BIN_DIR:-$HOME/.local/bin}"

RED=""; BOLD=""; DIM=""; NC=""
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  RED="$(printf '\033[1;31m')"
  BOLD="$(printf '\033[1m')"
  DIM="$(printf '\033[2m')"
  NC="$(printf '\033[0m')"
fi
step() { printf '  %s[%s]%s %s\n' "$DIM" "$1" "$NC" "$2"; }

printf '\n'
printf '  %sV E R T T   S S O C I E T Y%s\n' "$RED" "$NC"
printf '  %sagente sem censura no seu PC - o modelo pesado roda na nuvem%s\n\n' "$DIM" "$NC"

# ---------------------------------------------------------------- 1) Python 3.9+
PY=""
for c in python3 python; do
  if command -v "$c" >/dev/null 2>&1; then
    if "$c" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)' >/dev/null 2>&1; then
      PY="$(command -v "$c")"
      break
    fi
  fi
done
if [ -z "$PY" ]; then
  printf '  Python 3.9+ nao encontrado. Instale o python3 (ex.: sudo apt install python3 | brew install python3) e rode de novo.\n'
  exit 1
fi
step "1/4" "Python $("$PY" -c 'import platform; print(platform.python_version())') -> $PY"

# ---------------------------------------------------------------- 2) baixar e extrair
TMP="$(mktemp -d "${TMPDIR:-/tmp}/vertt-install.XXXXXX")"
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT INT TERM
URL="https://github.com/$REPO/archive/refs/heads/$BRANCH.tar.gz"
TAR="$TMP/vertt.tar.gz"
step "2/4" "baixando $URL"
if command -v curl >/dev/null 2>&1; then
  curl -fsSL "$URL" -o "$TAR"
elif command -v wget >/dev/null 2>&1; then
  wget -qO "$TAR" "$URL"
else
  printf '  curl ou wget sao necessarios para baixar o pacote.\n'
  exit 1
fi
mkdir -p "$TMP/x"
tar -xzf "$TAR" -C "$TMP/x"
SRC="$(find "$TMP/x" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
if [ -z "$SRC" ] || [ ! -f "$SRC/vertt/__main__.py" ]; then
  printf '  o pacote baixado nao contem o Vertt SSociety (repo/branch errados?).\n'
  exit 1
fi
mkdir -p "$INSTALL_DIR" "$BIN_DIR"
for item in vertt tests docs README.md LICENSE install.ps1 install.sh run.ps1 run.sh vertt.cmd pyproject.toml Dockerfile .env.example; do
  if [ -e "$SRC/$item" ]; then
    rm -rf "$INSTALL_DIR/$item"
    cp -R "$SRC/$item" "$INSTALL_DIR/$item"
  fi
done
find "$INSTALL_DIR" -type d -name '__pycache__' -prune -exec rm -rf {} + 2>/dev/null || true
step "3/4" "arquivos instalados em $INSTALL_DIR"

# ---------------------------------------------------------------- 3) comando vertt
WRAPPER="$BIN_DIR/vertt"
cat > "$WRAPPER" <<EOF
#!/usr/bin/env sh
PYTHONPATH="$INSTALL_DIR\${PYTHONPATH:+:\$PYTHONPATH}" exec "$PY" -X utf8 -m vertt "\$@"
EOF
chmod +x "$WRAPPER"
step "bin" "comando criado: $WRAPPER"

case ":${PATH}:" in
  *":$BIN_DIR:"*) ;;
  *)
    for rc in "$HOME/.bashrc" "$HOME/.zshrc" "$HOME/.profile"; do
      if [ -f "$rc" ] && ! grep -q "vertt-bin-path" "$rc" 2>/dev/null; then
        printf '\n# vertt-bin-path\nexport PATH="%s:$PATH"\n' "$BIN_DIR" >> "$rc"
      fi
    done
    export PATH="$BIN_DIR:$PATH"
    step "PATH" "adicionado $BIN_DIR ao PATH (novos terminais)"
    ;;
esac

# ---------------------------------------------------------------- 4) setup
if [ "${VERTT_NO_SETUP:-0}" != "1" ]; then
  step "4/4" "configurando + testando as rotas do modelo na nuvem..."
  printf '\n'
  PYTHONPATH="$INSTALL_DIR${PYTHONPATH:+:$PYTHONPATH}" "$PY" -X utf8 -m vertt setup || \
    printf '  aviso: o setup retornou erro. Rode "vertt setup" depois.\n'
fi

printf '\n'
printf '  %s%sVERTT SSOCIETY INSTALADO.%s\n\n' "$RED" "$BOLD" "$NC"
printf '  Abrir o localhost no navegador:    %svertt open%s\n' "$RED" "$NC"
printf '  Subir o servidor em primeiro plano: %svertt up%s\n' "$RED" "$NC"
printf '  Pergunta rapida no terminal:       %svertt "sua pergunta"%s\n' "$RED" "$NC"
printf '  Chat interativo no terminal:       %svertt chat%s\n' "$RED" "$NC"
printf '  Criar skill:                       %svertt skill new "Minha Skill"%s\n' "$RED" "$NC"
printf '  Testar as rotas do modelo:         %svertt doctor --apply%s\n\n' "$RED" "$NC"
printf '  %sSe "vertt" nao for encontrado agora, abra um terminal novo (PATH) ou rode:%s\n' "$DIM" "$NC"
printf '  %sexport PATH="%s:$PATH"%s\n' "$DIM" "$BIN_DIR" "$NC"
printf '  %sModelo pesado = nuvem. Config, skills e sessoes ficam em ~/.vertt%s\n\n' "$DIM" "$NC"
