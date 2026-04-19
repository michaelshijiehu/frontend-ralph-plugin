---
description: "启动针对前端 UI 还原的增强型 Ralph 循环"
argument-hint: "设计图路径 [--max-iterations N] [--completion-promise TEXT]"
allowed-tools: ["Bash(${CLAUDE_PLUGIN_ROOT}/scripts/setup-ralph-loop.sh:*)"]
---

# 🚀 前端增强版 Ralph Loop

这是一个专门为像素级 UI 还原设计的自动化循环命令。它结合了视觉感知和像素级对比技术。

## 执行指令
执行初始化脚本以激活循环环境：

```!
"${CLAUDE_PLUGIN_ROOT}/scripts/setup-ralph-loop.sh" $ARGUMENTS
```

## 核心规则 (模型必须遵守):
1. **视觉强制反馈**: 在每一轮代码修改 (Acting) 后，你**必须**运行截图工具：`node ${CLAUDE_PLUGIN_ROOT}/harness/visual_eye.js`。
2. **观察产物**: 
   - 观察 `ralph_current_ui.png` (当前渲染效果)。
   - 观察 `ralph_diff.png` (与原图的像素差异，红色为不一致)。
   - 读取 `visual_report.json` 获取数字化相似度分值。
3. **硬性达标线**: 只有当 `visual_score` 达到 **98%** 以上，且你确认无 JS 控制台错误时，才允许输出 Promise 标签以结束循环。
4. **自愈逻辑**: 如果截图失败，请检查本地开发服务器（如 `localhost:3000`）是否已启动，不要尝试修改 `visual_eye.js`。

如果没有达到标准，Ralph 会拦截你的退出请求并强制你进入下一轮迭代。
