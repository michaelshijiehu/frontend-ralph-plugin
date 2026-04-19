---
description: "Explain Ralph Loop plugin and available commands"
---

# Frontend Ralph Loop Help

Please explain the following to the user:

## What is Ralph Loop?

Frontend Ralph Loop is a UI-focused Ralph Loop plugin. It keeps the same self-referential loop idea, but adds automatic visual auditing for frontend restoration tasks.

**Core concept:**
```bash
while :; do
  cat PROMPT.md | claude-code --continue
done
```

The same prompt is fed back on each stop interception. The "self-referential" aspect comes from Claude seeing its own previous work in files, screenshots, and generated visual artifacts.

**Each iteration:**
1. Claude receives the SAME prompt
2. Works on the UI task, modifying project files
3. Tries to exit
4. Stop hook runs automatic visual audit against the local frontend
5. Hook reads the latest assistant output and visual score
6. Loop exits only when the completion promise is present and the score passes the threshold

This plugin is intended for iterative frontend implementation, especially "match this reference image" workflows.

## Available Commands

### /ralph-loop <PROMPT> [OPTIONS]

Start a frontend Ralph loop in your current session.

**Usage:**
```
/ralph-loop "Rebuild this landing page from hero.png" --max-iterations 20
/ralph-loop "Match dashboard.png in the current app" --url http://localhost:5173
```

**Options:**
- `--max-iterations <n>` - Max iterations before auto-stop
- `--completion-promise <text>` - Promise phrase to signal completion
- `--url <http://host:port>` - Frontend dev server URL to audit

**Default behavior:**
- Default URL: `http://localhost:3000`
- Default completion promise: `UI 还原成功`
- Automatic dependency install for `puppeteer`, `pixelmatch`, `pngjs` if missing

**How it works:**
1. Creates `.claude/ralph-loop.local.md` state file
2. Stores session id, max iterations, completion promise, and dev URL
3. When Claude tries to exit, stop hook intercepts
4. Hook runs `harness/visual_eye.js` automatically
5. Hook writes visual artifacts and calculates a visual score
6. Continues until promise detected with score `>= 98`, or max iterations reached

---

### /cancel-ralph

Cancel an active Ralph loop (removes the loop state file).

**Usage:**
```
/cancel-ralph
```

**How it works:**
- Checks for active loop state file
- Removes `.claude/ralph-loop.local.md`
- Reports cancellation with iteration count

---

## Key Concepts

### Completion Promises

To signal completion, Claude must output a matching `<promise>` tag:

```
<promise>UI 还原成功</promise>
```

The stop hook does not trust the tag by itself. It also checks the latest visual score. If the score is below `98`, the exit is blocked and the loop continues.

### Visual Artifacts

Each automatic audit can generate:
- `ralph_current_ui.png` - Current UI screenshot
- `ralph_diff.png` - Diff image against the target reference
- `visual_report.json` - Visual score and extracted UI metadata

### Self-Reference Mechanism

The "loop" doesn't mean Claude talks to itself. It means:
- Same prompt repeated
- Claude's work persists in files
- Each iteration sees previous attempts and generated audit artifacts
- Builds incrementally toward the target UI

## Example

### UI Restoration

```
/ralph-loop "Recreate the attached signup page from signup.png. Output <promise>UI 还原成功</promise> only when the page visually matches the reference." --max-iterations 12 --url http://localhost:3000
```

You'll see Ralph:
- Attempt UI changes
- Trigger automatic screenshot and diff generation
- See visual score feedback
- Iterate on alignment and styling
- Stop only when the threshold is met or the iteration limit is reached

## When to Use Ralph

**Good for:**
- Reference-image-based UI restoration
- Iterative frontend polish and alignment
- Tasks with a clear visual success criterion
- Local dev environments with a running frontend server

**Not good for:**
- Tasks requiring human judgment or design decisions
- One-shot operations
- Tasks with unclear success criteria
- Backend-only tasks
- Debugging production issues (use targeted debugging instead)

## Learn More

- Original technique: https://ghuntley.com/ralph/
- Ralph Orchestrator: https://github.com/mikeyobrien/ralph-orchestrator
