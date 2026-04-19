# Frontend Ralph Loop

Frontend Ralph Loop 是一个面向前端 UI 还原任务的 Ralph 风格迭代插件。它会通过 stop hook 反复把同一个任务继续喂回模型，同时加入自动视觉审计，让每一轮都可以根据真实渲染结果进行判断。

## 功能概览

- 在当前会话内启动 Ralph Loop
- 将循环状态写入 `.claude/ralph-loop.local.md`
- 通过 `hooks/stop-hook.sh` 拦截退出
- 对本地前端自动运行 `harness/visual_eye.js`
- 为每轮生成视觉审计产物
- 只有在输出指定 `<promise>` 标签且视觉分数达到阈值时才允许退出

## 审计产物

- `ralph_current_ui.png`：当前页面截图
- `ralph_diff.png`：与目标参考图的差异图
- `visual_report.json`：视觉分数和轻量级元素元数据

## 运行要求

- Node.js 与 `npm`
- 一个正在运行的本地前端应用
- 默认前端地址为 `http://localhost:3000`
- 如果依赖缺失，setup 脚本会自动安装：
  - `puppeteer`
  - `pixelmatch`
  - `pngjs`

## 安装到 Claude

这个仓库已经自带 `.claude-plugin/plugin.json`，因此要安装到 Claude 里，最实际的方式是把它放进 Claude 已经认识的插件市场或插件源目录中。

### 本地开发安装

如果你本地已经有 Claude 插件市场仓库，可以把这个插件放到它的 `plugins/` 目录下。

通用示例：

```bash
mkdir -p /path/to/your-plugin-source/plugins/frontend-ralph-pro
rsync -a --delete /path/to/frontend-ralph-plugin/ /path/to/your-plugin-source/plugins/frontend-ralph-pro/
```

开发阶段也可以直接用软链接：

```bash
ln -s /path/to/frontend-ralph-plugin /path/to/your-plugin-source/plugins/frontend-ralph-pro
```

完成后，重新加载或刷新 Claude 的插件市场，让 Claude 从这个插件源重新发现插件。

### 说明

- 插件目录里必须包含 `.claude-plugin/plugin.json`
- 当前仓库本身就是一个独立插件包
- 如果你使用的不是这个市场源，就把仓库复制或软链接到对应源的 `plugins/<plugin-name>/` 目录下
- 被发现后，Claude 就应该能看到诸如 `/ralph-loop` 这样的命令

## 命令

### `/ralph-loop`

启动循环，并写入当前会话对应的状态文件。

示例：

```bash
/ralph-loop "根据 ./target.png 还原当前页面 UI。只有在视觉上与参考图一致时才输出 <promise>UI 还原成功</promise>" --max-iterations 12 --url http://localhost:3000
```

最简形式也可以使用：

```bash
/ralph-loop ./target.png --completion-promise "UI 还原成功"
```

但更推荐把“图片路径”和“任务描述”一起写进 prompt，这样模型更清楚目标是什么。

支持参数：

- `--url <http://host:port>`：要审计的前端开发地址
- `--max-iterations <n>`：最多执行 `n` 轮后自动停止
- `--completion-promise <text>`：覆盖默认的完成标签文本

默认值：

- 完成 Promise：`UI 还原成功`
- 视觉阈值：`98`
- URL：`http://localhost:3000`

### `/cancel-ralph`

通过删除 `.claude/ralph-loop.local.md` 取消当前循环。

## 循环执行方式

1. `/ralph-loop` 初始化状态，并记录当前会话 id。
2. Claude 按正常方式执行任务。
3. 当 Claude 尝试停止时，stop hook 会拦截退出。
4. Hook 会先清理旧审计产物，再运行视觉审计脚本。
5. Harness 会截图、生成 diff，并写入 `visual_report.json`。
6. Hook 检查最新 assistant 输出里是否存在 `<promise>...</promise>`。
7. 如果视觉分数低于 `98`，则拒绝退出并继续下一轮。
8. 只有当分数达标且 Promise 匹配时，循环才真正结束。

## 仓库结构

- `.claude-plugin/plugin.json`：插件元数据
- `commands/`：slash command 定义
- `hooks/stop-hook.sh`：退出拦截与循环控制
- `scripts/setup-ralph-loop.sh`：初始化与状态写入
- `harness/visual_eye.js`：截图、diff 与分数生成器

## 说明

- 循环状态通过 `session_id` 做会话隔离
- `max_iterations` 由 stop hook 强制执行
- 视觉审计失败时会降级为分数 `0`
- 当参考图与截图尺寸不一致时，会先做 padding 再进行 diff
