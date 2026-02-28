# 🦞 OpenClaw 中文指南

> 国内开发者使用 OpenClaw 的完整工具箱：一键安装、中文教程、配置模板、Rocket.Chat 部署方案

[![License: MIT](https://img.shields.io/badge/License-MIT-purple.svg)](LICENSE)

## 这是什么？

[OpenClaw](https://github.com/openclaw/openclaw) 是 Anthropic 推出的官方 AI 编程助手 CLI，支持 Claude、GPT、Gemini 等主流模型。

但国内开发者面临三个问题：**访问受限**、**价格昂贵**、**配置繁琐**。

本项目提供：

- 🔧 **一键安装脚本** — 自动配置国内可用的 API 中转
- 📖 **中文教程** — 从入门到进阶，覆盖所有使用场景
- ⚙️ **配置模板** — Cursor、Continue、Aider 开箱即用
- 🗨️ **Rocket.Chat 方案** — 团队自建聊天 + AI 助手
- 🎯 **自定义 Skills** — 中文开发场景专属能力
- 📋 **Workspace 模板** — SOUL.md、AGENTS.md 最佳实践

## 快速开始

### 30 秒安装

**macOS / Linux：**
```bash
curl -fsSL https://xiaoclaw.com/i | bash
```

**Windows (PowerShell)：**
```powershell
irm https://xiaoclaw.com/install.ps1 -OutFile $env:TEMP\i.ps1; & $env:TEMP\i.ps1
```

安装脚本自动完成：
1. ✅ 检测并安装 Node.js 22
2. ✅ 安装 OpenClaw CLI
3. ✅ 配置 API（国内直连，官方五折）
4. ✅ 启动后台服务

装完直接用：
```bash
openclaw
```

### 手动配置

如果你已经装了 OpenClaw，只需要配置 provider：

```json
{
  "providers": {
    "clawgate": {
      "baseUrl": "https://xiaoclaw.com",
      "apiKey": "sk-cg-你的Key",
      "api": "anthropic-messages"
    }
  }
}
```

API Key 在 [xiaoclaw.com](https://xiaoclaw.com) 注册获取，注册送 ¥1 体验金。

## 支持的模型

| 模型 | 能力 | 价格（每百万 tokens） |
|------|------|---------------------|
| **Claude Opus 4.6** | 最强编程 + 推理 | ¥54 / ¥272 |
| **Claude Sonnet 4.5** | 性价比之王 | ¥11 / ¥54 |
| **Claude Haiku 4.5** | 快速轻量 | ¥3 / ¥15 |
| **GPT-5.2** | 全能型 | ¥18 / ¥54 |
| **Gemini 2.5 Pro** | 长上下文（1M）| ¥9 / ¥36 |
| **DeepSeek R1** | 开源推理 | ¥4 / ¥16 |
| **Grok-3** | xAI 最新 | ¥11 / ¥54 |

> 💰 所有价格为官方五折，支付宝/微信充值，¥5 起充

## 📖 教程目录

### 入门
| # | 教程 | 说明 |
|---|------|------|
| 01 | [5 分钟上手](guides/01-quick-start.md) | 从零到跑起来 |
| 02 | [Linux 安装详解](guides/02-install-linux.md) | Ubuntu/Debian/CentOS |
| 03 | [macOS 安装详解](guides/03-install-macos.md) | Intel + Apple Silicon |
| 04 | [Windows 安装详解](guides/04-install-windows.md) | PowerShell + WSL |

### 进阶
| # | 教程 | 说明 |
|---|------|------|
| 05 | [Rocket.Chat 部署](guides/05-rocketchat-deploy.md) | 🔥 团队自建聊天 + AI |
| 06 | [Telegram Bot 配置](guides/06-telegram-bot.md) | 手机上用 OpenClaw |
| 07 | [Cursor 集成](guides/07-cursor-integration.md) | IDE 里用 Claude |
| 08 | [Continue 集成](guides/08-continue-integration.md) | VS Code AI 助手 |
| 09 | [Aider 集成](guides/09-aider-integration.md) | 终端 AI 结对编程 |

### 高级
| # | 教程 | 说明 |
|---|------|------|
| 10 | [模型对比评测](guides/10-model-comparison.md) | 选哪个模型最合适 |
| 11 | [省钱攻略](guides/11-cost-optimization.md) | 模型选择策略 |
| 12 | [自建中转](guides/12-self-host-relay.md) | 自己搭中转服务 |
| 13 | [Skills 开发](guides/13-skills-development.md) | 写自定义 Skill |
| 14 | [常见问题](guides/14-troubleshooting.md) | FAQ + 排错 |

## 🗨️ Rocket.Chat 方案

国内团队想要一个**自建的、可控的** AI 聊天平台？

```bash
cd rocketchat/
docker compose up -d
```

三分钟部署：Rocket.Chat + MongoDB + OpenClaw Bot，团队内网直接用 AI。

➡️ [完整部署教程](guides/05-rocketchat-deploy.md)

## ⚙️ 工具集成

已有工具想接入 Claude？只需要改 base_url：

<details>
<summary>Cursor</summary>

设置 → Models → OpenAI API Base URL：`https://xiaoclaw.com/v1`

[详细教程](guides/07-cursor-integration.md)
</details>

<details>
<summary>Continue (VS Code)</summary>

```json
{
  "models": [{
    "provider": "openai",
    "model": "claude-sonnet-4-5-20250514",
    "apiBase": "https://xiaoclaw.com/v1",
    "apiKey": "sk-cg-你的Key"
  }]
}
```

[详细教程](guides/08-continue-integration.md)
</details>

<details>
<summary>Aider</summary>

```bash
export OPENAI_API_BASE=https://xiaoclaw.com/v1
export OPENAI_API_KEY=sk-cg-你的Key
aider --model claude-sonnet-4-5-20250514
```

[详细教程](guides/09-aider-integration.md)
</details>

## 📋 Workspace 模板

OpenClaw 的 workspace 配置很重要，但官方文档没怎么讲。我们提供了经过实战验证的模板：

- [SOUL.md 模板](templates/SOUL.md.example) — 定义 AI 的性格和边界
- [AGENTS.md 模板](templates/AGENTS.md.example) — 项目规则和记忆系统
- [HEARTBEAT.md 模板](templates/HEARTBEAT.md.example) — 自动化任务配置

## 🎯 自定义 Skills

| Skill | 说明 |
|-------|------|
| [chinese-dev](skills/chinese-dev/) | 中文开发助手，优化中文代码注释和文档 |
| [web3-helper](skills/web3-helper/) | Web3 开发，Solidity/Foundry/Hardhat |
| [code-reviewer](skills/code-reviewer/) | 代码审查，发现问题并给改进建议 |

## 为什么用 ClawGate？

| | 官方直连 | 其他中转 | ClawGate |
|---|---------|---------|----------|
| 国内访问 | ❌ | ✅ | ✅ |
| 价格 | 原价 | 7-8 折 | **五折** |
| OpenClaw 集成 | 手动 | 手动 | **一键** |
| 支付方式 | 海外信用卡 | 各不同 | **支付宝/微信** |
| 协议兼容 | — | 部分 | **OpenAI + Anthropic 双协议** |
| 最低充值 | $5 | 不等 | **¥5** |

## 贡献

欢迎 PR！特别欢迎：
- 🐛 Bug 修复和文档改进
- 📖 新的使用教程
- 🎯 新的 Skills
- 🌍 翻译

详见 [CONTRIBUTING.md](CONTRIBUTING.md)

## 链接

- 🌐 [ClawGate 官网](https://xiaoclaw.com)
- 📖 [API 文档](https://xiaoclaw.com/docs.html)
- 💰 [价格方案](https://xiaoclaw.com/pricing.html)
- 🤖 [在线聊天](https://xiaoclaw.com/chat.html)
- 📊 [模型列表](https://xiaoclaw.com/models.html)

## License

MIT © 2026
