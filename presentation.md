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

> 💡 Commands merged into skills. Compose: `/skill → subagent → MCP`.

<!-- end_slide -->

Rules & guardrails, as files
===

<!-- font_size: 2 -->

```markdown
# CLAUDE.md  — loaded every session
- Run `cargo test` before every commit
- Never touch `migrations/` without asking
```

```json
// .claude/settings.json — block dangerous git
{ "hooks": { "PreToolUse": [{ "matcher": "Bash",
    "hooks": [{ "type": "command", "command": "block-git-push.sh" }] }] },
  "attribution": { "commit": "", "pr": "" } }
```

> 💡 Memory tells it _what_. Hooks **enforce** it — every time.

<!-- end_slide -->

05 · Capabilities · 2026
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
claude --bg "<task>"  # whole session, detached
```

| Tool | Scope | Scale |
| --- | --- | --- |
| **Subagent** | Quiet context | ~10 |
| **Agent team** | Debate | 3–5 |
| **Workflow** | Huge + verified | 100s |

> 💡 Pick the smallest tool that fits the job.

<!-- end_slide -->

06 · This Repo
===

<!-- font_size: 2 -->

<!-- column_layout: [1, 1] -->

<!-- column: 0 -->

**Understand**
- capabilities
- under-the-hood
- skills

**Set up**
- setup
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

```bash {1-2|4-5|7-9|all}
# 1. Install Claude Code
curl -fsSL https://claude.ai/install.sh | bash

# 2. Add the skills layer
claude plugin install superpowers@claude-plugins-official

# 3. In your project
claude
> /init
```

> 💡 `/init` writes `CLAUDE.md` — then every task follows the loop.

<!-- end_slide -->

<!-- jump_to_middle -->

Thanks
===

<!-- font_size: 2 -->

> _github.com/LvcasX1/claude-code-workflow_
