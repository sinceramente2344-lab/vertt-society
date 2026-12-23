#!/usr/bin/env sh
# Roda o Vertt SSociety direto do checkout, sem instalar.
#   ./run.sh                 -> sobe o servidor localhost e abre o navegador (vertt open)
#   ./run.sh chat            -> chat interativo no terminal
#   ./run.sh ask "pergunta"  -> uma pergunta/tarefa so
#   ./run.sh doctor --apply  -> testa as rotas do modelo na nuvem
set -eu
ROOT="$(cd "$(dirname "$0")" && pwd)"
PY=""
for c in python3 python; do
  if command -v "$c" >/dev/null 2>&1 && "$c" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)' 2>/dev/null; then
    PY="$(command -v "$c")"
    break
  fi
done
if [ -z "$PY" ]; then
  echo "Python 3.9+ nao encontrado. Instale o python3 e rode de novo." >&2
  exit 1
fi
export PYTHONPATH="$ROOT${PYTHONPATH:+:$PYTHONPATH}"
if [ "$#" -eq 0 ]; then
  set -- open
fi
exec "$PY" -X utf8 -m vertt "$@"
