#!/usr/bin/env bash
# Prepare runbanbot: create .env (with a random Web password), ./strats and ./data. Safe to rerun.
set -euo pipefail
cd "$(dirname "$0")/.."

command -v docker >/dev/null || { echo "docker not found: install Docker Desktop or Docker Engine (or podman + docker-compose-v2)" >&2; exit 1; }
docker compose version >/dev/null 2>&1 || { echo "'docker compose' (v2) is missing" >&2; exit 1; }

mkdir -p strats data
if [ -f .env ]; then
  echo ".env exists, left unchanged"
else
  if command -v openssl >/dev/null; then pw=$(openssl rand -hex 16); else pw=$(LC_ALL=C tr -dc 'a-f0-9' </dev/urandom | head -c 32); fi
  sed "s|^BANBOT_PASSWORD=.*|BANBOT_PASSWORD=${pw}|" .env.example > .env
  chmod 600 .env
  echo ".env created. Web login: user banbot, password is BANBOT_PASSWORD in .env"
fi
echo "next: docker compose up -d"
