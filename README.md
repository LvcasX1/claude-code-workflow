# Agentic Development with Claude Code

Agentic development is the practice of delegating multi-step engineering work to an AI agent that plans, executes, and validates tasks autonomously — rather than answering one prompt at a time. Instead of asking Claude "write this function" and manually applying the result, you give it a goal and let it explore the codebase, reason about the approach, write the code, review it, and prepare a commit. The developer's role shifts from typist to reviewer.

This repository documents the full setup behind that workflow: the tools, the configuration, the skills layer that governs agent behavior, and the patterns that make it reliable in practice. It is grounded in the architectural patterns described in [claude-code-best-practice](https://github.com/shanraisshan/claude-code-best-practice) — the separation of subagents, skills, plugins, and workflows into distinct concerns, and the Research → Plan → Execute → Review → Ship loop as the foundation of every task.

```mermaid
graph TD
    A[Claude Code CLI] --> B[Skills & Plugins]
    A --> C[MCP Servers]
    A --> D[Agent Dispatch]
    A --> E[Dynamic Workflows]
    A --> F[Knowledge Graph]

    B --> B1[Superpowers: Brainstorm / Plan]
    B --> B2[TDD / Debugging]
    B --> B3[Code Review]
    B --> B4[Your own SKILL.md]

    C --> C1[Context7 / GitHub / Figma plugins]
    C --> C2[Local Custom MCP]
    C --> C3[Remote HTTP MCPs]

    D --> D1[Parallel Subagents]
    D --> D2[Agent Teams]

    E --> E1[Orchestration Script]
    E --> E2[Adversarial Verify]

    F --> F1[Graphify]
    F --> F2[Post-commit Rebuild]
```

---

## Quick Start

**Option A — guided setup (recommended):**

```bash
# 1. Install Claude Code
curl -fsSL https://claude.ai/install.sh | bash

# 2. Clone this repo and run the setup script
git clone https://github.com/LvcasX1/claude-code-workflow
cd claude-code-workflow
./setup.sh
```

The script offers to install Claude Code if it's missing, then installs Superpowers and optional plugins (Caveman, episodic-memory, skill-creator), the grilling skills, Graphify, integrations as official plugins (Context7, GitHub, Figma, Linear, Notion) or MCP (Coda), wires the ccstatusline status line, turns off commit/PR attribution, and optionally adds an atomic-commit rule and `commit-msg` hook. Every step checks current state first, so re-running is safe. `./setup.sh --help` prints the summary.

**Option B — manual minimal setup:**

```bash
# 1. Install Claude Code
curl -fsSL https://claude.ai/install.sh | bash

# 2. Install Superpowers (the official marketplace is built in)
claude plugin install superpowers@claude-plugins-official

# 3. Start in your project
cd /path/to/your/project
claude
> /init
```

That is enough to get the structured workflow running. `/init` generates `CLAUDE.md` and from that point every task follows the Research → Plan → Execute → Review → Ship loop enforced by Superpowers skills. Run `/skills` to see what's loaded. Before handing Claude long or unattended tasks, add the checks from [Best Practices](docs/best-practices.md#checklist): deny rules, `/verify`, a Stop hook around `scripts/check.sh`, and `REVIEW.md`.

The documentation below covers the full picture: what Claude Code can do as of December 2026, the setup that makes long unattended runs safe, how it works internally, the planning and review discipline, and how to keep work continuous across sessions.

---

## Documentation

The guide is split into focused topics under [`docs/`](docs/).

### Understand the tool

| Doc | What it covers |
|-----|----------------|
| **[Claude Code Capabilities (Dec 2026)](docs/capabilities.md)** | The current feature landscape: dynamic workflows, `/goal` & `/loop`, scheduled/background agents, cloud sessions and Projects, auto mode, `/verify` and review, mods, subagents vs teams vs workflows, the Claude 5 model lineup. |
| **[Best Practices: Setup Over Prompts](docs/best-practices.md)** | Anthropic's late-2026 practices: trim `CLAUDE.md` (`/doctor prompt-audit`), auto mode + deny rules + sandbox, cloud sessions, tests first, `/verify`, Stop-hook checks, CI, `REVIEW.md`, `/ship`, Projects. |
| **[Under the Hood — The Agent Loop](docs/under-the-hood.md)** | How Claude Code actually works: the message-array core, the 11-stage agent loop, the tool system, the source tree — drawing on [ccunpacked.dev](https://ccunpacked.dev/). |
| **[Skills](docs/skills.md)** | Skills replaced custom slash commands: anatomy, frontmatter, arguments, invocation control, where they live, writing your own, and how they relate to subagents, MCP, and hooks. |

### Set it up

| Doc | What it covers |
|-----|----------------|
| **[Setup](docs/setup.md)** | Installing the CLI, plugins and marketplaces, Superpowers, the [mattpocock/skills](https://github.com/mattpocock/skills) grilling skills, Caveman, Graphify, MCP integrations, ccstatusline, commit attribution, permissions/auto mode/sandbox, and hooks. |
| **[Mods](docs/mods.md)** | Plugins whose code runs inside Claude Code: panes, bands, themes, status line, commands, tool-call hooks. Anatomy, `plugin-authoring`, test/install/share, and the security model. |
| **[Creating Agents by Repo](docs/creating-agents.md)** | Purpose-built per-repo subagents: definition files, frontmatter (tools, skills, MCP scoping, memory), model/effort/isolation. |
| **[Creating Your Own MCP](docs/creating-mcp.md)** | Build a project-context MCP server in TypeScript end to end. |

### Run the workflow

| Doc | What it covers |
|-----|----------------|
| **[The Workflow](docs/workflow.md)** | The Research → Plan → Execute → Review → Ship loop, repo init, building knowledge (custom MCP + Graphify knowledge graph), and agent dispatch. |
| **[Planning: Plan Mode vs Superpowers](docs/planning.md)** | The two planning approaches compared, when to use which, and where the `grill-me` grilling step fits. |
| **[Prompting](docs/prompting.md)** | The skill-first, MCP-second, task-last prompting pattern. |
| **[Code Review & Git Flow](docs/code-review-and-git.md)** | The review layers (`/verify`, `/code-review` levels and flags incl. `ultra`, `/security-review`, `/simplify`, `REVIEW.md`, `/ship`, `/steward`, auto-fix, Claude Ship, two-axis review) and commit discipline (atomic, no co-authoring). |

### Make it durable

| Doc | What it covers |
|-----|----------------|
| **[Working Across Sessions](docs/session-continuity.md)** | Resume work like opencode: handoff docs, progress files, plans as resumable state, episodic memory. |
| **[Memory & Project Rules](docs/memory-and-rules.md)** | `CLAUDE.md` locations, `.claude/rules/`, auto memory, and encoding standing rules — e.g. "atomic commits, no co-author" — as instructions, settings, or hooks. |

> New here? Read **[Capabilities](docs/capabilities.md)** → **[Best Practices](docs/best-practices.md)** → **[The Workflow](docs/workflow.md)** → **[Planning](docs/planning.md)**, then set up via **[Setup](docs/setup.md)**.

---

## Credits

| Tool | Description | Link |
|------|-------------|------|
| Claude Code | Anthropic's official CLI for Claude | [anthropics/claude-code](https://github.com/anthropics/claude-code) |
| Claude Code Best Practice | Foundational patterns: subagents, skills, and the Research → Plan → Execute → Review → Ship loop | [shanraisshan/claude-code-best-practice](https://github.com/shanraisshan/claude-code-best-practice) |
| Superpowers | Skills plugin system for Claude Code | [obra/superpowers](https://github.com/obra/superpowers) |
| mattpocock/skills | Grilling, planning, implementation, and review skills (`grill-me`, `grill-with-docs`, `handoff`, `to-spec`, `implement`, `code-review`) | [mattpocock/skills](https://github.com/mattpocock/skills) |
| Graphify | Turns a repo (code, docs, media) into a persistent, queryable knowledge graph | [Graphify-Labs/graphify](https://github.com/Graphify-Labs/graphify) |
| Context7 | Live library documentation for Claude | [upstash/context7](https://github.com/upstash/context7) |
| Claude Plugins (official) | Official plugin marketplace: Context7, GitHub, Figma, skill-creator, and more | [anthropics/claude-plugins-official](https://github.com/anthropics/claude-plugins-official) |
| Model Context Protocol SDK | SDK for building MCP servers | [modelcontextprotocol/typescript-sdk](https://github.com/modelcontextprotocol/typescript-sdk) |
| ccstatusline | Claude Code status line integration | [sirmalloc/ccstatusline](https://github.com/sirmalloc/ccstatusline) |
| Caveman | Token compression plugin for Claude Code | [JuliusBrussee/caveman](https://github.com/JuliusBrussee/caveman) |
| Claude Code Unpacked | Interactive teardown of Claude Code's internals | [ccunpacked.dev](https://ccunpacked.dev/) |
