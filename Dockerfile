# Vertt SSociety — imagem minima (o modelo pesado roda na nuvem; aqui so roda o agente/CLI/UI).
# Build:  docker build -t vertt-ssociety .
# Run:    docker run --rm -p 7878:7878 -e VERTT_API_KEY=sua-chave -e VERTT_BASE_URL=https://tokenharbor.ai/v1 -e VERTT_MODEL=deepseek-v4.1-flash:free -v vertt-data:/data vertt-ssociety
# Obs: dentro do container nao existe o CLI `opencode` — use uma rota OpenAI-compativel (base_url + api_key).
FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PYTHONUTF8=1 \
    VERTT_HOME=/data

WORKDIR /app
COPY . /app

VOLUME ["/data"]
EXPOSE 7878

HEALTHCHECK --interval=30s --timeout=4s --start-period=5s --retries=3 \
  CMD python -c "import sys,urllib.request; sys.exit(0 if urllib.request.urlopen('http://127.0.0.1:7878/api/health', timeout=2).status == 200 else 1)"

CMD ["python", "-X", "utf8", "-m", "vertt", "serve", "--host", "0.0.0.0", "--port", "7878", "--quiet"]
