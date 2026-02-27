#!/usr/bin/env bash
# ============================================================================
# ClawGate 一键安装脚本 (macOS / Linux)  v2.5
# curl -fsSL https://xiaoclaw.com/i | bash
# curl -fsSL https://xiaoclaw.com/i | bash -s -- --key sk-cg-xxx --bot 123:ABC
# ============================================================================
set -euo pipefail

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
BLUE='\033[0;34m'; CYAN='\033[0;36m'; BOLD='\033[1m'; DIM='\033[2m'; NC='\033[0m'
info()  { echo -e "${BLUE}⏳${NC} $*"; }
ok()    { echo -e "${GREEN}✅${NC} $*"; }
warn()  { echo -e "${YELLOW}⚠️${NC}  $*"; }
fail()  { echo -e "${RED}❌${NC} $*"; }
step()  { echo -e "\n${CYAN}${BOLD}[$1/$TOTAL_STEPS]${NC} ${BOLD}$2${NC}"; }
die()   { fail "$*"; exit 1; }

# Spinner for long operations
spinner() {
    local pid=$1 msg="${2:-}"
    local chars='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
    while kill -0 "$pid" 2>/dev/null; do
        for (( i=0; i<${#chars}; i++ )); do
            printf "\r  ${BLUE}%s${NC} %s" "${chars:$i:1}" "$msg"
            sleep 0.1
            kill -0 "$pid" 2>/dev/null || break
        done
    done
    printf "\r%*s\r" "$((${#msg}+6))" ""
}

show_logo() {
    echo -e "${CYAN}"
    cat << 'LOGO'
   ____ _                 ____       _
  / ___| | __ ___      __/ ___| __ _| |_ ___
 | |   | |/ _` \ \ /\ / / |  _ / _` | __/ _ \
 | |___| | (_| |\ V  V /| |_| | (_| | ||  __/
  \____|_|\__,_| \_/\_/  \____|\__,_|\__\___|

  🚀 ClawGate 一键安装 v2.5
LOGO
    echo -e "${NC}"
}

# ── 参数解析 ──
API_KEY=""; BOT_TOKEN=""; NONINTERACTIVE=false
while [[ $# -gt 0 ]]; do
    case "$1" in
        --key)  API_KEY="$2"; shift 2 ;;
        --bot)  BOT_TOKEN="$2"; shift 2 ;;
        --yes|-y) NONINTERACTIVE=true; shift ;;
        *) shift ;;
    esac
done

has() { command -v "$1" &>/dev/null; }
SUDO=""
need_sudo() {
    [[ $EUID -eq 0 ]] && return
    has sudo && SUDO="sudo" && return
    die "需要 root 权限。请用 sudo 运行。"
}
retry() {
    local n=$1 d=$2; shift 2
    for ((i=1; i<=n; i++)); do "$@" && return 0; ((i<n)) && { warn "第 $i 次失败，${d}s 后重试..."; sleep "$d"; }; done; return 1
}

# ── 交互式读取（兼容 pipe 模式）──
ask() {
    local prompt="$1" var="$2" default="${3:-}"
    if [[ -t 0 ]]; then
        # 正常终端
        echo -ne "  $prompt"
        read -r REPLY; eval "$var=$REPLY"
    elif [[ -e /dev/tty ]]; then
        # pipe 模式，从 tty 读
        echo -ne "  $prompt"
        read -r REPLY; eval "$var=$REPLY" < /dev/tty
    else
        # 无交互环境
        eval "$var='$default'"
    fi
}

detect_os() {
    OS=$(uname -s | tr '[:upper:]' '[:lower:]'); ARCH=$(uname -m)
    case "$OS" in darwin) OS_NAME="macOS";; linux) OS_NAME="Linux";; *) die "不支持: $OS";; esac
    case "$ARCH" in x86_64|amd64) ARCH_NAME="x64";; aarch64|arm64) ARCH_NAME="arm64";; *) ARCH_NAME="$ARCH";; esac
}
get_node_major() { has node && node -v 2>/dev/null | sed 's/v\([0-9]*\).*/\1/' || echo 0; }

install_node() {
    local ver; ver=$(get_node_major)
    if [[ $ver -ge 22 ]]; then ok "Node.js $(node -v) 已就绪"; return; fi
    [[ $ver -gt 0 ]] && warn "Node.js v$ver 版本过低（需要 >= 22）" || info "未检测到 Node.js，开始安装..."
    need_sudo
    if [[ "$OS" == "darwin" ]]; then
        if has brew; then
            info "通过 Homebrew 安装..."
            brew install node@22 &>/dev/null &
            spinner $! "安装 Node.js..."
            brew link --overwrite node@22 2>/dev/null
        else
            info "安装 Homebrew..."
            /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
            [[ -f /opt/homebrew/bin/brew ]] && eval "$(/opt/homebrew/bin/brew shellenv)"
            brew install node@22 &>/dev/null &
            spinner $! "安装 Node.js..."
            brew link --overwrite node@22 2>/dev/null
        fi
    else
        NODE_INSTALLED=false
        # 方式1: nodesource
        if has apt-get && ! $NODE_INSTALLED; then
            info "尝试 NodeSource 安装..."
            if curl -fsSL --connect-timeout 10 https://deb.nodesource.com/setup_22.x | $SUDO bash - 2>/dev/null; then
                $SUDO apt-get install -y nodejs 2>/dev/null && NODE_INSTALLED=true
            fi
        elif has dnf && ! $NODE_INSTALLED; then
            if curl -fsSL --connect-timeout 10 https://rpm.nodesource.com/setup_22.x | $SUDO bash - 2>/dev/null; then
                $SUDO dnf install -y nodejs 2>/dev/null && NODE_INSTALLED=true
            fi
        elif has yum && ! $NODE_INSTALLED; then
            if curl -fsSL --connect-timeout 10 https://rpm.nodesource.com/setup_22.x | $SUDO bash - 2>/dev/null; then
                $SUDO yum install -y nodejs 2>/dev/null && NODE_INSTALLED=true
            fi
        elif has apk; then
            $SUDO apk add --no-cache nodejs npm 2>/dev/null && NODE_INSTALLED=true
        elif has pacman; then
            $SUDO pacman -Sy --noconfirm nodejs npm 2>/dev/null && NODE_INSTALLED=true
        fi

        # 方式2: 直接下载二进制包
        if ! $NODE_INSTALLED || [[ $(get_node_major) -lt 22 ]]; then
            info "从 Node.js 官网下载二进制包..."
            local node_arch="x64"
            [[ "$ARCH" == "aarch64" || "$ARCH" == "arm64" ]] && node_arch="arm64"
            local node_url="https://nodejs.org/dist/v22.14.0/node-v22.14.0-linux-${node_arch}.tar.xz"
            local node_tar="/tmp/node-v22.tar.xz"
            if curl -fsSL --connect-timeout 15 -o "$node_tar" "$node_url" 2>/dev/null; then
                $SUDO tar -xJf "$node_tar" -C /usr/local --strip-components=1 2>/dev/null
                rm -f "$node_tar"
                NODE_INSTALLED=true
            else
                # 方式3: 淘宝镜像
                info "尝试淘宝 Node 镜像..."
                node_url="https://npmmirror.com/mirrors/node/v22.14.0/node-v22.14.0-linux-${node_arch}.tar.xz"
                if curl -fsSL --connect-timeout 15 -o "$node_tar" "$node_url" 2>/dev/null; then
                    $SUDO tar -xJf "$node_tar" -C /usr/local --strip-components=1 2>/dev/null
                    rm -f "$node_tar"
                    NODE_INSTALLED=true
                fi
            fi
        fi
        $NODE_INSTALLED || die "无法自动安装 Node.js >= 22。请手动安装: https://nodejs.org"
    fi
    hash -r 2>/dev/null; ver=$(get_node_major)
    [[ $ver -ge 22 ]] || die "Node.js 安装后版本不满足 (当前: v$ver)。请手动安装 >= 22: https://nodejs.org"
    ok "Node.js $(node -v) 安装成功"
}

# ── 验证 API Key ──
validate_key() {
    local key="$1"
    info "验证 API Key..."
    local code
    code=$(curl -s -o /dev/null -w "%{http_code}" \
        -X POST \
        -H "Authorization: Bearer $key" \
        -H "Content-Type: application/json" \
        -d '{"model":"claude-haiku-4-5-20251001","messages":[{"role":"user","content":"hi"}],"max_tokens":1}' \
        "https://xiaoclaw.com/v1/chat/completions" \
        --connect-timeout 5 --max-time 15 2>/dev/null) || code="000"
    case "$code" in
        200|400|402) ok "API Key 验证通过"; return 0 ;;
        401)         fail "API Key 无效，请检查后重试"; return 1 ;;
        000)         warn "无法连接 ClawGate 服务器，跳过验证"; return 0 ;;
        *)           warn "验证返回 HTTP $code，继续安装"; return 0 ;;
    esac
}

# ── 配置写入 ──
write_config() {
    local key="$1" bot="${2:-}" mode="${3:-fresh}"
    local d="$HOME/.openclaw"
    local f="$d/openclaw.json"
    mkdir -p "$d" "$d/workspace"

    [[ -f "$f" ]] && { cp "$f" "$f.bak.$(date +%Y%m%d%H%M%S)"; info "已备份旧配置"; }

    if [[ "$mode" == "append" && -f "$f" ]]; then
        # 追加模式：用 python 合并
        python3 -c "
import json, sys
try:
    with open('$f') as fh: d = json.load(fh)
except: d = {}
providers = d.setdefault('models', {}).setdefault('providers', {})
providers['clawgate-claude'] = {'baseUrl':'https://xiaoclaw.com','apiKey':'$key','api':'anthropic-messages','models':[
    {'id':'claude-opus-4-6-20260205','name':'Claude Opus 4.6','reasoning':False,'input':['text','image'],'cost':{'input':0,'output':0,'cacheRead':0,'cacheWrite':0},'contextWindow':200000,'maxTokens':64000},
    {'id':'claude-sonnet-4-5-20250929','name':'Claude Sonnet 4.5','reasoning':False,'input':['text','image'],'cost':{'input':0,'output':0,'cacheRead':0,'cacheWrite':0},'contextWindow':200000,'maxTokens':64000},
    {'id':'claude-haiku-4-5-20251001','name':'Claude Haiku 4.5','reasoning':False,'input':['text','image'],'cost':{'input':0,'output':0,'cacheRead':0,'cacheWrite':0},'contextWindow':200000,'maxTokens':64000}
]}
providers['clawgate-gpt'] = {'baseUrl':'https://xiaoclaw.com/chatgpt/v1','apiKey':'$key','api':'openai-responses','models':[
    {'id':'gpt-5.2','name':'GPT-5.2','reasoning':False,'input':['text','image'],'cost':{'input':0,'output':0,'cacheRead':0,'cacheWrite':0},'contextWindow':400000,'maxTokens':128000},
    {'id':'gpt-5.2-codex','name':'GPT-5.2 Codex','reasoning':False,'input':['text','image'],'cost':{'input':0,'output':0,'cacheRead':0,'cacheWrite':0},'contextWindow':400000,'maxTokens':128000}
]}
providers['clawgate-gemini'] = {'baseUrl':'https://xiaoclaw.com/gemini_cli/v1beta','apiKey':'$key','api':'google-generative-ai','models':[
    {'id':'gemini-2.5-pro','name':'Gemini 2.5 Pro','reasoning':False,'input':['text','image'],'cost':{'input':0,'output':0,'cacheRead':0,'cacheWrite':0},'contextWindow':1048576,'maxTokens':65536},
    {'id':'gemini-2.5-flash','name':'Gemini 2.5 Flash','reasoning':False,'input':['text','image'],'cost':{'input':0,'output':0,'cacheRead':0,'cacheWrite':0},'contextWindow':1048576,'maxTokens':65536}
]}
defaults = d.setdefault('agents', {}).setdefault('defaults', {})
models = defaults.setdefault('models', {})
for m in ['clawgate-claude/claude-opus-4-6-20260205','clawgate-claude/claude-sonnet-4-5-20250929','clawgate-claude/claude-haiku-4-5-20251001','clawgate-gpt/gpt-5.2','clawgate-gpt/gpt-5.2-codex','clawgate-gemini/gemini-2.5-pro','clawgate-gemini/gemini-2.5-flash']:
    models.setdefault(m, {})
bot = '$bot'
if bot:
    ch = d.setdefault('channels', {}).setdefault('telegram', {})
    ch.update({'enabled':True,'botToken':bot})
    ch.setdefault('dmPolicy','pairing'); ch.setdefault('groupPolicy','allowlist'); ch.setdefault('streamMode','partial')
    d.setdefault('plugins',{}).setdefault('entries',{})['telegram'] = {'enabled':True}
with open('$f','w') as fh: json.dump(d, fh, indent=2)
" 2>/dev/null && { ok "配置已更新（保留原有设置）"; return; }
        warn "Python 合并失败，使用全新配置"
    fi

    # 全新配置
    local tg_channels="" tg_plugins=""
    if [[ -n "$bot" ]]; then
        tg_channels='"channels":{"telegram":{"enabled":true,"botToken":"'"$bot"'","dmPolicy":"pairing","groupPolicy":"allowlist","streamMode":"partial"}},'
        tg_plugins='"telegram":{"enabled":true}'
    fi

    cat > "$f" << CFGEOF
{
  "models":{"providers":{
    "clawgate-claude":{"baseUrl":"https://xiaoclaw.com","apiKey":"$key","api":"anthropic-messages","models":[
      {"id":"claude-opus-4-6-20260205","name":"Claude Opus 4.6","reasoning":false,"input":["text","image"],"cost":{"input":0,"output":0,"cacheRead":0,"cacheWrite":0},"contextWindow":200000,"maxTokens":64000},
      {"id":"claude-sonnet-4-5-20250929","name":"Claude Sonnet 4.5","reasoning":false,"input":["text","image"],"cost":{"input":0,"output":0,"cacheRead":0,"cacheWrite":0},"contextWindow":200000,"maxTokens":64000},
      {"id":"claude-haiku-4-5-20251001","name":"Claude Haiku 4.5","reasoning":false,"input":["text","image"],"cost":{"input":0,"output":0,"cacheRead":0,"cacheWrite":0},"contextWindow":200000,"maxTokens":64000}
    ]},
    "clawgate-gpt":{"baseUrl":"https://xiaoclaw.com/chatgpt/v1","apiKey":"$key","api":"openai-responses","models":[
      {"id":"gpt-5.2","name":"GPT-5.2","reasoning":false,"input":["text","image"],"cost":{"input":0,"output":0,"cacheRead":0,"cacheWrite":0},"contextWindow":400000,"maxTokens":128000},
      {"id":"gpt-5.2-codex","name":"GPT-5.2 Codex","reasoning":false,"input":["text","image"],"cost":{"input":0,"output":0,"cacheRead":0,"cacheWrite":0},"contextWindow":400000,"maxTokens":128000}
    ]},
    "clawgate-gemini":{"baseUrl":"https://xiaoclaw.com/gemini_cli/v1beta","apiKey":"$key","api":"google-generative-ai","models":[
      {"id":"gemini-2.5-pro","name":"Gemini 2.5 Pro","reasoning":false,"input":["text","image"],"cost":{"input":0,"output":0,"cacheRead":0,"cacheWrite":0},"contextWindow":1048576,"maxTokens":65536},
      {"id":"gemini-2.5-flash","name":"Gemini 2.5 Flash","reasoning":false,"input":["text","image"],"cost":{"input":0,"output":0,"cacheRead":0,"cacheWrite":0},"contextWindow":1048576,"maxTokens":65536}
    ]}
  }},
  "agents":{"defaults":{
    "model":{"primary":"clawgate-claude/claude-sonnet-4-5-20250929"},
    "models":{
      "clawgate-claude/claude-opus-4-6-20260205":{},
      "clawgate-claude/claude-sonnet-4-5-20250929":{},
      "clawgate-claude/claude-haiku-4-5-20251001":{},
      "clawgate-gpt/gpt-5.2":{},
      "clawgate-gpt/gpt-5.2-codex":{},
      "clawgate-gemini/gemini-2.5-pro":{},
      "clawgate-gemini/gemini-2.5-flash":{}
    },
    "workspace":"$d/workspace",
    "compaction":{"mode":"default"},
    "maxConcurrent":4,
    "subagents":{"maxConcurrent":8}
  }},
  $tg_channels
  "plugins":{"entries":{$tg_plugins}},
  "gateway":{"port":18789,"mode":"local","bind":"loopback"},
  "commands":{"native":"auto","nativeSkills":"auto","restart":true},
  "skills":{"install":{"nodeManager":"npm"}}
}
CFGEOF
    ok "配置文件已生成: $f"
}

# ── 主流程 ──
main() {
    show_logo
    detect_os

    # ── 收集 API Key ──
    if [[ -z "$API_KEY" ]]; then
        if [[ "$NONINTERACTIVE" == true ]]; then
            die "非交互模式需要提供 --key 参数"
        fi
        echo ""
        echo -e "  ${CYAN}┌─────────────────────────────────────┐${NC}"
        echo -e "  ${CYAN}│  请输入你的 ClawGate API Key        │${NC}"
        echo -e "  ${CYAN}│  (在 https://xiaoclaw.com 获取)     │${NC}"
        echo -e "  ${CYAN}└─────────────────────────────────────┘${NC}"
        ask "API Key: " API_KEY
        [[ -z "$API_KEY" ]] && die "API Key 不能为空"
    fi

    # ── 验证 API Key ──
    validate_key "$API_KEY" || die "请使用正确的 API Key"

    # ── 聊天方式（非交互模式跳过）──
    if [[ "$NONINTERACTIVE" == false && -z "$BOT_TOKEN" ]]; then
        echo ""
        echo -e "  ${BOLD}选择聊天方式:${NC}"
        echo -e "    ${CYAN}[1]${NC} Telegram Bot  (海外用户推荐)"
        echo -e "    ${CYAN}[2]${NC} Rocket.Chat   (国内用户推荐，充值后自动开通)"
        echo -e "    ${CYAN}[3]${NC} 都不配，稍后再说"
        ask "请选择 (1/2/3，默认3): " CHAT_CHOICE "3"

        if [[ "${CHAT_CHOICE:-3}" == "1" ]]; then
            echo ""
            echo -e "  在 Telegram 搜索 @BotFather，发送 /newbot 创建 Bot"
            ask "Bot Token: " BOT_TOKEN
        elif [[ "${CHAT_CHOICE:-3}" == "2" ]]; then
            echo ""
            ok "Rocket.Chat 无需额外配置"
            echo -e "    充值后系统自动为你创建账号，密码发送到注册邮箱"
            echo -e "    登录地址: ${CYAN}https://chat.xiaoclaw.com${NC}"
        fi
    fi

    # ── 检测已有安装 ──
    local INSTALL_MODE="fresh"
    local HAS_OPENCLAW=false
    local HAS_CONFIG=false
    local CONFIG_FILE="$HOME/.openclaw/openclaw.json"

    has openclaw && HAS_OPENCLAW=true
    [[ -f "$CONFIG_FILE" ]] && HAS_CONFIG=true

    if [[ "$HAS_CONFIG" == true && "$NONINTERACTIVE" == false ]]; then
        echo ""
        echo -e "  ${YELLOW}${BOLD}检测到已有 OpenClaw 安装${NC}"
        echo -e "    ${CYAN}[1]${NC} 全新配置（清除旧的 API 配置，重新设置）"
        echo -e "    ${CYAN}[2]${NC} 追加配置（保留已有配置，新增 ClawGate API）"
        echo -e "    ${CYAN}[3]${NC} 取消安装"
        ask "请选择 (1/2/3，默认1): " INSTALL_CHOICE "1"
        case "${INSTALL_CHOICE:-1}" in
            1) INSTALL_MODE="fresh" ;;
            2) INSTALL_MODE="append" ;;
            3) echo ""; ok "已取消"; exit 0 ;;
        esac
    fi

    # 计算步骤
    TOTAL_STEPS=5
    [[ "$HAS_OPENCLAW" == true ]] && TOTAL_STEPS=4
    local S=0
    echo ""

    # ── 步骤 1: 系统检测 ──
    S=$((S+1)); step $S "检测系统环境"
    ok "系统: $OS_NAME ($ARCH_NAME)"

    # ── 步骤 2: Node.js ──
    S=$((S+1)); step $S "安装 Node.js"
    install_node
    ok "npm $(npm -v) 可用"

    # ── 步骤 3: OpenClaw ──
    if [[ "$HAS_OPENCLAW" == false ]]; then
        S=$((S+1)); step $S "安装 OpenClaw"
        need_sudo
        INSTALL_OK=false

        # Linux: 确保编译工具
        if [[ "$OS" == "linux" ]]; then
            if ! has gcc || ! has make; then
                info "安装编译工具..."
                if has apt-get; then $SUDO apt-get update -qq 2>/dev/null && $SUDO apt-get install -y -qq build-essential python3 2>/dev/null
                elif has dnf; then $SUDO dnf install -y gcc gcc-c++ make python3 2>/dev/null
                elif has yum; then $SUDO yum install -y gcc gcc-c++ make python3 2>/dev/null; fi
            fi
        fi

        # 方式1: 从 ClawGate 服务器下载最新 tgz
        info "从 ClawGate 服务器下载..."
        local tgz="/tmp/openclaw-latest.tgz"
        set +e
        curl -fsSL --connect-timeout 10 -o "$tgz" "https://xiaoclaw.com/npm/openclaw-latest.tgz" 2>/dev/null
        local rc=$?
        set -e
        if [[ $rc -eq 0 && -f "$tgz" && $(stat -c%s "$tgz" 2>/dev/null || stat -f%z "$tgz" 2>/dev/null) -gt 1000000 ]]; then
            $SUDO npm install -g "$tgz" &>/dev/null &
            spinner $! "安装 OpenClaw..."
            wait $! && INSTALL_OK=true && ok "安装成功（ClawGate 源）"
        else
            warn "下载失败，尝试其他源..."
        fi
        rm -f "$tgz" 2>/dev/null

        # 方式2: npm 镜像 fallback
        if [[ "$INSTALL_OK" == false ]]; then
            NPM_MIRRORS=(
                "https://registry.npmmirror.com"
                "https://registry.npmjs.org"
                "https://mirrors.huaweicloud.com/repository/npm"
                "https://mirrors.cloud.tencent.com/npm"
            )
            for mirror in "${NPM_MIRRORS[@]}"; do
                info "尝试从 ${mirror##*/} 安装..."
                set +e
                $SUDO npm install -g openclaw --registry="$mirror" &>/dev/null &
                spinner $! "安装 OpenClaw..."
                wait $!
                rc=$?
                set -e
                if [[ $rc -eq 0 ]]; then
                    INSTALL_OK=true; ok "安装成功"; break
                fi
                warn "失败，尝试下一个源..."
            done
        fi

        [[ "$INSTALL_OK" == false ]] && die "所有安装方式均失败。手动安装: npm install -g openclaw"
        hash -r 2>/dev/null
    else
        ok "OpenClaw $(openclaw --version 2>/dev/null)（已安装，跳过）"
    fi

    # ── 步骤 4: 验证 ──
    S=$((S+1)); step $S "验证安装"
    local ver; ver=$(openclaw --version 2>/dev/null) || die "openclaw 未找到，请重启终端后重试"
    ok "OpenClaw $ver"

    # ── 步骤 5: 配置 ──
    S=$((S+1)); step $S "写入配置"
    # 清理旧的错误 URL
    if [[ -f "$CONFIG_FILE" && "$INSTALL_MODE" == "append" ]]; then
        sed -i.bak 's|http://43\.154\.[^"]*|https://xiaoclaw.com|g' "$CONFIG_FILE" 2>/dev/null || true
    fi
    write_config "$API_KEY" "$BOT_TOKEN" "$INSTALL_MODE"

    # ── 初始化 ──
    if [[ ! -d "$HOME/.openclaw/agents" ]]; then
        info "初始化 OpenClaw..."
        openclaw onboard --install-daemon --skip-providers --skip-channels 2>/dev/null || \
        openclaw onboard --install-daemon 2>/dev/null || \
        warn "自动初始化失败，请手动运行: openclaw onboard"
    fi

    # ── 完成 ──
    echo ""
    echo -e "${GREEN}${BOLD}  ════════════════════════════════════════════${NC}"
    echo -e "${GREEN}${BOLD}    🎉 安装完成！${NC}"
    echo -e "${GREEN}${BOLD}  ════════════════════════════════════════════${NC}"
    echo ""
    echo -e "  可用模型:"
    echo -e "    ${CYAN}Claude Opus 4.6 / Sonnet 4.5 / Haiku 4.5${NC}"
    echo -e "    ${CYAN}GPT-5.2 / GPT-5.2 Codex${NC}"
    echo -e "    ${CYAN}Gemini 2.5 Pro / Flash${NC}"
    echo ""
    echo -e "  开始使用:"
    echo -e "    ${CYAN}openclaw${NC}              启动 AI 助手"
    echo -e "    ${CYAN}openclaw --help${NC}       查看帮助"
    echo -e "    ${CYAN}openclaw gateway start${NC}  启动后台服务"
    [[ -n "$BOT_TOKEN" ]] && echo -e "    Telegram Bot 将在 gateway 启动后自动运行"
    echo ""
    echo -e "  切换模型: 在对话中输入 ${CYAN}/model${NC}"
    echo -e "  Rocket.Chat: ${CYAN}https://chat.xiaoclaw.com${NC} (充值后自动开通)"
    echo -e "  文档: ${CYAN}https://xiaoclaw.com/docs${NC}"
    echo ""
    echo -e "  ${DIM}卸载: npm uninstall -g openclaw && rm -rf ~/.openclaw${NC}"
    echo ""

    # ── 启动 ──
    info "启动 OpenClaw Gateway..."
    openclaw gateway install 2>/dev/null || true
    if ! openclaw gateway status 2>/dev/null | grep -q "running"; then
        openclaw gateway start 2>/dev/null || true
        sleep 3
    fi

    if curl -s --max-time 2 http://127.0.0.1:18789 &>/dev/null; then
        ok "Gateway 已启动 (端口 18789)"
    else
        warn "Gateway 可能需要几秒钟启动"
    fi

    # 打开浏览器
    if has open; then open "http://127.0.0.1:18789" 2>/dev/null
    elif has xdg-open; then xdg-open "http://127.0.0.1:18789" 2>/dev/null; fi

    echo ""
    echo -e "  ${GREEN}${BOLD}🎉 一切就绪！${NC}"
    echo -e "  Web 控制台: ${CYAN}http://127.0.0.1:18789${NC}"
    echo ""
}

main "$@"
