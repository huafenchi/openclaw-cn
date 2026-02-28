# ============================================================================
# ClawGate Installer Main v2.9
# This file is loaded by the bootstrap script with correct UTF-8 encoding.
# ============================================================================
param([string]$Key = "", [string]$Bot = "", [switch]$Yes)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8; [Console]::InputEncoding = [System.Text.Encoding]::UTF8; chcp 65001 | Out-Null } catch {}

function Write-Info  { param([string]$M) Write-Host "  [..] $M" -ForegroundColor Blue }
function Write-Ok    { param([string]$M) Write-Host "  [OK] $M" -ForegroundColor Green }
function Write-Warn  { param([string]$M) Write-Host "  [!!] $M" -ForegroundColor Yellow }
function Write-Fail  { param([string]$M) Write-Host "  [XX] $M" -ForegroundColor Red }
function Write-Step  { param([int]$N,[int]$T,[string]$M) Write-Host "`n  [$N/$T] $M" -ForegroundColor Cyan }
function Test-Cmd { param([string]$N) $null = Get-Command $N -EA SilentlyContinue; return $? }
function Test-Admin { $id = [Security.Principal.WindowsIdentity]::GetCurrent(); (New-Object Security.Principal.WindowsPrincipal($id)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator) }
function Refresh-Path {
    $env:Path = [Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [Environment]::GetEnvironmentVariable("Path","User")
    @("$env:ProgramFiles\nodejs","${env:ProgramFiles(x86)}\nodejs","$env:APPDATA\npm","$env:LOCALAPPDATA\Programs\nodejs") |
        Where-Object { (Test-Path $_) -and ($env:Path -notlike "*$_*") } | ForEach-Object { $env:Path = "$_;$env:Path" }
}
function Get-NodeMajor { try { if ((& node -v 2>$null) -match '^v(\d+)') { return [int]$Matches[1] } } catch {}; return 0 }

function Install-Node {
    if (Test-Cmd "winget") {
        Write-Info "通过 winget 安装 Node.js..."
        $r = & winget install OpenJS.NodeJS.LTS --accept-source-agreements --accept-package-agreements --silent 2>&1
        if ($LASTEXITCODE -eq 0 -or "$r" -match "already installed") { return $true }
    }
    if (Test-Cmd "choco") {
        Write-Info "通过 Chocolatey 安装..."
        & choco install nodejs-lts -y --no-progress 2>&1 | Out-Null
        if ($LASTEXITCODE -eq 0) { return $true }
    }
    Write-Info "下载 Node.js 安装包..."
    $arch = if ([Environment]::Is64BitOperatingSystem) { "x64" } else { "x86" }
    $msi = "$env:TEMP\node-install.msi"
    try {
        (New-Object Net.WebClient).DownloadFile("https://nodejs.org/dist/v22.14.0/node-v22.14.0-$arch.msi", $msi)
        Write-Info "安装中..."
        $p = Start-Process msiexec.exe -ArgumentList "/i `"$msi`" /qn /norestart" -Wait -PassThru
        Remove-Item $msi -EA SilentlyContinue
        if ($p.ExitCode -eq 0) { return $true }
    } catch {}
    return $false
}

function Test-ApiKey {
    param([string]$ApiKey)
    Write-Info "验证 API Key..."
    try {
        $body = '{"model":"claude-haiku-4-5-20251001","messages":[{"role":"user","content":"hi"}],"max_tokens":1}'
        $headers = @{Authorization="Bearer $ApiKey"; "Content-Type"="application/json"}
        $r = Invoke-WebRequest -Uri "https://xiaoclaw.com/v1/chat/completions" -Method POST -Headers $headers -Body $body -TimeoutSec 15 -UseBasicParsing -EA Stop
        Write-Ok "API Key 验证通过"; return $true
    } catch {
        $code = $_.Exception.Response.StatusCode.value__
        if ($code -eq 401) { Write-Fail "API Key 无效"; return $false }
        if ($code -eq 400 -or $code -eq 402) { Write-Ok "API Key 验证通过"; return $true }
        Write-Warn "无法连接服务器 (HTTP $code)，跳过验证"
    }
    return $true
}

function Write-Config {
    param([string]$ApiKey, [string]$BotToken)
    $d = "$env:USERPROFILE\.openclaw"; $f = "$d\openclaw.json"
    if (-not (Test-Path $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
    if (-not (Test-Path "$d\workspace")) { New-Item -ItemType Directory -Path "$d\workspace" -Force | Out-Null }
    if (Test-Path $f) { Copy-Item $f "$f.bak.$(Get-Date -Format 'yyyyMMddHHmmss')"; Write-Info "已备份旧配置" }

    $wsPath = "$d\workspace" -replace '\\','/'
    $gwToken = -join ((65..90)+(97..122)+(48..57) | Get-Random -Count 32 | ForEach-Object {[char]$_})
    $zeroCost = @{input=0;output=0;cacheRead=0;cacheWrite=0}
    $txtImg = @("text","image")

    $config = [ordered]@{
        models = [ordered]@{
            providers = [ordered]@{
                "clawgate-claude" = [ordered]@{
                    baseUrl = "https://xiaoclaw.com"; apiKey = $ApiKey; api = "anthropic-messages"
                    models = @(
                        [ordered]@{id="claude-opus-4-6-20260205";name="Claude Opus 4.6";reasoning=$false;input=$txtImg;cost=$zeroCost;contextWindow=200000;maxTokens=64000},
                        [ordered]@{id="claude-sonnet-4-5-20250929";name="Claude Sonnet 4.5";reasoning=$false;input=$txtImg;cost=$zeroCost;contextWindow=200000;maxTokens=64000},
                        [ordered]@{id="claude-haiku-4-5-20251001";name="Claude Haiku 4.5";reasoning=$false;input=$txtImg;cost=$zeroCost;contextWindow=200000;maxTokens=64000}
                    )
                }
                "clawgate-gpt" = [ordered]@{
                    baseUrl = "https://xiaoclaw.com/chatgpt/v1"; apiKey = $ApiKey; api = "openai-responses"
                    models = @(
                        [ordered]@{id="gpt-5.2";name="GPT-5.2";reasoning=$false;input=$txtImg;cost=$zeroCost;contextWindow=400000;maxTokens=128000},
                        [ordered]@{id="gpt-5.2-codex";name="GPT-5.2 Codex";reasoning=$false;input=$txtImg;cost=$zeroCost;contextWindow=400000;maxTokens=128000}
                    )
                }
                "clawgate-gemini" = [ordered]@{
                    baseUrl = "https://xiaoclaw.com/gemini_cli/v1beta"; apiKey = $ApiKey; api = "google-generative-ai"
                    models = @(
                        [ordered]@{id="gemini-2.5-pro";name="Gemini 2.5 Pro";reasoning=$false;input=$txtImg;cost=$zeroCost;contextWindow=1048576;maxTokens=65536},
                        [ordered]@{id="gemini-2.5-flash";name="Gemini 2.5 Flash";reasoning=$false;input=$txtImg;cost=$zeroCost;contextWindow=1048576;maxTokens=65536}
                    )
                }
            }
        }
        agents = [ordered]@{
            defaults = [ordered]@{
                model = [ordered]@{primary="clawgate-claude/claude-sonnet-4-5-20250929"}
                models = [ordered]@{
                    "clawgate-claude/claude-opus-4-6-20260205"=@{}
                    "clawgate-claude/claude-sonnet-4-5-20250929"=@{}
                    "clawgate-claude/claude-haiku-4-5-20251001"=@{}
                    "clawgate-gpt/gpt-5.2"=@{}
                    "clawgate-gpt/gpt-5.2-codex"=@{}
                    "clawgate-gemini/gemini-2.5-pro"=@{}
                    "clawgate-gemini/gemini-2.5-flash"=@{}
                }
                workspace = $wsPath
                compaction = @{mode="default"}
                maxConcurrent = 4
                subagents = @{maxConcurrent=8}
            }
        }
        plugins = [ordered]@{entries=[ordered]@{}}
        gateway = [ordered]@{port=18789;mode="local";bind="loopback";token=$gwToken}
        commands = [ordered]@{native="auto";nativeSkills="auto";restart=$true}
        skills = [ordered]@{install=@{nodeManager="npm"}}
    }

    if ($BotToken) {
        $config["channels"] = [ordered]@{
            telegram = [ordered]@{
                enabled=$true; botToken=$BotToken; dmPolicy="pairing"; groupPolicy="allowlist"; streamMode="partial"
            }
        }
        $config.plugins.entries["telegram"] = @{enabled=$true}
    }

    $json = $config | ConvertTo-Json -Depth 10
    [System.IO.File]::WriteAllText($f, $json, [System.Text.Encoding]::UTF8)
    Write-Ok "配置文件已生成: $f"
}

function Main {
    if (-not $Key) {
        if ($Yes) { Write-Fail "非交互模式需要 -Key 参数"; return }
        Write-Host ""
        Write-Host "  +-------------------------------------+" -ForegroundColor Cyan
        Write-Host "  :  请输入你的 ClawGate API Key        :" -ForegroundColor Cyan
        Write-Host "  :  (在 https://xiaoclaw.com 获取)     :" -ForegroundColor Cyan
        Write-Host "  +-------------------------------------+" -ForegroundColor Cyan
        $Key = Read-Host "  API Key"
        if (-not $Key) { Write-Fail "API Key 不能为空"; return }
    }

    if (-not (Test-ApiKey $Key)) { Write-Fail "请使用正确的 API Key"; return }

    if (-not $Yes -and -not $Bot) {
        Write-Host ""
        Write-Host "  选择聊天方式:" -ForegroundColor White
        Write-Host "    [1] Telegram Bot（海外用户推荐）" -ForegroundColor Cyan
        Write-Host "    [2] Rocket.Chat （国内用户推荐，充值后自动开通）" -ForegroundColor Cyan
        Write-Host "    [3] 稍后再说" -ForegroundColor Gray
        $chatChoice = Read-Host "  请选择 (1, 2, 或 3 - 默认 3)"

        if ($chatChoice -eq "1") {
            Write-Host ""
            Write-Host "  在 Telegram 搜索 @BotFather，发送 /newbot 创建 Bot" -ForegroundColor Gray
            $Bot = Read-Host "  Bot Token"
        }
        elseif ($chatChoice -eq "2") {
            Write-Host ""
            Write-Ok "Rocket.Chat 无需额外配置"
            Write-Host "    充值后系统自动为你创建账号" -ForegroundColor Gray
            Write-Host "    登录: https://chat.xiaoclaw.com" -ForegroundColor Cyan
        }
    }

    $steps = 5; $hasOC = Test-Cmd "openclaw"
    if ($hasOC) { $steps = 4 }
    Write-Host ""

    Write-Step 1 $steps "检测系统环境"
    $arch = if ([Environment]::Is64BitOperatingSystem) { "x64" } else { "x86" }
    Write-Ok "Windows $([Environment]::OSVersion.Version) ($arch)"
    if (-not (Test-Admin)) {
        Write-Warn "非管理员运行，部分功能可能受限"
    } else { Write-Ok "管理员权限 OK" }

    Write-Step 2 $steps "Node.js"
    Refresh-Path; $nv = Get-NodeMajor
    if ($nv -ge 22) { Write-Ok "Node.js $(& node -v) 已就绪" }
    else {
        if ($nv -gt 0) { Write-Warn "Node.js v$nv 版本过低" } else { Write-Info "未检测到 Node.js，开始安装..." }
        if (-not (Install-Node)) {
            Write-Fail "Node.js 安装失败"
            Write-Host "    请手动安装: https://nodejs.org" -ForegroundColor Yellow; return
        }
        Refresh-Path; Start-Sleep 2; Refresh-Path; $nv = Get-NodeMajor
        if ($nv -lt 22) { Write-Warn "需要重启终端，请关闭 PowerShell 重新运行此脚本"; return }
        Write-Ok "Node.js $(& node -v) 安装成功"
    }
    Write-Ok "npm v$(& npm -v) 可用"

    if (-not $hasOC) {
        Write-Step 3 $steps "安装 OpenClaw"
        $oldEAP = $ErrorActionPreference; $ErrorActionPreference = "Continue"

        $npmPrefix = & npm config get prefix 2>$null
        if (-not $npmPrefix -or -not (Test-Path $npmPrefix)) {
            $npmPrefix = "$env:APPDATA\npm"
            & npm config set prefix "$npmPrefix" 2>$null
            if (-not (Test-Path $npmPrefix)) { New-Item -ItemType Directory -Path $npmPrefix -Force | Out-Null }
        }
        & npm cache clean --force 2>$null | Out-Null
        & npm config set scripts-prepend-node-path true 2>$null

        Write-Info "从 ClawGate 服务器下载..."
        $tgz = "$env:TEMP\openclaw-latest.tgz"
        $installOk = $false
        try {
            (New-Object Net.WebClient).DownloadFile("https://xiaoclaw.com/npm/openclaw-latest.tgz", $tgz)
            if ((Test-Path $tgz) -and (Get-Item $tgz).Length -gt 1000000) {
                Write-Info "安装中..."
                & npm install -g $tgz 2>&1 | Out-Null
                if ($LASTEXITCODE -eq 0) { $installOk = $true; Write-Ok "安装成功 (ClawGate)" }
            }
        } catch { Write-Warn "下载失败" }
        Remove-Item $tgz -EA SilentlyContinue

        if (-not $installOk) {
            $mirrors = @(
                "https://registry.npmmirror.com",
                "https://registry.npmjs.org",
                "https://mirrors.huaweicloud.com/repository/npm",
                "https://mirrors.cloud.tencent.com/npm"
            )
            foreach ($mirror in $mirrors) {
                Write-Info "尝试 $mirror ..."
                & npm install -g openclaw --registry=$mirror 2>&1 | Out-Null
                if ($LASTEXITCODE -eq 0) { $installOk = $true; Write-Ok "安装成功"; break }
                Write-Warn "失败，尝试下一个..."
            }
        }
        $ErrorActionPreference = $oldEAP
        Refresh-Path
        if (-not (Test-Cmd "openclaw")) {
            Write-Fail "安装失败。手动: npm install -g openclaw"
            return
        }
    } else {
        Write-Ok "OpenClaw $(& openclaw --version 2>$null) 已安装"
    }

    $sn = if ($hasOC) { 3 } else { 4 }
    Write-Step $sn $steps "验证安装"
    Refresh-Path
    $ver = & openclaw --version 2>$null
    Write-Ok "OpenClaw $ver"

    Write-Step ($sn+1) $steps "写入配置"
    Write-Config -ApiKey $Key -BotToken $Bot

    Write-Host ""
    Write-Host "  ============================================" -ForegroundColor Green
    Write-Host "    安装完成！" -ForegroundColor Green
    Write-Host "  ============================================" -ForegroundColor Green
    Write-Host ""
    Write-Host "  可用模型:" -ForegroundColor White
    Write-Host "    Claude Opus 4.6 / Sonnet 4.5 / Haiku 4.5" -ForegroundColor Cyan
    Write-Host "    GPT-5.2 / GPT-5.2 Codex" -ForegroundColor Cyan
    Write-Host "    Gemini 2.5 Pro / Flash" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  常用命令:" -ForegroundColor White
    Write-Host "    openclaw                启动 AI 助手 (CLI)" -ForegroundColor Cyan
    Write-Host "    openclaw dashboard      打开 Web 控制台" -ForegroundColor Cyan
    Write-Host "    openclaw gateway start  启动后台服务" -ForegroundColor Cyan
    Write-Host "    openclaw gateway status 查看服务状态" -ForegroundColor Cyan
    Write-Host "    openclaw --help         帮助" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  会话内命令:" -ForegroundColor White
    Write-Host "    /model                  切换模型" -ForegroundColor Gray
    Write-Host "    /status                 查看状态" -ForegroundColor Gray
    Write-Host ""
    Write-Host "  Rocket.Chat: https://chat.xiaoclaw.com" -ForegroundColor Gray
    Write-Host "  文档: https://xiaoclaw.com/docs" -ForegroundColor Gray
    Write-Host ""
    Write-Host "  卸载: npm uninstall -g openclaw; Remove-Item ~\.openclaw -Recurse" -ForegroundColor DarkGray
    Write-Host ""

    Write-Host "  正在启动 OpenClaw..." -ForegroundColor Cyan
    Refresh-Path
    try { & openclaw gateway install 2>$null } catch {}
    try { & openclaw gateway start 2>$null } catch {}
    Start-Sleep -Seconds 3

    try {
        $r = Invoke-WebRequest -Uri "http://127.0.0.1:18789" -TimeoutSec 3 -UseBasicParsing -EA Stop
        Write-Ok "Gateway 已启动 (端口 18789)"
    } catch {
        Write-Warn "Gateway 启动中，请稍候..."
    }

    try { & openclaw dashboard 2>$null } catch {
        try { Start-Process "http://127.0.0.1:18789" } catch {}
    }

    Write-Host ""
    Write-Host "  [OK] 一切就绪！" -ForegroundColor Green
    Write-Host "  Web 控制台: http://127.0.0.1:18789" -ForegroundColor Cyan
    Write-Host ""
}

Main
