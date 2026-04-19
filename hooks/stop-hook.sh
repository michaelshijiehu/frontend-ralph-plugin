#!/bin/bash
set -euo pipefail

# 1. 初始化
HOOK_INPUT=$(cat)
RALPH_STATE_FILE=".claude/ralph-loop.local.md"
[[ ! -f "$RALPH_STATE_FILE" ]] && exit 0

# 2. 状态解析 (提取 YAML 元数据)
FRONTMATTER=$(sed -n '/^---$/,/^---$/{ /^---$/d; p; }' "$RALPH_STATE_FILE")
SESSION_ID=$(echo "$FRONTMATTER" | grep '^session_id:' | sed 's/session_id: *//' | tr -d '"')
ITERATION=$(echo "$FRONTMATTER" | grep '^iteration:' | sed 's/iteration: *//')
MAX_ITERATIONS=$(echo "$FRONTMATTER" | grep '^max_iterations:' | sed 's/max_iterations: *//')
DEV_URL=$(echo "$FRONTMATTER" | grep '^dev_url:' | sed 's/dev_url: *//' | tr -d '"')
PLUGIN_ROOT=$(echo "$FRONTMATTER" | grep '^plugin_root:' | sed 's/plugin_root: *//' | tr -d '"')
COMPLETION_PROMISE=$(echo "$FRONTMATTER" | grep '^completion_promise:' | sed 's/completion_promise: *//' | sed 's/^"\(.*\)"$/\1/')
TARGET_IMAGE=$(awk '/^---$/{i++; next} i>=2' "$RALPH_STATE_FILE" | grep -oE '\S+\.(png|jpg|jpeg)' | head -1 || echo "")

# 3. 会话隔离检查
HOOK_SESSION=$(echo "$HOOK_INPUT" | jq -r '.session_id // "unknown"')
if [[ -n "$SESSION_ID" ]] && [[ "$SESSION_ID" != "$HOOK_SESSION" ]]; then
  # 不是当前会话开启的循环，静默退出
  exit 0
fi

# 4. 迭代上限检测
if [[ $MAX_ITERATIONS -gt 0 ]] && [[ $ITERATION -ge $MAX_ITERATIONS ]]; then
  echo "🛑 [Stop] 已达到迭代上限 ($MAX_ITERATIONS)，正在关闭循环。"
  rm "$RALPH_STATE_FILE"; exit 0
fi

# 5. 执行自动视觉审计 (容错运行，清理旧产物)
echo "🔍 [Auto-Audit] 视觉扫描 (Iter $ITERATION)..."
rm -f visual_report.json ralph_current_ui.png ralph_diff.png
node "$PLUGIN_ROOT/harness/visual_eye.js" --url "$DEV_URL" --target "$TARGET_IMAGE" > /dev/null 2>&1 || echo "⚠️ [Warning] 审计脚本运行异常。"

# 6. 读取分值 (安全读取，处理文件缺失)
VISUAL_SCORE="0"
if [[ -f "visual_report.json" ]]; then
  # 使用 jq 容错性地提取
  EXTRACTED_SCORE=$(jq -r '.visual_score // "0"' visual_report.json || echo "0")
  # 移除可能存在的单位，仅保留数字进行整数比较
  VISUAL_SCORE=$(echo "$EXTRACTED_SCORE" | sed 's/[^0-9.]//g')
  [[ -z "$VISUAL_SCORE" ]] && VISUAL_SCORE="0"
fi
SCORE_INT=$(echo "$VISUAL_SCORE" | cut -d. -f1)

# 7. 模型输出与分值硬性拦截
TRANSCRIPT_PATH=$(echo "$HOOK_INPUT" | jq -r '.transcript_path')
# 获取最后一段 Assistant 文本 (处理 JSONL 格式)
LAST_OUTPUT=$(grep '"role":"assistant"' "$TRANSCRIPT_PATH" | tail -n 100 | jq -rs 'map(.message.content[]? | select(.type == "text") | .text) | last // ""')

FORCE_RETRY=""
if [[ "$LAST_OUTPUT" == *"<promise>$COMPLETION_PROMISE</promise>"* ]]; then
  if [[ "$SCORE_INT" -ge 98 ]]; then
    echo "✅ [Audit] 还原度达标 ($VISUAL_SCORE%)。任务圆满结束。"
    rm "$RALPH_STATE_FILE"; exit 0
  else
    echo "❌ [Audit] 还原度 $VISUAL_SCORE% 未达 98% 门槛，拦截退出。"
    FORCE_RETRY="[REJECTED] 视觉还原分 $VISUAL_SCORE% 未达标 (98%)。请查看 ralph_diff.png 进行微调。严禁提前输出 Promise 标签。"
  fi
fi

# 8. 跨平台更新迭代次数 (不依赖 sed -i)
NEXT_ITERATION=$((ITERATION + 1))
TEMP_FILE="${RALPH_STATE_FILE}.new"
sed "s/^iteration: .*/iteration: $NEXT_ITERATION/" "$RALPH_STATE_FILE" > "$TEMP_FILE"
mv "$TEMP_FILE" "$RALPH_STATE_FILE"

# 9. 构建 JSON 回传 (带视觉反馈和错误提示)
PROMPT_TEXT=$(awk '/^---$/{i++; next} i>=2' "$RALPH_STATE_FILE")
MSG="🔄 Iter $NEXT_ITERATION | UI 分值: $VISUAL_SCORE%"
[[ -n "$FORCE_RETRY" ]] && MSG="🛑 $MSG | 被拒绝！"

jq -n \
  --arg prompt "$PROMPT_TEXT"$'\n\n---\n'"$FORCE_RETRY" \
  --arg msg "$MSG" \
  '{
    "decision": "block",
    "reason": $prompt,
    "systemMessage": $msg
  }'

exit 0
