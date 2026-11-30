#!/bin/sh
set -u

echo "[OpenClaw] Démarrage d'Ollama..."
ollama serve &
OLLAMA_PID=$!

OPENCLAW_PID=""

cleanup() {
    echo "[OpenClaw] Arrêt des services..."
    if [ -n "$OPENCLAW_PID" ]; then
        kill -TERM "$OPENCLAW_PID" 2>/dev/null || true
    fi
    kill -TERM "$OLLAMA_PID" 2>/dev/null || true

    if [ -n "$OPENCLAW_PID" ]; then
        wait "$OPENCLAW_PID" 2>/dev/null || true
    fi
    wait "$OLLAMA_PID" 2>/dev/null || true
}

trap cleanup EXIT
trap 'exit 0' INT TERM

# Attend qu'Ollama réponde, au maximum 60 secondes.
i=0
until node -e "fetch('http://127.0.0.1:11434/api/tags').then(r => process.exit(r.ok ? 0 : 1)).catch(() => process.exit(1))"; do
    if ! kill -0 "$OLLAMA_PID" 2>/dev/null; then
        echo "[OpenClaw] ERREUR : Ollama s'est arrêté."
        exit 1
    fi

    i=$((i + 1))
    if [ "$i" -ge 60 ]; then
        echo "[OpenClaw] ERREUR : Ollama ne répond pas après 60 secondes."
        exit 1
    fi
    sleep 1
done

echo "[OpenClaw] Ollama est prêt."
echo "[OpenClaw] Démarrage de la passerelle..."

node /app/docker-entrypoint.mjs "$@" &
OPENCLAW_PID=$!

if wait "$OPENCLAW_PID"; then
    STATUS=0
else
    STATUS=$?
fi

exit "$STATUS"