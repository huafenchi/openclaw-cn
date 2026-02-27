# Cursor 集成指南：在 IDE 里用 Claude

> 让 Cursor 通过 ClawGate 使用 Claude/GPT，国内直连无需翻墙

## Cursor 是什么

[Cursor](https://cursor.sh) 是基于 VS Code 的 AI 编程 IDE，内置 AI 代码补全、对话、重构等功能。默认使用 OpenAI API，但可以自定义接入其他模型。

## 配置步骤

### 1. 获取 API Key

去 [xiaoclaw.com](https://xiaoclaw.com) 注册，获取以 `sk-cg-` 开头的 Key。

### 2. 打开 Cursor 设置

`Cmd + ,`（macOS）或 `Ctrl + ,`（Windows/Linux）→ 搜索 `openai`

### 3. 配置 API

| 设置项 | 值 |
|--------|-----|
| OpenAI API Key | `sk-cg-你的Key` |
| OpenAI API Base URL | `https://xiaoclaw.com/v1` |

### 4. 选择模型

在 Cursor 的模型选择器中，输入：
- `claude-sonnet-4-5-20250514` — 日常编程（推荐）
- `claude-opus-4-6-20260205` — 复杂任务
- `gpt-5.2` — 如果你习惯 GPT

### 5. 开始使用

- `Cmd + K` — AI 编辑代码
- `Cmd + L` — AI 对话
- 选中代码 → 右键 → AI 重构

## 费用对比

| | Cursor Pro | Cursor + ClawGate |
|---|-----------|-------------------|
| 月费 | $20/月 | 按量付费 |
| 模型 | GPT-4o 有限制 | Claude/GPT/Gemini 随意切 |
| 国内 | 需翻墙 | 直连 |
| 适合 | 轻度用户 | 重度用户 / 团队 |

## 常见问题

**Q: Cursor 提示 API Key 无效？**
确认 Base URL 最后有 `/v1`，Key 以 `sk-cg-` 开头。

**Q: 响应很慢？**
检查是否用了 Opus 模型（本身较慢），换 Sonnet 试试。
