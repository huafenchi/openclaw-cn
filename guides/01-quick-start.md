# 5 分钟上手 OpenClaw

> 从零开始，5 分钟搞定 AI 编程助手

## 前置条件

- 一台电脑（macOS / Linux / Windows）
- 网络连接（不需要翻墙）

就这些。Node.js 和 OpenClaw 都会自动装。

## 第一步：获取 API Key

1. 打开 [xiaoclaw.com](https://xiaoclaw.com)
2. 点击「注册」，输入邮箱
3. 注册成功后自动获得 ¥1 体验金
4. 在「仪表盘」页面点击「创建 API Key」
5. 复制你的 Key（以 `sk-cg-` 开头）

## 第二步：一键安装

### macOS / Linux

打开终端，粘贴：

```bash
curl -fsSL https://xiaoclaw.com/i | bash
```

按提示输入你的 API Key，搞定。

### Windows

打开 PowerShell（管理员模式），粘贴：

```powershell
irm https://xiaoclaw.com/install.ps1 | iex
```

### 不想交互？

```bash
curl -fsSL https://xiaoclaw.com/i | bash -s -- --key sk-cg-你的Key --yes
```

全自动，一句话都不用回答。

## 第三步：开始使用

```bash
openclaw
```

就这样。你现在可以：

```
> 帮我写一个 Python 快速排序，要有注释

> 看看这段代码有什么问题：[粘贴代码]

> 用 TypeScript 实现一个 JWT 验证中间件
```

## 常用命令

| 命令 | 说明 |
|------|------|
| `openclaw` | 启动交互对话 |
| `/model` | 切换模型 |
| `/help` | 查看帮助 |
| `openclaw gateway start` | 启动后台服务 |
| `openclaw gateway stop` | 停止后台服务 |
| `openclaw gateway status` | 查看状态 |

## 选哪个模型？

| 场景 | 推荐模型 | 原因 |
|------|---------|------|
| 日常编程 | Claude Sonnet 4.5 | 性价比最高 |
| 复杂架构 | Claude Opus 4.6 | 最强但最贵 |
| 快速问答 | Claude Haiku 4.5 | 最快最便宜 |
| 长文档 | Gemini 2.5 Pro | 1M 上下文 |

## 遇到问题？

- 安装后 `openclaw` 命令找不到 → 重开终端或 `hash -r`
- Gateway 启动失败 → `lsof -i :18789` 检查端口占用
- Key 验证失败 → 确认 Key 以 `sk-cg-` 开头

更多问题见 [常见问题排查](14-troubleshooting.md)

## 下一步

- [配置 Cursor 使用 Claude](07-cursor-integration.md)
- [配置 Telegram Bot](06-telegram-bot.md)
- [部署 Rocket.Chat + AI](05-rocketchat-deploy.md)
- [省钱攻略](11-cost-optimization.md)
