# Skills

Skills are how you teach Claude Code to do a recurring kind of work the *right* way, every time. They used to share the stage with custom slash commands (`.claude/commands/*.md`); that split is gone. **Commands have been merged into skills.** A skill is invocable as `/name` exactly like a command was, and it can also fire on its own when Claude sees the task matches. Old command files still load for backward compatibility, but there is no reason to write new ones.

- [What a skill is](#what-a-skill-is)
- [Anatomy of a skill](#anatomy-of-a-skill)
- [Frontmatter reference](#frontmatter-reference)
- [Arguments and dynamic context](#arguments-and-dynamic-context)
- [Who invokes it: model, user, or both](#who-invokes-it-model-user-or-both)
- [Where skills live](#where-skills-live)
- [Example: a `/ship-pr` skill](#example-a-ship-pr-skill)
- [Writing good skills](#writing-good-skills)
- [Skills vs subagents, MCP, and hooks](#skills-vs-subagents-mcp-and-hooks)
- [Migrating old commands](#migrating-old-commands)

---

## What a skill is

A skill is a folder with a `SKILL.md` at its root — instructions plus optional scripts, reference files, and templates. It encodes **how to do something well**: the steps, the discipline, the gotchas.

At session start Claude sees only each skill's `name` and `description` (a few dozen tokens apiece). When your request matches a description — or you type `/skill-name` — the full `SKILL.md` loads into context and Claude follows it. Reference files inside the folder load only if the instructions point to them. This **progressive disclosure** is why you can have dozens of skills installed without paying for them on every turn.

Superpowers leans on this hard: ask to "build a feature" and `superpowers:brainstorming` activates on its own; hit a bug and `superpowers:systematic-debugging` kicks in.

Built-in skills ship with Claude Code too — `/code-review` (alias `/review`), `/simplify`, `/loop`, `/run`, `/verify`, `/debug`, and others. Type `/skills` to see everything available in the current session.

---

## Anatomy of a skill

```
.claude/skills/ship-pr/
├── SKILL.md            # required: frontmatter + instructions
├── template.md         # loaded only when SKILL.md says to read it
├── reference/
│   └── ci-checks.md    # deep detail, read on demand
└── scripts/
    └── pr-body.sh      # helper the skill runs; its code never enters context
```

`SKILL.md` is Markdown with YAML frontmatter:

```markdown
---
name: ship-pr
description: Commit staged work and open a PR with the team template. Use when the user says "ship it", "open a PR", or "commit and push".
---

# Ship a PR

1. Run `git status` and `git diff --staged`. If nothing is staged, stop and ask.
2. ...
```

Keep `SKILL.md` short (under ~500 lines). Push long detail into sibling files and link to them by path — Claude reads them only when needed.

---

## Frontmatter reference

Only `description` is really required; everything else tunes behavior.

| Field | What it does |
|-------|--------------|
| `name` | Slash name (`/name`). Lowercase, hyphens. Defaults to the folder name. |
| `description` | What the skill does **and when to use it**. This is the matcher — write trigger phrases into it. |
| `when_to_use` | Extra matching hints, kept separate from the description. |
| `argument-hint` | Autocomplete hint, e.g. `[pr-number] [--draft]`. |
| `arguments` | Named arguments, referenced in the body as `$name`. |
| `disable-model-invocation` | `true` = only runs when *you* type `/name`. Use for side-effectful actions (deploy, send, delete). |
| `user-invocable` | `false` = hidden from the `/` menu; Claude-only background knowledge. |
| `allowed-tools` | Tools pre-approved while the skill runs, e.g. `Bash(git *) Read Grep`. |
| `disallowed-tools` | Tools blocked while the skill runs. |
| `model` | Model to run under (`haiku`, `sonnet`, `opus`, `fable`, or a full ID). |
| `effort` | Reasoning effort: `low` … `max`. |
| `context: fork` | Run in an isolated subagent context; only the result returns to the main conversation. |
| `agent` | With `context: fork`, which subagent type to run as (e.g. `Explore`). |
| `background` | Run the forked skill in the background. |
| `hooks` | Hooks active only while the skill runs. |
| `paths` | Glob(s) — skill is only offered when working on matching files. |
| `shell` | `bash` or `powershell` for `!` dynamic-context blocks. |

> Full, current list: [Skills docs](https://code.claude.com/docs/en/skills).

---

## Arguments and dynamic context

Whatever you type after `/name` is available in the body:

| Placeholder | Value |
|-------------|-------|
| `$ARGUMENTS` | Everything after the skill name |
| `$0`, `$1`, … / `$ARGUMENTS[N]` | Positional arguments (0-based) |
| `$name` | A named argument declared in `arguments:` |
| `${CLAUDE_SKILL_DIR}` | Absolute path of the skill folder — use it to call bundled scripts |
| `${CLAUDE_PROJECT_DIR}` | Project root |
| `${CLAUDE_SESSION_ID}` | Current session ID |

**Dynamic context** runs a shell command *before* the skill reaches Claude and inlines the output, so the skill starts with live data instead of spending a tool call:

```markdown
## Current state
- Branch: !`git branch --show-current`
- Staged files: !`git diff --staged --name-only`
```

---

## Who invokes it: model, user, or both

This is the knob that replaced the old skill-vs-command decision.

| Setting | `/name` works? | Claude auto-loads? | Use for |
|---------|----------------|--------------------|---------|
| *(default)* | Yes | Yes | Process and discipline: TDD, debugging, review, planning |
| `disable-model-invocation: true` | Yes | No | Explicit actions with side effects: deploy, release, send a message |
| `user-invocable: false` | No | Yes | Background knowledge: domain rules, API conventions |

Heuristic: **if it should happen automatically when the situation arises, leave the default. If it should happen only when you ask by name, set `disable-model-invocation: true`.**

---

## Where skills live

| Location | Scope |
|----------|-------|
| Managed (enterprise) | Everyone in the org |
| `~/.claude/skills/<name>/SKILL.md` | You, in every project |
| `.claude/skills/<name>/SKILL.md` | Everyone who clones the repo (commit it) |
| `<subdir>/.claude/skills/` | Picked up when working inside that subdirectory (monorepo packages) |
| Plugin `skills/` folder | Whoever installs the plugin; namespaced as `/plugin:skill` |

When names collide: enterprise > personal > project. Plugin skills never collide because they're namespaced (`/superpowers:brainstorming`).

**Installing skills from others:**

```bash
# As a plugin (versioned, updatable, can bundle MCP servers and hooks)
claude plugin install superpowers@claude-plugins-official

# Loose skills from a GitHub repo, via the skills CLI
npx skills@latest add mattpocock/skills
```

---

## Example: a `/ship-pr` skill

`.claude/skills/ship-pr/SKILL.md`:

```markdown
---
name: ship-pr
description: Commit the current work as atomic commits and open a pull request using the repo template. Use when the user says "ship it", "open a PR", or "commit and PR".
argument-hint: "[short summary]"
disable-model-invocation: true
allowed-tools: Bash(git *) Bash(gh pr *) Read
---

# Ship a PR

## Context
- Branch: !`git branch --show-current`
- Status: !`git status --short`

## Steps
1. If on `main`, create `feature/<slug>` from the summary: $ARGUMENTS
2. Group the changes into atomic commits — one logical change each.
   Subject: `<type>: <imperative summary>` ≤ 50 chars. No co-author trailer.
3. Push and open the PR with `gh pr create`, filling `.github/PULL_REQUEST_TEMPLATE.md`.
4. Report the PR URL. Do not merge.
```

Usage:

```
/ship-pr fix rate-limit race in token bucket
```

---

## Writing good skills

- **The description is the trigger.** "Helps with PRs" never matches. "Commit and open a PR… Use when the user says 'ship it'" does.
- **Encode judgment, not just steps.** The value is the gotchas: "if tests fail, stop and report — never skip them."
- **Progressive disclosure.** Short `SKILL.md`; heavy reference in sibling files; deterministic work in `scripts/` (a script's *output* enters context, its code doesn't).
- **Mark side effects.** Anything that pushes, deploys, or messages people gets `disable-model-invocation: true`.
- **Fork the noisy ones.** A skill that reads 40 files to produce a summary should use `context: fork`.
- **Test it.** The `skill-creator` plugin (`claude plugin install skill-creator@claude-plugins-official`) scaffolds skills and runs evals against them; `superpowers:writing-skills` covers the same ground TDD-style.
- **Don't make a skill** for a one-off or anything with no "right way" — that's just a prompt.

---

## Skills vs subagents, MCP, and hooks

Skills change *how* Claude works. The other extension points answer different questions:

| | Skill | Subagent | MCP server | Hook |
|--|-------|----------|------------|------|
| **Answers** | *How* to do it well | *Where* to do it (separate context) | *What* Claude can reach | *What must always happen* |
| **Triggered by** | Claude or `/name` | Claude / orchestrator | Claude calls a tool | The harness, on an event |
| **Lives in** | `.claude/skills/` or plugin | `.claude/agents/` or plugin | `.mcp.json`, `~/.claude.json`, or plugin | `settings.json` or plugin |
| **Deterministic?** | No — model follows it | No | Tool is; calling it isn't | **Yes** |

- **Subagent** — a delegated context window for work that would flood the main conversation. A subagent can preload skills (`skills:` in its frontmatter), and a skill can run *as* a subagent (`context: fork`). See [Creating Agents](creating-agents.md).
- **MCP** — tools for external systems and authoritative data. See [Setup → MCP](setup.md#mcp-servers) and [Creating Your Own MCP](creating-mcp.md).
- **Hook** — a rule that must hold every single time. A skill can be skipped; a hook can't. See [Memory & Rules](memory-and-rules.md).
- **Mod** — a plugin whose code runs inside Claude Code: it can draw panes, bands and status text, add commands, and approve or deny tool calls. Use one when the change is to Claude Code itself rather than to how Claude works. See [Mods](mods.md).

Bundled skills worth knowing: `/verify` (run the app and prove a change works; records `.claude/skills/verify/SKILL.md`), `/run`, `/code-review`, `/simplify`, `/ship`, `/steward`, `/doctor` (including `/doctor prompt-audit`, which flags skill and `CLAUDE.md` lines the current model no longer needs), and `/plugin-authoring` for mods.

They compose: you type `/superpowers:brainstorming`, the skill dispatches `Explore` subagents, those call Context7 over MCP, and a `PreToolUse` hook lints every edit.

---

## Migrating old commands

A `.claude/commands/deploy.md` keeps working, but convert it when you touch it:

```bash
mkdir -p .claude/skills/deploy
git mv .claude/commands/deploy.md .claude/skills/deploy/SKILL.md
```

Then add a `description` that says when to use it, and `disable-model-invocation: true` if it should still fire only on `/deploy`. The body, `$ARGUMENTS`, and `` !`cmd` `` blocks carry over unchanged. If a skill and a command share a name, the skill wins.
