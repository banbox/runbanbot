# runbanbot: agent runbook

This repository starts [banbot](https://github.com/banbox/banbot) (quant trading framework) in Docker. The user drives it by talking to you; they are not expected to edit config files or run commands. Do the work yourself and report in plain words. Never ask the user to copy a command unless it needs their own privileges.

## Layout (everything the user owns is on the host)

| Host path | Container path | Holds |
|---|---|---|
| `./strats` | `/ban/strats` | Strategy Go project (source of truth). Seeded from the image only when empty. |
| `./data` | `/ban/data` | `config.yml`/`config.local.yml`, backtest output, compiled binary `bin/bot`, build log `bin/build.log`, QuestDB files `qdbdata/` |
| `.env` | | Web password, port, proxy. Secret, git-ignored, never print it back to chat. |

Containers are disposable: `down`, `up`, image upgrades and `--force-recreate` lose nothing in the table above. The entrypoint refuses to start if either directory is not a host mount. Do not remove those volumes or run `docker compose down -v` (it also drops only the Go caches, which is harmless, but do not use it habitually).

## First start

1. `docker compose version`. If Docker is missing, tell the user to install Docker Desktop (or Docker Engine/podman + compose v2), then continue.
2. `bash scripts/init.sh` creates `.env` (random password) plus `strats/` and `data/`. On Windows without bash create `.env` from `.env.example` yourself with a random `BANBOT_PASSWORD`.
3. Ask only if needed: does the user need a proxy for Binance (mainland China usually does)? Set `BANBOT_PROXY` (e.g. `http://host.docker.internal:7897`; the proxy must allow LAN connections) and `GOPROXY=https://goproxy.cn,direct` in `.env`.
4. `docker compose up -d`, then `docker compose logs -f banbot` until the Web UI is listening. The first start may spend minutes on building and on waiting for QuestDB; a build error is printed in the log and the previous or image-default binary is used.
5. Web UI: `http://localhost:8000/en-US` (or `/zh-CN`), user `banbot`, password from `.env`. Tell the user the address and where the password is; do not paste the password.

## Connect yourself (MCP)

The developer MCP listens on container loopback only, so it is reached over stdio through `docker exec`. `.mcp.json` in this repo already registers it for Claude Code (approve the project server, restart the session). For Codex add to `~/.codex/config.toml`:

```toml
[mcp_servers.banbot]
command = "docker"
args = ["exec", "-i", "banbot", "/ban/data/bin/bot", "mcp", "--datadir", "/ban/data", "--project-dir", "/ban/strats", "--mcp-write"]
```

Other clients: same command and args as a stdio server. Drop `--mcp-write` for read/run only. Do not use the Web UI "Connect AI" pairing sentence here: it points at the container's loopback address, which the host cannot reach.

After connecting, call `list_skills` then `get_skill` for `banbot-onboarding`, `banbot-router`, `banbot-research`, `banbot-risk-confirm`; call `get_kb` for strategy knowledge and `list_strategies` / `get_data_coverage` for a first look. Follow `banbot-risk-confirm` for every change. Backtests need no exchange keys.

## Everyday tasks

- Edit a strategy: change files in `./strats` directly on the host, or use the MCP source tools. Then `docker compose restart banbot` (rebuilds `./strats` into `data/bin/bot`; read `data/bin/build.log` if it failed). A Web/MCP "build" also writes `data/bin/bot` and survives restarts.
- Run a command inside the container: `docker exec -w /ban/strats banbot /ban/data/bin/bot <args>` (backtest, kline download, `tool` commands; see `bandoc` at https://docs.banbot.site).
- Logs: `docker compose logs --tail 200 banbot`. Status: `docker compose ps`.
- Database: QuestDB runs in the `questdb` service, files in `./data/qdbdata`. Do not delete that directory. To use TimescaleDB instead, override `database` in `data/config.local.yml`.

## Upgrade

1. Stop only if needed; back up `./strats` and `./data` first (copy while the stack is stopped: `docker compose stop`, copy, `docker compose start`).
2. Framework version is whatever `strats/go.mod` pins, not the image tag. Upgrade it in place: `docker exec -w /ban/strats banbot sh -c 'go get github.com/banbox/banbot@latest && go mod tidy'`.
3. If strategy code stops compiling after a major jump, run the `banbot-migrate-strategy` skill (MCP tool `migrate_strategy_source` previews the migration).
4. `docker compose pull && docker compose up -d` refreshes the image (Go toolchain, seed project); then `docker compose restart banbot` to rebuild.

Moving from the old runbanbot (before v1): copy your `.env` values into the new `.env`, keep `./strats` and `./data` as they are (existing `data/qdbdata` is reused by the new `questdb` service), and run `bash scripts/init.sh` only if `.env` is missing.

## Troubleshooting

| Symptom | Cause / action |
|---|---|
| `BANBOT_PASSWORD is empty` | Run `bash scripts/init.sh`. |
| Container exits with "not a host bind mount" | A volume line was removed from `docker-compose.yml`; restore it. |
| `no matching manifest` | Keep `BANBOT_PLATFORM=linux/amd64`. |
| Port 8000 busy | Change `BANBOT_PORT` in `.env`, `docker compose up -d`. |
| Build fails / modules not downloading | Read `data/bin/build.log`; set `GOPROXY` in `.env`. |
| `storage` / database connection errors | `docker compose logs questdb`; the entrypoint waits up to 90 s for it. |
| Binance timeouts | Proxy (`BANBOT_PROXY`), see First start step 3. |

## Safety

- Default scope is research: data, backtests, strategies. Do not configure live trading, exchange API keys or real-account access unless the user asks; then follow `banbot-deploy-check` and `banbot-live-ops`, keep keys out of this repository and out of chat (use environment variables, never commit `.env` or `data/`).
- The Web UI binds to `127.0.0.1` on the host. Exposing it (`BANBOT_BIND=0.0.0.0`) needs the user's explicit consent and a strong password; the UI can edit files and compile code.
