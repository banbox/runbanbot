# RunBanBot
[中文](./README_cn.md)

Run [banbot](https://github.com/banbox/banbot) in Docker and operate it through an AI agent (Claude Code, Codex, Cursor, ...). You describe what you want; the agent starts, configures, upgrades and uses banbot.

## Start

You need [Docker](https://docs.docker.com/desktop/) (or podman with compose v2) and an AI agent that can run commands. Open your agent in an empty folder and say:

> Clone `git@github.com:banbox/runbanbot.git` (or `https://github.com/banbox/runbanbot.git`), read its `AGENTS.md`, and start banbot for me. Then connect to it and show me what it can do.

The agent follows [AGENTS.md](./AGENTS.md): creates `.env` with a random password, starts the stack, connects over MCP and demonstrates read-only features. Then ask for things in plain words: "backtest ma:demo on BTC for the last six months", "write me a breakout strategy", "upgrade banbot".

Manual start, if you prefer: `bash scripts/init.sh && docker compose up -d`, then open [localhost:8000](http://localhost:8000/en-US/) (user `banbot`, password in `.env`).

## What is stored where

| Host path | Content |
|---|---|
| `./strats` | Your strategy project. Edit freely; `docker compose restart banbot` recompiles it. |
| `./data` | Config, backtest output, compiled binary, QuestDB data. |
| `.env` | Web password, port, proxy. Git-ignored. |

Both folders are bind-mounted, so re-creating or upgrading the container never loses strategies or data. The container refuses to start if a mount is missing. Back up by copying `strats/` and `data/` while the stack is stopped.

## Notes

- Web UI listens on `127.0.0.1:8000` only, with Basic Auth.
- QuestDB runs as its own service; the Web UI and the MCP bridge (`docker exec`, see `.mcp.json`) share it.
- Mainland China: set `BANBOT_PROXY` and `GOPROXY=https://goproxy.cn,direct` in `.env`.
- Live trading is not set up here by default; ask the agent, it will follow banbot's go-live checklist.
- Docs: <https://docs.banbot.site/en-US/guide/start>; source: [banbot](https://github.com/banbox/banbot), [banstrats](https://github.com/banbox/banstrats).
