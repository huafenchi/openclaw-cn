/**
 * Rocket.Chat OpenClaw Bot
 * 
 * 通过 ClawGate API 为 Rocket.Chat 提供 AI 对话能力
 * 支持 @提及 和私聊两种方式
 */

const ROCKETCHAT_URL = process.env.ROCKETCHAT_URL || 'http://localhost:3000';
const BOT_USER = process.env.BOT_USERNAME || 'ai-assistant';
const BOT_PASS = process.env.BOT_PASSWORD || 'bot123';
const API_KEY = process.env.CLAWGATE_API_KEY;
const BASE_URL = process.env.CLAWGATE_BASE_URL || 'https://xiaoclaw.com';
const DEFAULT_MODEL = process.env.DEFAULT_MODEL || 'claude-sonnet-4-5-20250514';
const MAX_TOKENS = parseInt(process.env.MAX_TOKENS || '4096');

if (!API_KEY) {
  console.error('❌ CLAWGATE_API_KEY 未设置');
  process.exit(1);
}

// 用户会话存储（简单内存版，生产环境建议用 Redis）
const sessions = new Map();
const userModels = new Map();

// === Rocket.Chat REST API 封装 ===
let authToken = '';
let userId = '';

async function rc(method, path, body) {
  const res = await fetch(`${ROCKETCHAT_URL}/api/v1${path}`, {
    method,
    headers: {
      'Content-Type': 'application/json',
      'X-Auth-Token': authToken,
      'X-User-Id': userId,
    },
    body: body ? JSON.stringify(body) : undefined,
  });
  return res.json();
}

async function login() {
  const res = await fetch(`${ROCKETCHAT_URL}/api/v1/login`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ user: BOT_USER, password: BOT_PASS }),
  });
  const data = await res.json();
  if (!data.status === 'success') throw new Error('Login failed: ' + JSON.stringify(data));
  authToken = data.data.authToken;
  userId = data.data.userId;
  console.log(`✅ Bot 登录成功: ${BOT_USER} (${userId})`);
}

async function sendMessage(roomId, text) {
  return rc('POST', '/chat.sendMessage', {
    message: { rid: roomId, msg: text },
  });
}

// === ClawGate API ===
async function callAI(messages, model) {
  const res = await fetch(`${BASE_URL}/v1/chat/completions`, {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${API_KEY}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      model: model || DEFAULT_MODEL,
      messages,
      max_tokens: MAX_TOKENS,
    }),
  });
  
  if (!res.ok) {
    const err = await res.text();
    throw new Error(`API error ${res.status}: ${err}`);
  }
  
  const data = await res.json();
  return data.choices[0].message.content;
}

// === 命令处理 ===
function handleCommand(text, senderId) {
  const cmd = text.trim().toLowerCase();
  
  if (cmd === '/models') {
    return `可用模型：
• claude-opus-4-6-20260205 — 最强推理
• claude-sonnet-4-5-20250514 — 性价比之王
• claude-haiku-4-5-20250514 — 快速轻量
• gpt-5.2 — OpenAI 最新
• gemini-2.5-pro — 长上下文
• deepseek-reasoner — 开源推理

当前模型：${userModels.get(senderId) || DEFAULT_MODEL}
切换：/model <模型名>`;
  }
  
  if (cmd.startsWith('/model ')) {
    const model = cmd.slice(7).trim();
    userModels.set(senderId, model);
    return `✅ 模型已切换为 ${model}`;
  }
  
  if (cmd === '/clear') {
    sessions.delete(senderId);
    return '✅ 上下文已清除';
  }
  
  if (cmd === '/help') {
    return `OpenClaw Bot 帮助：
• 直接发消息或 @ai-assistant 提问
• /model <name> — 切换模型
• /models — 查看可用模型
• /clear — 清除对话上下文
• /help — 查看帮助

Powered by ClawGate (xiaoclaw.com)`;
  }
  
  return null; // 不是命令
}

// === 消息处理 ===
async function handleMessage(roomId, senderId, senderName, text) {
  // 忽略自己的消息
  if (senderId === userId) return;
  
  // 移除 @提及
  const cleanText = text.replace(new RegExp(`@${BOT_USER}\\s*`, 'g'), '').trim();
  if (!cleanText) return;
  
  // 检查命令
  const cmdResult = handleCommand(cleanText, senderId);
  if (cmdResult) {
    await sendMessage(roomId, cmdResult);
    return;
  }
  
  // 获取/更新会话
  if (!sessions.has(senderId)) {
    sessions.set(senderId, []);
  }
  const history = sessions.get(senderId);
  history.push({ role: 'user', content: cleanText });
  
  // 保留最近 20 条消息
  if (history.length > 20) {
    history.splice(0, history.length - 20);
  }
  
  try {
    // 发送"正在思考"
    await sendMessage(roomId, '🤔 思考中...');
    
    const model = userModels.get(senderId) || DEFAULT_MODEL;
    const reply = await callAI(history, model);
    
    history.push({ role: 'assistant', content: reply });
    await sendMessage(roomId, reply);
  } catch (err) {
    console.error('AI 调用失败:', err.message);
    await sendMessage(roomId, `❌ 出错了: ${err.message}`);
  }
}

// === Realtime API (WebSocket) ===
async function connectRealtime() {
  const wsUrl = ROCKETCHAT_URL.replace('http', 'ws') + '/websocket';
  const ws = new (await import('ws')).WebSocket(wsUrl);
  
  let pingInterval;
  
  ws.on('open', () => {
    // DDP connect
    ws.send(JSON.stringify({ msg: 'connect', version: '1', support: ['1'] }));
  });
  
  ws.on('message', async (data) => {
    const msg = JSON.parse(data.toString());
    
    if (msg.msg === 'connected') {
      console.log('✅ WebSocket 连接成功');
      
      // Login
      ws.send(JSON.stringify({
        msg: 'method',
        method: 'login',
        id: 'login-1',
        params: [{ user: { username: BOT_USER }, password: BOT_PASS }],
      }));
    }
    
    if (msg.msg === 'result' && msg.id === 'login-1') {
      console.log('✅ WebSocket 认证成功');
      
      // 订阅所有消息
      ws.send(JSON.stringify({
        msg: 'sub',
        id: 'stream-room-messages',
        name: 'stream-room-messages',
        params: ['__my_messages__', { useCollection: false, args: [] }],
      }));
      
      // 心跳
      pingInterval = setInterval(() => {
        ws.send(JSON.stringify({ msg: 'ping' }));
      }, 25000);
    }
    
    if (msg.msg === 'ping') {
      ws.send(JSON.stringify({ msg: 'pong' }));
    }
    
    // 处理新消息
    if (msg.msg === 'changed' && msg.collection === 'stream-room-messages') {
      const fields = msg.fields;
      if (!fields || !fields.args || !fields.args[0]) return;
      
      const message = fields.args[0];
      const { rid, u, msg: text } = message;
      
      if (!text || !u) return;
      
      // 只处理 @提及 或私聊
      const isMention = text.includes(`@${BOT_USER}`);
      const isDM = rid && rid.includes(u._id); // 简单判断私聊
      
      if (isMention || isDM) {
        await handleMessage(rid, u._id, u.username, text);
      }
    }
  });
  
  ws.on('close', () => {
    console.log('⚠️ WebSocket 断开，5 秒后重连...');
    clearInterval(pingInterval);
    setTimeout(connectRealtime, 5000);
  });
  
  ws.on('error', (err) => {
    console.error('WebSocket 错误:', err.message);
  });
}

// === 启动 ===
async function main() {
  console.log('🦞 OpenClaw Rocket.Chat Bot 启动中...');
  console.log(`   Rocket.Chat: ${ROCKETCHAT_URL}`);
  console.log(`   ClawGate: ${BASE_URL}`);
  console.log(`   默认模型: ${DEFAULT_MODEL}`);
  
  await login();
  await connectRealtime();
  
  console.log('🦞 Bot 已就绪，等待消息...');
}

main().catch((err) => {
  console.error('启动失败:', err);
  process.exit(1);
});
