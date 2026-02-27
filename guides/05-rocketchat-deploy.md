# Rocket.Chat 部署指南：团队自建聊天 + AI 助手

> 三分钟部署一个团队专属的聊天平台，内置 AI 助手，数据完全自主可控

## 为什么要自建？

| 对比 | 用 ChatGPT/Claude 官网 | 自建 Rocket.Chat + OpenClaw |
|------|----------------------|---------------------------|
| 数据安全 | 数据在国外 | 数据在你的服务器 |
| 团队协作 | 每人一个账号 | 统一管理，共享上下文 |
| 国内访问 | 需翻墙 | 直连 |
| 自定义 | 几乎不能 | 完全可控 |
| 成本 | 按人头收费 | 一个 API Key 全队用 |
| 审计 | 不可能 | 完整聊天记录 |

## 架构

```
用户（浏览器/App）
    ↓
Rocket.Chat（自建服务器）
    ↓
OpenClaw Bot（监听消息）
    ↓
ClawGate API（xiaoclaw.com）
    ↓
Claude / GPT / Gemini
```

## 前置条件

- 一台 Linux 服务器（2核 4GB 以上，推荐 Ubuntu 22.04/24.04）
- Docker + Docker Compose
- 一个域名（可选，没有用 IP 也行）
- ClawGate API Key（[xiaoclaw.com](https://xiaoclaw.com) 注册获取）

## 第一步：部署 Rocket.Chat

```bash
# 克隆本项目
git clone https://github.com/huafenchi/openclaw-cn.git
cd openclaw-cn/rocketchat

# 编辑环境变量
cp .env.example .env
nano .env  # 修改管理员密码等
```

`.env` 文件：
```env
# Rocket.Chat
ROOT_URL=http://你的IP:3000
ADMIN_USERNAME=admin
ADMIN_PASS=你的管理员密码
ADMIN_EMAIL=admin@example.com

# MongoDB
MONGO_URL=mongodb://mongodb:27017/rocketchat

# OpenClaw Bot
CLAWGATE_API_KEY=sk-cg-你的Key
CLAWGATE_BASE_URL=https://xiaoclaw.com
BOT_USERNAME=ai-assistant
BOT_PASSWORD=你的Bot密码
DEFAULT_MODEL=claude-sonnet-4-5-20250514
```

启动：
```bash
docker compose up -d
```

等待 1-2 分钟，访问 `http://你的IP:3000`。

## 第二步：配置管理员

1. 用 `.env` 里设置的管理员账号登录
2. 进入 Administration → General → 设置站点名称
3. 进入 Administration → Accounts → 开启注册（或关闭，手动创建用户）

## 第三步：创建 Bot 用户

1. Administration → Users → Add User
2. 用户名：`ai-assistant`（和 `.env` 里一致）
3. 角色：`bot`
4. 保存

## 第四步：启动 OpenClaw Bot

Bot 已经在 Docker Compose 里配好了，随 Rocket.Chat 一起启动。

验证 Bot 是否在线：
```bash
docker compose logs openclaw-bot
```

看到 `Bot connected to Rocket.Chat` 就成功了。

## 使用

在任意频道 @ 机器人：

```
@ai-assistant 帮我写一个 Node.js Express 的用户认证中间件
```

Bot 会用 Claude 生成回复并发送到频道。

### 私聊

直接给 `ai-assistant` 发私信，不需要 @。

### 切换模型

```
@ai-assistant /model claude-opus-4-6-20260205
```

### 支持的命令

| 命令 | 说明 |
|------|------|
| `/model <name>` | 切换模型 |
| `/models` | 查看可用模型 |
| `/clear` | 清除上下文 |
| `/help` | 查看帮助 |

## 进阶配置

### HTTPS（推荐）

```bash
# 安装 certbot
sudo apt install certbot python3-certbot-nginx

# 获取证书
sudo certbot --nginx -d chat.你的域名.com
```

Nginx 配置模板见 [nginx-rocketchat.conf](../rocketchat/nginx-rocketchat.conf)。

### 频道权限

建议创建以下频道结构：

```
#general        — 日常讨论
#ai-coding      — AI 编程助手（只有开发者）
#ai-review      — AI 代码审查（只有技术负责人）
#ai-docs        — AI 文档生成（全员）
```

每个频道可以配置不同的模型：
- `#ai-coding` → Claude Sonnet 4.5（性价比）
- `#ai-review` → Claude Opus 4.6（最强推理）
- `#ai-docs` → Gemini 2.5 Pro（长上下文）

### 用量控制

在 `.env` 中添加：
```env
MAX_TOKENS_PER_USER_DAILY=100000   # 每人每天 token 上限
MAX_REQUESTS_PER_USER_DAILY=100    # 每人每天请求上限
```

### 移动端

Rocket.Chat 有官方 App：
- [iOS](https://apps.apple.com/app/rocket-chat/id1148741252)
- [Android](https://play.google.com/store/apps/details?id=chat.rocket.android)

下载后输入你的服务器地址，登录即可，手机上也能用 AI。

## 成本估算

| 项目 | 月费用 |
|------|--------|
| 服务器（2C4G）| ¥40-100 |
| API 费用（10 人团队，中度使用）| ¥200-500 |
| 域名 | ¥50/年 |
| **总计** | **¥300-650/月** |

对比每人 $20/月的 ChatGPT Team = 10 人 ¥1,400/月，**省一半以上**。

## 常见问题

**Q: MongoDB 启动失败？**
检查内存是否足够（至少 2GB 可用）：`free -h`

**Q: Bot 连不上 Rocket.Chat？**
确认 Bot 用户已创建且密码正确：`docker compose logs openclaw-bot`

**Q: API 请求失败？**
检查 Key 是否有效：
```bash
curl https://xiaoclaw.com/v1/chat/completions \
  -H "Authorization: Bearer sk-cg-你的Key" \
  -H "Content-Type: application/json" \
  -d '{"model":"claude-haiku-4-5-20250514","messages":[{"role":"user","content":"hi"}],"max_tokens":10}'
```

## 下一步

- [Telegram Bot 配置](06-telegram-bot.md) — 如果不想自建，Telegram 也能用
- [省钱攻略](11-cost-optimization.md) — 模型选择策略
- [Skills 开发](13-skills-development.md) — 给 Bot 加自定义能力
