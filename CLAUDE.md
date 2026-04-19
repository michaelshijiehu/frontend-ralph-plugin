# 视觉感知开发规范 (Enhanced Ralph Loop)

## 自定义命令: /ralph-loop <设计图路径>

当你收到此命令时，启动一个针对前端 UI 还原的 **视觉感知迭代循环**：

### 1. 核心规则
- **设计系统优先**: 优先使用项目已有的设计系统变量（如 Tailwind, CSS 变量）。
- **必须执行审计**: 每次修改代码后，必须调用插件自带的截图审计工具：`node ${CLAUDE_PLUGIN_ROOT}/harness/visual_eye.js`。
- **强制视觉 QA**: 如果 `visual_report.json` 中的 `visual_score` 低于 **98**，或者控制台存在 JS 错误，你必须继续循环修正，直到还原度达标。
- **承诺结束**: 只有在达到上述硬性标准后，才输出：`<promise>UI 还原成功</promise>`。

### 2. Ralph Loop 五步流
- **R - Reasoning**: 分析 <设计图路径>，识别 DOM、颜色、布局。
- **A - Acting**: 编写代码，原子化迭代（先骨架，后细节）。
- **L - Learning**: 执行截图审计，读取 `ralph_current_ui.png` 和 `visual_score`。
- **P - Planning**: 对比像素差异，制定下一轮修复计划。
- **H - Harnessing**: 运行 `npm run build` 确保无错，最终固化。

---
## 开发约定
- 默认端口：`http://localhost:3000` (可通过 --url 覆盖)。
- 产物位置：截图和报告均位于项目根目录。
- 不要尝试修改插件内的 `visual_eye.js`，确保开发服务器已启动。
