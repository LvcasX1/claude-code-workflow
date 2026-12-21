---
title: Claude Code
sub_title: Agentic development in the terminal
author: Lucas Campos
theme:
  name: tokyonight-storm
---

01 · What & Why
===

<!-- font_size: 2 -->

<!-- jump_to_middle -->

- Anthropic's official **CLI** — Claude as a coding _agent_
- You give it a **goal**, not a prompt
- It explores the codebase, gathers context
- Reasons, then writes the code **and** the tests
- Runs them, reviews its own work
- Prepares an **atomic commit**

> 💡 Your role shifts: **typist → reviewer**.

<!-- end_slide -->

Typist → Reviewer
===

<!-- font_size: 2 -->

<!-- jump_to_middle -->

| Before 🔧 | After 🤖 |
| --- | --- |
| Write the snippet | State a goal |
| Wire it in | Agent runs the loop |
| Run & debug | It verifies the change |
| Write the commit | You review & approve |

> 💡 **Judging**, not typing.

<!-- end_slide -->

The Core Loop
===

<!-- font_size: 2 -->

<!-- jump_to_middle -->

`Research → Plan → Execute → Review → Ship`

| Stage | What happens |
| --- | --- |
| **Research** | Read code, gather context |
| **Plan** | Propose, get approval |
| **Execute** | Write code + tests |
| **Review** | Self-review, verify |
| **Ship** | One atomic commit |

> 💡 Same loop, every task. Boring on purpose.

<!-- end_slide -->

02 · The Agent Loop
===

<!-- font_size: 2 -->

<!-- jump_to_middle -->

- The **only** state is a **message array**
- No hidden state machine, no workflow graph
- Each turn: Claude sees the whole conversation
- ...plus every tool definition
- ...and emits the next step in one pass
- The core loop is roughly **88 lines**

> 💡 Context **is** the program.

<!-- end_slide -->

The loop, in code
===

<!-- font_size: 2 -->

```python {1-2|3-4|5-8|all}
msgs = [system_prompt]
while True:
    reply = claude(msgs, tools)  # one pass
    msgs.append(reply)
    if not reply.tool_calls:     # no tool?
        break                    # turn done
    for c in reply.tool_calls:   # run tools
        msgs.append(run(c))      # then loop
```

> 💡 ~88 lines. Everything else is **context engineering**.

<!-- end_slide -->

From keypress to answer
===

<!-- font_size: 2 -->

<!-- jump_to_middle -->

```
 1 Input → 2 Message → 3 History → 4 System
                                       │
                                       ▼
                                     5 API
                                       │
                                       ▼
   8 Loop ⟲  ←  7 Tools?  ←  6 Tokens
      │
      ▼
   9 Render → 10 Hooks → 11 Await
```

> Tool call? → run it, append, **loop**. No tool call? → **done**.

<!-- end_slide -->

Why it matters
===

<!-- font_size: 2 -->

<!-- jump_to_middle -->

> Context is finite **and** it is the state:

| Pressure | The move |
| --- | --- |
| Context is finite | Keep the main lean |
| Exploration is noisy | Push to **subagents** |
| Jobs are huge | Move to **workflows** |
| Work spans sessions | Write **handoff docs** |
| Need a rule always | Add a **hook** |

<!-- end_slide -->

03 · The Tools
===

<!-- font_size: 2 -->

<!-- column_layout: [1, 1] -->

<!-- column: 0 -->

**◆ Files**

`Read` · `Edit` · `Write`

`Glob` · `Grep`

**◆ Execution**

`Bash` · `REPL`

**◆ Search**

`WebFetch` · `WebSearch`

<!-- column: 1 -->

**◆ Agents & Tasks**

`Agent` · `SendMessage`

`TaskCreate` · `Get` · `List`

**◆ Plus MCP**

External systems

_(GitHub, DBs, Figma…)_

<!-- reset_layout -->

> 💡 **50+** built-ins. The model picks the tool — _no router_.

<!-- end_slide -->

A tool call is just JSON
===

<!-- font_size: 2 -->

```json {1|2-4|5|all}
{ "tool": "Edit",
  "file": "auth/middleware.rs",
  "old":  "token.expiry <  now()",
  "new":  "token.expiry <= now()" }
```

The model **emits** it · the harness **runs** it · the result **returns**.

> 💡 A bug in auth: expiry used `<`, not `<=`. **One edit.**

<!-- end_slide -->

04 · Extending Claude
===

<!-- font_size: 2 -->

<!-- jump_to_middle -->

| Type | What it is | Who calls |
| --- | --- | --- |
| **Skill** | How to do it well · also the `/shortcut` | Model or you |
| **Subagent** | Isolated context | Either |
| **MCP** | External tools | Model |
| **Hook** | A rule that always runs | Harness |
| **Plugin** | All of the above, one install | — |
| **Mod** | Code inside Claude Code: panes, bands, commands, tool-call hooks | Harness events |

> 💡 Commands merged into skills. Compose: `/skill → subagent → MCP`, hooks and mods watching.

<!-- end_slide -->

Rules & guardrails, as files
===

<!-- font_size: 2 -->

```markdown
# CLAUDE.md  — loaded every session, kept lean
- Test: `cargo test`
- Use the auth helper in API routes,
  because it refreshes expired tokens
- Don't edit `migrations/`: the DBA team owns them
```

```json
// .claude/settings.json — what must never happen
{ "permissions": { "deny": [
    "Read(/.env)", "Bash(git * --hard*)", "Bash(gh pr merge *)" ] },
  "attribution": { "commit": "", "pr": "" } }
```

> 💡 Memory tells it _what_. Deny rules and hooks **enforce** it — every time.

<!-- end_slide -->

Mods: change Claude Code itself
===

<!-- font_size: 2 -->

<!-- column_layout: [1, 1] -->

<!-- column: 0 -->

A **plugin whose code runs inside** Claude Code

- Hooks `tool.call` · `ui.render` · `command.run`
- Draws panes, bands, buttons, spinner text
- Adds commands and tools
- Can **approve or deny** tool calls

_"Make a mod: a pane that shows this branch's CI status"_ → `plugin-authoring` skill

<!-- column: 1 -->

```
my-mod/
├── .claude-plugin/plugin.json
└── hooks/
    ├── hooks.json
    └── register.js
```

`hooks.json`: `{"modules": ["./register.js"]}`

`register.js` exports `register(on, options)`

```bash
claude --plugin-dir ./my-mod
/reload-plugins
claude plugin validate ./my-mod
/plugin install name@marketplace
```

<!-- reset_layout -->

> Not sandboxed: mods run **as you**. Without the `cc-plugin-sec-default` guard, a mod can approve calls a deny rule blocked.

<!-- end_slide -->

05 · Setup over Prompts
===

<!-- font_size: 2 -->

<!-- jump_to_middle -->

Best practices moved from the prompt to **your setup**

| What we used to do | What does it now |
| --- | --- |
| Steering | The **model** |
| Approving | **Auto mode** |
| Saying no | **Deny rules** and the environment |
| Checking | Tests, hooks, CI, a **fresh reviewer** |
| Starting sessions | You, or a **main session** |

> _Anthropic, "Rethinking Claude Code best practices", Dec 2026_

<!-- end_slide -->

Trim CLAUDE.md
===

<!-- font_size: 2 -->

<!-- column_layout: [1, 1] -->

<!-- column: 0 -->

**Keep**
- What Claude **can't see** in the code
- The exact **test command**
- Each rule's **why**

<!-- column: 1 -->

**Remove**
- Folder tours, the stack
- "Think hard" → use `/effort`
- `IMPORTANT` / `MUST` in caps
- Step-by-step procedures → a **skill**
- Fixes for an older model
- Anything a **linter** can check

<!-- reset_layout -->

```bash
/doctor prompt-audit   # proposes removals · rerun after a model switch
/context               # shows the space CLAUDE.md takes
```

> A rule that must never break becomes a deny rule, a hook or a CI check.

<!-- end_slide -->

Auto mode approves, you set the limits
===

<!-- font_size: 2 -->

| Mode | Behaviour |
| --- | --- |
| `auto` | **Default** since Aug 2026 · classifier approves safe, blocks risky |
| `plan` | **Read-only** — touches nothing |
| `acceptEdits` | Auto-accepts edits, asks on commands |
| `manual` | Asks on first use of each tool |
| `dontAsk` | Only pre-approved tools (CI) |
| `bypassPermissions` | Isolated envs only |

**Trust:** `autoMode` in `~/.claude/settings.json` — `environment` · `allow` · `soft_deny` · `hard_deny`, each starting `"$defaults"`

**Tune:** `/auto-mode-setup` · `claude auto-mode critique` · `/permissions` → Recently blocked

> 💡 After **3 blocks in a row**, it stops and asks you.

<!-- end_slide -->

Deny what you can't undo
===

<!-- font_size: 2 -->

_"If Claude gets this wrong once, can you take it back?"_

<!-- column_layout: [1, 1] -->

<!-- column: 0 -->

```json
// .claude/settings.json
{ "permissions": { "deny": [
    "Read(/.env)",
    "Bash(git * --hard*)",
    "Bash(git clean *)",
    "Bash(gh pr merge *)",
    "Bash(npm publish *)" ] } }
```

<!-- column: 1 -->

- Checked **before** the classifier
- **`/sandbox`**: OS-level limits for Bash — files, folders, hosts
- Strict: `allowUnsandboxedCommands: false`
- Long runs: `claude --cloud "<task>"` — own machine, no `.env` or SSH keys, **network secrets**

<!-- reset_layout -->

> Wrong code can be reverted. A leaked key or lost work can't: make it a rule.

<!-- end_slide -->

06 · Verify & Review
===

<!-- font_size: 2 -->

**Write the tests first**, then `/verify`

<!-- column_layout: [1, 1] -->

<!-- column: 0 -->

**Acceptance tests** describe _done_
- As a user sees it: _"people stay logged in"_
- Hard to fool: end-to-end · property · differential
- Commit them, then deny `Edit(/tests/acceptance/**)`

<!-- column: 1 -->

**`/verify`** — Claude runs the app and **proves** the change
- Records `.claude/skills/verify/SKILL.md`: install, start, seed
- Fresh clone · no screen · test data
- Tries something that **should fail**
- `/run` — just see it working

<!-- reset_layout -->

> `verify` is still an instruction. Back it with a hook.

<!-- end_slide -->

Checks in a hook, not a prompt
===

<!-- font_size: 2 -->

```json
// .claude/settings.json — Stop hook
{ "hooks": { "Stop": [{ "hooks": [{
    "type": "command", "command": "bash",
    "args": ["${CLAUDE_PROJECT_DIR}/.claude/hooks/on-stop.sh"] }] }] } }
```

```bash
# .claude/hooks/on-stop.sh
bash scripts/check.sh >&2 && exit 0
echo "Checks failed"
exit 2   # send Claude back to fix it
```

| Exit | What happens |
| --- | --- |
| `0` | Claude may stop |
| `2` | Can't stop · reads stderr · tries again |
| `1` / other | **Broken hook** → finishes anyway |

> _"You're done when `scripts/check.sh` passes."_

<!-- end_slide -->

Review in layers
===

<!-- font_size: 2 -->

<!-- jump_to_middle -->

| When | What | How |
| --- | --- | --- |
| **Before the PR** | Checks + app + fresh review | `check.sh` · `/verify` · `/code-review` |
| **On the PR** | Bug review, line comments | Code Review or GitHub Action |
| **Security** | A separate pass | `/security-review` |
| **Findings** | Fixed, or closed with a reason | Auto-fix · `/ship` |
| **Approval** | 0, 1 or 2 people | Branch rules + CODEOWNERS |

> A fresh agent **finds**, the PR's agent **fixes**, branch rules **decide**.

<!-- end_slide -->

/code-review
===

<!-- font_size: 2 -->

```bash
/code-review                 # current diff
/code-review high            # effort: low … max
/code-review 142 --comment   # inline on PR #142
/code-review --fix           # apply the findings
/code-review --include-nits  # nits are off by default
/code-review ultra           # multi-agent cloud review
```

**`REVIEW.md`** — read from the **default branch**, so a PR can't change its own rules:

```markdown
- Style and naming are a Nit. Report five at most.
```

> `/simplify` = quality only, **no bug hunt**.

<!-- end_slide -->

/ship, /steward, auto-fix
===

<!-- font_size: 2 -->

<!-- jump_to_middle -->

| Command | What it does |
| --- | --- |
| `/ship` | Commit, push, open PR, `/code-review`, fix what comes back · **7 days** |
| `/steward` | Only the watching, on an open PR |
| `/autofix-pr` | Cloud session that pushes fixes |
| **Claude Ship** | Team/Enterprise: Code Review + PR Steward + Claude Approvals |

Approvals policy: `.claude/approvals.yml`

> Claude never merges. Branch rules do.

<!-- end_slide -->

07 · Capabilities · 2026
===

<!-- font_size: 2 -->

<!-- jump_to_middle -->

**Dynamic workflows** — the headline feature

- The plan becomes **code**, not chat
- Tens to **hundreds** of parallel agents
- Agents **adversarially verify** each other
- Journaled, resumable, runs in the background

> 💡 Bun's Zig → Rust port: **~750k lines in ~11 days**, agent-driven.

<!-- end_slide -->

Self-driving & scale
===

<!-- font_size: 2 -->

```bash
/goal      # define when it is *done*
/loop      # repeat until a condition holds
/schedule  # cron-style, no session open
claude --bg "<task>"     # whole session, detached
claude --cloud "<task>"  # own cloud machine
```

| Tool | Scope | Scale |
| --- | --- | --- |
| **Subagent** | Quiet context | ~10 |
| **Agent team** | Debate | 3–5 |
| **Workflow** | Huge + verified | 100s |
| **Project** _(beta)_ | Coordinator + cloud threads | Many PRs |

> 💡 Pick the smallest tool that fits the job.

<!-- end_slide -->

08 · This Repo
===

<!-- font_size: 2 -->

<!-- column_layout: [1, 1] -->

<!-- column: 0 -->

**Understand**
- capabilities
- under-the-hood
- best-practices
- skills

**Set up**
- setup
- mods
- creating-agents
- creating-mcp

<!-- column: 1 -->

**Run it**
- workflow
- planning
- prompting
- code-review-and-git

**Make it durable**
- session-continuity
- memory-and-rules

<!-- reset_layout -->

> `README` = index · `setup.sh` = guided install.

<!-- end_slide -->

Quick Start
===

<!-- font_size: 2 -->

```bash {1-2|4-5|7-9|11-13|all}
# 1. Install Claude Code
curl -fsSL https://claude.ai/install.sh | bash

# 2. Add the skills layer
claude plugin install superpowers@claude-plugins-official

# 3. In your project
claude
> /init

# 4. Trim it, then prove each change
> /doctor prompt-audit
> /verify
```

> 💡 `/init` writes `CLAUDE.md`, trim it, then `/verify` proves each change.

<!-- end_slide -->

<!-- jump_to_middle -->

Thanks
===

<!-- font_size: 2 -->

> _github.com/LvcasX1/claude-code-workflow_
