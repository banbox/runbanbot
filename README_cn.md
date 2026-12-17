# RunBanBot
[English](./README.md)

用 Docker 运行 [banbot](https://github.com/banbox/banbot)，并通过 AI 智能体（Claude Code、Codex、Cursor 等）操作。你只需描述想做什么，启动、配置、升级和使用都由智能体完成。

## 启动

需要安装 [Docker](https://docs.docker.com/desktop/)（或 podman + compose v2），以及一个能执行命令的 AI 智能体。在一个空文件夹中打开智能体，对它说：

> 克隆 `git@github.com:banbox/runbanbot.git`（或 `https://github.com/banbox/runbanbot.git`），阅读其中的 `AGENTS.md`，帮我启动 banbot，然后连接上去，给我演示它能做什么。

智能体会按 [AGENTS.md](./AGENTS.md) 生成带随机密码的 `.env`、启动服务、通过 MCP 连接并做只读演示。之后直接用自然语言提需求：“回测 ma:demo 在 BTC 近半年的表现”“帮我写一个突破策略”“升级 banbot”。

也可手动启动：`bash scripts/init.sh && docker compose up -d`，浏览器打开 [localhost:8000](http://localhost:8000/zh-CN/)（用户名 `banbot`，密码见 `.env`）。

## 数据存放位置

| 宿主机路径 | 内容 |
|---|---|
| `./strats` | 你的策略工程，可随意修改；`docker compose restart banbot` 会重新编译。 |
| `./data` | 配置、回测输出、编译产物、QuestDB 数据。 |
| `.env` | Web 密码、端口、代理，已加入 git 忽略。 |

两个目录都挂载自宿主机，重建或升级容器不会丢失策略和数据；缺少挂载时容器会拒绝启动。备份：停止服务后复制 `strats/` 和 `data/`。

## 说明

- Web UI 只监听宿主机 `127.0.0.1:8000`，并启用 Basic Auth。
- QuestDB 是独立服务；Web UI 与 MCP 桥（`docker exec`，见 `.mcp.json`）共用它。
- 中国大陆：在 `.env` 中设置 `BANBOT_PROXY` 和 `GOPROXY=https://goproxy.cn,direct`。
- 默认不配置实盘；需要时让智能体按 banbot 的上线检查清单操作。
- 文档：<https://docs.banbot.site/zh-CN/guide/start>；源码：[banbot](https://github.com/banbox/banbot)、[banstrats](https://github.com/banbox/banstrats)。
