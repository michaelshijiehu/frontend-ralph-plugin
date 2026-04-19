#!/bin/bash
set -euo pipefail

# 1. 配置默认值
PROMPT_PARTS=()
MAX_ITERATIONS=20
COMPLETION_PROMISE="UI 还原成功"
DEV_URL=${RALPH_DEV_URL:-"http://localhost:3000"}
SESSION_ID=${CLAUDE_CODE_SESSION_ID:-"unknown"}

# 2. 跨平台依赖深度预检
PLUGIN_ROOT=$(cd "$(dirname "$0")/.." && pwd)
REQUIRED_PKGS=("puppeteer" "pixelmatch" "pngjs")
MISSING=false

for pkg in "${REQUIRED_PKGS[@]}"; do
  if [ ! -d "$PLUGIN_ROOT/node_modules/$pkg" ]; then
    MISSING=true; break
  fi
done

if [ "$MISSING" = true ]; then
  echo "📦 [Setup] 正在安装完整依赖库 (puppeteer, pixelmatch, pngjs)..."
  (cd "$PLUGIN_ROOT" && npm install puppeteer pixelmatch pngjs --silent)
fi

# 3. 参数解析
while [[ $# -gt 0 ]]; do
  case $1 in
    --url) DEV_URL="$2"; shift 2 ;;
    --max-iterations) MAX_ITERATIONS="$2"; shift 2 ;;
    --completion-promise) COMPLETION_PROMISE="$2"; shift 2 ;;
    *) PROMPT_PARTS+=("$1"); shift ;;
  esac
done

PROMPT="${PROMPT_PARTS[*]:-}"
[[ -z "$PROMPT" ]] && { echo "❌ Error: 必须提供任务描述"; exit 1; }

# 4. 初始化状态文件 (写入所有元数据)
mkdir -p .claude
cat > .claude/ralph-loop.local.md <<EOF
---
active: true
iteration: 1
session_id: "$SESSION_ID"
max_iterations: $MAX_ITERATIONS
completion_promise: "$COMPLETION_PROMISE"
dev_url: "$DEV_URL"
plugin_root: "$PLUGIN_ROOT"
started_at: "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
---

$PROMPT
EOF

echo "🚀 Ralph Loop 已激活！"
echo "🌐 URL: $DEV_URL | 迭代上限: $MAX_ITERATIONS | 会话 ID: $SESSION_ID"
