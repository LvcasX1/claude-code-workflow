# Setup

Everything needed to go from a clean machine to a fully configured agentic workflow: the CLI, plugins and skills, the grilling skills, integrations (MCP) for live context, the status line, commit attribution, and hooks.

For a guided install, run [`setup.sh`](../setup.sh) from the repo root (`./setup.sh --help` lists what it does). This document is the manual reference behind that script.

- [Claude Code CLI](#claude-code-cli)
- [Plugins](#plugins)
- [Superpowers Skills](#superpowers-skills)
- [mattpocock/skills](#mattpocockskills)
- [Caveman](#caveman)
- [Graphify](#graphify)
- [MCP Servers](#mcp-servers)
- [CCStatusLine](#ccstatusline)
- [Commit attribution](#commit-attribution)
- [Permissions, auto mode and sandbox](#permissions-auto-mode-and-sandbox)
- [Hooks](#hooks)
- [Mods](mods.md) (separate guide)

---

## Claude Code CLI

Claude Code is Anthropic's official CLI for running Claude as an interactive coding agent.

The recommended installation method is the native installer, which auto-updates in the background and requires no external dependencies.

**macOS, Linux, WSL:**

```bash
curl -fsSL https://claude.ai/install.sh | bash
```

**Windows (PowerShell):**

```powershell
irm https://claude.ai/install.ps1 | iex
```

**Windows (WinGet):**

```powershell
winget install Anthropic.ClaudeCode
```

**Homebrew (macOS/Linux):**

```bash
brew install --cask claude-code        # stable channel
brew install --cask claude-code@latest # latest channel
```

> npm (`npm install -g @anthropic-ai/claude-code@latest`, Node 22+) still works but doesn't auto-update — prefer the native installer. Never install with `sudo`. Homebrew and WinGet installs update through the package manager (`claude update` delegates to it).

Verify the installation:

```bash
claude --version
claude doctor        # install/config diagnostics (in-session: /doctor)
claude auth status   # signed in?
```

Start a session by running `claude` inside any project directory. Authentication is handled on first launch via a browser prompt (or `claude auth login`) — you need a Pro, Max, Team, or Enterprise account, or an API/cloud-provider key.

For full configuration options see the [Claude Code documentation](https://code.claude.com/docs/en/getting-started).

Claude Code stores persistent configuration in `~/.claude/settings.json`. This is where you set environment variables, default models, permission modes, and feature flags that apply across all sessions:

```json
{
  "model": "opus",
  "env": {
    "CLAUDE_CODE_SUBAGENT_MODEL": "haiku"
  },
  "attribution": { "commit": "", "pr": "", "sessionUrl": false },
  "statusLine": { "type": "command", "command": "npx -y ccstatusline@latest" }
}
```

Prefer model **aliases** (`opus`, `sonnet`, `haiku`, `fable`, `opusplan`, `opus[1m]`) over pinned IDs — aliases track the latest release, so settings don't go stale. See [Capabilities → model lineup](capabilities.md#the-model-lineup).

Settings layer from broadest to narrowest: managed (org) → `~/.claude/settings.json` (you) → `.claude/settings.json` (project, committed) → `.claude/settings.local.json` (project, gitignored, just you). Narrower wins. Use `/config` in a session for the common toggles.

---

## Plugins

A **plugin** is an installable bundle of skills, subagents, hooks, MCP servers, LSP servers, and output styles. It's the unit of distribution in Claude Code — most of what this guide installs is a plugin.

Plugins come from **marketplaces** (a git repo with a catalog). The official one, `claude-plugins-official`, is added automatically the first time you run Claude Code interactively.

```bash
claude plugin install superpowers@claude-plugins-official     # name@marketplace
claude plugin install caveman --marketplace JuliusBrussee/caveman  # adds the marketplace if missing
claude plugin marketplace add obra/superpowers-marketplace     # add a marketplace explicitly
claude plugin list                                             # installed (add --available --json to browse)
claude plugin update superpowers@claude-plugins-official
claude plugin disable <name>                                   # keep installed, stop loading
claude plugin details <name>                                   # components + projected token cost
```

`--scope user` (default) installs for you everywhere; `--scope project` records it in `.claude/settings.json` so teammates are prompted to install it too. Inside a session, `/plugin` opens an interactive browser. Restart the session after installing so the plugin loads.

> Run `claude plugin details <name>` before installing big plugins — every skill description and eagerly loaded MCP tool costs context on every turn.

---

## Superpowers Skills

Superpowers is a skills plugin for Claude Code. It installs a set of [skills](skills.md) — brainstorming, writing-plans, TDD, systematic debugging, code review, verification — plus a session-start hook that tells Claude to check for a relevant skill before acting. Skills fire automatically when the task matches, or explicitly via `/superpowers:<skill>`.

This is what makes the workflow reproducible. Without skills, Claude improvises. With skills, it follows the same disciplined process every time: brainstorm before building, write a plan before touching code, verify before claiming completion.

Install Superpowers via the Claude Code plugin manager:

```bash
claude plugin install superpowers@claude-plugins-official
```

Verify inside a session:

```
/skills
```

You should see the `superpowers:*` entries. Superpowers repo: [obra/superpowers](https://github.com/obra/superpowers). Its companion marketplace, `obra/superpowers-marketplace`, carries extras such as `episodic-memory` (search past sessions — see [Session Continuity](session-continuity.md#searching-past-conversations)).

> What a skill is, how to write your own, and how skills relate to subagents, MCP, and hooks: [Skills](skills.md). How Superpowers planning compares to native plan mode: [Planning](planning.md).

---

## mattpocock/skills

[mattpocock/skills](https://github.com/mattpocock/skills) is a second skill collection focused on the *thinking* phases of development — interrogating a plan before code is written, breaking specs into issues, and handing work off cleanly. It complements Superpowers rather than replacing it: Superpowers governs the execution discipline (TDD, verification, code review), while these skills sharpen the plan that execution runs against.

These are loose skills (not a plugin). Install with the `skills` CLI — it prompts you to pick which skills to add and links them into `~/.claude/skills/`:

```bash
npx skills@latest add mattpocock/skills
```

Select `/setup-matt-pocock-skills` during installation, then run it once inside a session. It asks which issue tracker you use (GitHub, Linear, or local files), your triage label conventions, and where documentation should live — wiring the rest of the collection to your project.

The skills used in this workflow:

| Skill | Type | Use |
|-------|------|-----|
| `grill-me` | user-invoked | Relentlessly interview you about a plan or design until every branch of the decision tree is resolved. Run it **after** producing a plan, before writing code. |
| `grill-with-docs` | user-invoked | Same grilling, but cross-checked against your project's existing domain model and documented decisions (CONTEXT.md, ADRs), and it updates that documentation inline as decisions crystallise. |
| `handoff` | user-invoked | Compact the current conversation into a handoff document another agent (or a future session) can pick up. See [Session Continuity](session-continuity.md). |
| `improve-codebase-architecture` | user-invoked | Scan the codebase for deepening/refactoring opportunities, informed by the domain language in CONTEXT.md, and present them as an HTML report. |
| `ask-matt` | user-invoked | Router: describe your situation and it tells you which skill in the collection fits. |
| `to-spec` | user-invoked | Turn the current conversation into a spec and publish it to your issue tracker. |
| `to-tickets` | user-invoked | Break a plan or spec into tracer-bullet tickets with blocking edges between them. |
| `implement` | user-invoked | Build from a spec or ticket, driving TDD and running `code-review` before each commit. |
| `wayfinder` | user-invoked | Plan large work as a shared map of decision tickets on the issue tracker. |
| `code-review` | model-invoked | Two-axis review (Standards and Spec) run as parallel sub-agents. Not the same as the built-in `/code-review` — see [Code Review](code-review-and-git.md#mattpocock-code-review-the-two-axis-review). |
| `diagnosing-bugs` | model-invoked | Disciplined loop for hard bugs: feedback → minimize → hypothesize → instrument → fix. |
| `resolving-merge-conflicts` | model-invoked | Work through merge/rebase conflicts hunk by hunk, by intent. |

Model-invoked skills load on their own when the task matches, or when you ask for them by name in plain language. User-invoked skills run as slash commands (`/to-spec`, `/implement 88`).

The collection moves fast — `/ask-matt` or the [repo README](https://github.com/mattpocock/skills) has the current full list.

The central idea behind `grill-me` is that *no one knows exactly what they want* until they are forced to defend each decision. Plan mode and Superpowers both produce a plan; grilling stress-tests it. See [Planning](planning.md#grilling-the-plan) for exactly where this slots into the loop.

---

## Caveman

Caveman is a token compression plugin that instructs Claude to respond in a stripped-down, high-density syntax — dropping articles, filler words, and pleasantries while preserving full technical accuracy. Real-world savings range from 22% to 87% per prompt. Code blocks, commit messages, and PR descriptions bypass the filter and remain in normal prose.

Install from its own marketplace (the `--marketplace` flag adds it first if needed):

```bash
claude plugin install caveman --marketplace JuliusBrussee/caveman
```

Toggle and tune it in-session:

```
/caveman lite|full|ultra      # set intensity
stop caveman                  # back to normal prose
```

Repo: [JuliusBrussee/caveman](https://github.com/JuliusBrussee/caveman)

---

## Graphify

[Graphify](https://github.com/Graphify-Labs/graphify) turns a folder of code, docs, papers, images, or video into a persistent knowledge graph. It extracts entities and relationships (AST for code, an LLM pass for prose), clusters them into communities, and writes three outputs to `graphify-out/`:

| Output | Use |
|--------|-----|
| `graph.json` | The queryable graph — what Claude traverses to answer questions |
| `GRAPH_REPORT.md` | Plain-language summary: god nodes, communities, surprising connections |
| `graph.html` | Interactive visualization for humans |

Every edge is tagged `EXTRACTED`, `INFERRED`, or `AMBIGUOUS`, so you can tell what was read directly from source and what was guessed.

Why it matters for agentic work: instead of Claude grepping and reading dozens of files to rebuild its mental model every session, it queries a map that already exists. The graph persists on disk, so the second session starts where the first one ended.

Install the CLI (Python package `graphifyy`), then copy the skill into Claude Code:

```bash
uv tool install graphifyy        # or: pipx install graphifyy
graphify install --platform claude
```

Build the graph once per repo, then query it:

```
/graphify                          # full pipeline on the current directory
/graphify --update                 # incremental: re-extract only changed files
/graphify query "how does auth reach the database?"
/graphify path "AuthModule" "Database"
/graphify explain "RateLimiter"
```

Keep it current and always on:

```bash
graphify hook install     # post-commit hook: rebuilds the graph after every commit (code only, no LLM)
graphify claude install   # writes a ## graphify section to CLAUDE.md so Claude checks the graph first
```

To expose the graph to other agents as tools (`query_graph`, `get_neighbors`, `shortest_path`, …), register it as an MCP server:

```bash
claude mcp add graphify -- graphify-mcp graphify-out/graph.json
```

Add `graphify-out/` to `.gitignore` unless you want to share the graph with the team — the post-commit hook ships a merge driver for teams that commit it.

See [The Workflow → Building Knowledge](workflow.md#building-knowledge) for where the graph fits in the loop.

---

## MCP Servers

An MCP (Model Context Protocol) server is a process that runs alongside Claude Code and exposes a set of callable tools over a standard protocol. Claude treats MCP tools the same way it treats built-in tools like `Read` or `Bash`: it decides when to call them, passes arguments, and incorporates the result into its reasoning. The difference is that MCP tools are domain-specific — you define exactly what they return and how.

From Claude's perspective, calling an MCP tool is no different from reading a file. From the developer's perspective, it means Claude gets precise, structured, on-demand information instead of having to discover it by reading code.

### MCP vs codebase reading

When Claude starts a task without an MCP, it discovers context by reading files: directory listings, source files, configuration, tests. This works, but it is expensive. For every file read, Claude consumes tokens on content that may be irrelevant to the task at hand.

A project MCP inverts this: instead of Claude reading broadly and filtering, it queries a server that returns exactly the fact it needs — an architecture summary, an owner, a list of relevant files — in one call.

The difference compounds on larger codebases and multi-step tasks:

| Task | Without MCP (codebase read) | With project MCP |
|------|-----------------------------|------------------|
| Identify the entry point for the payments module | Read 8–15 files to trace imports and find the handler | 1 tool call: `get_project_info({ section: "architecture" })` |
| List all chain definitions in the project | Recursive directory walk + filter | 1 tool call: `find_files({ directory: "src/chains", extension: ".py" })` |
| Find the on-call contact before escalating a bug | Search `CODEOWNERS`, `README`, Slack docs | 1 tool call: `get_project_info({ section: "team" })` |
| Understand the dependency constraints before adding a package | Read `pyproject.toml`, `requirements.txt`, inline comments | 1 tool call: `get_project_info({ section: "dependencies" })` |

Approximate token impact on a 50k-line Python monorepo:

| Scenario | Tokens consumed (input) | Latency |
|----------|------------------------|---------|
| Claude reads codebase to orient before a feature task | 18,000 – 40,000 | 25 – 60 s |
| Claude calls project MCP for the same orientation | 400 – 800 | 1 – 3 s |
| Claude reads files to find all chain definitions | 6,000 – 12,000 | 10 – 20 s |
| Claude calls `find_files` via MCP | 200 – 400 | < 1 s |

These are illustrative estimates based on typical file sizes and tool call overhead. Actual numbers vary by codebase structure, model, and task complexity. The key property is that MCP queries scale with the answer, not with the size of the codebase.

The secondary benefit is accuracy. When Claude reads source files to extract facts like ownership or architectural intent, it infers — and inference can be wrong. An MCP tool returns the authoritative value defined by the team, not Claude's interpretation of a comment in a file that may be out of date.

### MCPs used in this workflow

The popular integrations now ship as **official plugins** that bundle a remote (HTTP) MCP server. Prefer the plugin: one command, auto-updates, OAuth sign-in through `/mcp`, and no API key pasted into a config file.

| Integration | Install | Auth |
|-------------|---------|------|
| [Context7](https://github.com/upstash/context7) — live, version-accurate library docs | `claude plugin install context7@claude-plugins-official` | None needed; optional API key raises rate limits |
| [GitHub](https://github.com/github/github-mcp-server) — issues, PRs, repos | `claude plugin install github@claude-plugins-official` | `GITHUB_PERSONAL_ACCESS_TOKEN` in your shell env (e.g. `export GITHUB_PERSONAL_ACCESS_TOKEN="$(gh auth token)"`) |
| [Figma](https://github.com/figma/mcp-server-guide) — design files, components, variables | `claude plugin install figma@claude-plugins-official` | OAuth via `/mcp` |
| Linear — issues, projects | `claude plugin install linear@claude-plugins-official` | OAuth via `/mcp` |
| Notion — pages, databases | `claude plugin install notion@claude-plugins-official` | OAuth via `/mcp` |
| [Coda](https://github.com/orellazri/coda-mcp) — docs, tables, rows | `claude mcp add` (below) | Coda API token |

Browse the rest with `claude plugin list --available --json` or `/plugin` → Discover.

Context7 example using the same section-focused query pattern as the project MCP:

```
use context7 to get the LangChain LCEL interface documentation, focusing on the pipe operator and chain composition
```

Context7 exposes two tools: `resolve-library-id` to identify the library and `query-docs` to fetch the relevant section. Claude calls them in sequence and proceeds with accurate, version-matched API references — one tool call instead of Claude inferring from stale training data.

| Step | Without Context7 | With Context7 |
|------|-----------------|---------------|
| Get current LCEL chain composition API | Claude uses training data (may be stale) or you paste docs manually | 1 tool call, live docs fetched at query time |
| Resolve correct method signatures for the installed version | Guess from training data or read source in `site-packages` | Context7 matches docs to the library version in use |
| Implement without hallucinating deprecated methods | Not guaranteed | Accurate: docs reflect the actual current API |

### Adding an MCP server by hand

When there's no plugin, register the server yourself. Remote servers use the `http` transport (`sse` is deprecated); local ones use `stdio`.

```bash
# Remote, OAuth (sign in afterwards with /mcp)
claude mcp add --transport http figma https://mcp.figma.com/mcp

# Remote, token header
claude mcp add --transport http github https://api.githubcopilot.com/mcp/ \
  --header "Authorization: Bearer $GITHUB_PERSONAL_ACCESS_TOKEN"

# Local stdio process with a secret in its environment
claude mcp add --scope user -e API_KEY="$CODA_API_KEY" coda -- npx -y coda-mcp@latest

# Whole config as JSON
claude mcp add-json my-server '{"type":"http","url":"https://example.com/mcp"}'
```

Everything after `--` is the server's own command line. Options for `claude mcp add` go *before* the name.

> Secrets passed with `-e`/`--header` are stored in plain text in `~/.claude.json`. For shared configs use `${VAR}` expansion in `.mcp.json` (below) and keep the value in your environment.

### Local Custom MCP

A local MCP gives Claude access to project-specific context, internal tools, or domain knowledge that no public server provides. The setup section of this repo includes an example implementation with `get_project_info` and `find_files` tools — see [Creating Your Own MCP](creating-mcp.md) for the full TypeScript implementation.

Register a local MCP by pointing Claude at the compiled server entry point:

```bash
claude mcp add my-local-mcp -- node /path/to/my-mcp/dist/index.js
```

Or add it to your Claude config directly:

```json
{
  "mcpServers": {
    "my-local-mcp": {
      "command": "node",
      "args": ["/path/to/my-mcp/dist/index.js"]
    }
  }
}
```

### Remote MCPs

Remote MCPs connect Claude to cloud services (GitHub, Slack, Jira, etc.) over HTTP. Most handle OAuth: add the server, then run `/mcp` in a session (or `claude mcp login <name>`) to sign in.

```bash
claude mcp add --transport http my-remote-mcp https://my-mcp-host.example.com/mcp
```

List all registered MCPs and their status:

```bash
claude mcp list
```

### Project-scoped MCP Configuration with `.mcp.json`

The `claude mcp add` command registers MCPs globally in your user config. For project-specific MCPs that should be available to every developer who clones the repository — without requiring manual registration — use a `.mcp.json` file at the repository root.

Claude Code detects `.mcp.json` automatically when starting a session in that directory and makes all servers defined in it available for that session. This is the recommended approach for local MCPs tied to a specific project.

Create `.mcp.json` at the root of the repository:

```json
{
  "mcpServers": {
    "project-context": {
      "command": "node",
      "args": ["./mcp/dist/index.js"]
    },
    "context7": {
      "type": "http",
      "url": "https://mcp.context7.com/mcp",
      "headers": { "CONTEXT7_API_KEY": "${CONTEXT7_API_KEY}" }
    },
    "github": {
      "type": "http",
      "url": "https://api.githubcopilot.com/mcp/",
      "headers": { "Authorization": "Bearer ${GITHUB_TOKEN}" }
    }
  }
}
```

Key points about `.mcp.json`:

- **Scope**: applies only to sessions started in the directory containing the file. Global MCPs registered via `claude mcp add` remain active alongside it.
- **Environment variables**: use `${VAR_NAME}` (or `${VAR_NAME:-default}`) syntax to reference shell environment variables. Secrets are never hardcoded in the file.
- **Version control**: commit `.mcp.json` to the repository so all contributors get the same MCP setup. Add a `.env.example` listing required environment variables so developers know what to set locally.
- **Local MCP paths**: use relative paths (e.g., `./mcp/index.js`) so the config works on any machine after cloning.

A matching `.env.example` for the config above:

```bash
# .env.example
GITHUB_TOKEN=your_github_personal_access_token_here
CONTEXT7_API_KEY=your_context7_api_key_here
```

### MCP scopes: repo-specific, monorepo, and global

Every MCP server is registered at one of **three scopes**. The scope decides *which projects the server loads in* and *whether it's shared with your team* — and getting it right is how you keep a server from loading where it isn't wanted.

| Scope | Loads in | Shared with team | Stored in | Add with |
|-------|----------|------------------|-----------|----------|
| **`local`** (default) | Current project only | No (private to you) | `~/.claude.json`, keyed by project path | `claude mcp add <name> -- <cmd>` |
| **`project`** | Current project only | Yes, via version control | `.mcp.json` in project root | `claude mcp add --scope project <name> -- <cmd>` |
| **`user`** | **All** your projects | No (private to you) | `~/.claude.json` | `claude mcp add --scope user <name> -- <cmd>` |

> Naming note: in older versions `local` was called `project` and `user` was called `global`. The flags above are current.

Map that to what you actually want:

- **Repo-specific, just for you** → `local` (the default). A local server added while inside `/path/to/api` is stored under *that path* in `~/.claude.json`, so it never appears in your other projects.
- **Repo-specific, shared with the team** → `project`. Writes a `.mcp.json` you commit; everyone who clones the repo gets it (after approving — see below).
- **Global, every project** → `user`. Best for personal utilities you use everywhere (a scratch DB, a notes server). Use sparingly: a user-scoped server loads in *every* session, so a heavy one is the most common cause of "MCPs eating context everywhere."

```bash
# Repo-specific, private to you (default)
claude mcp add db -- npx -y @bytebase/dbhub --dsn "$LOCAL_DSN"

# Repo-specific, shared with the team (writes .mcp.json)
claude mcp add --scope project --transport http github https://api.githubcopilot.com/mcp/

# Global, available in all your projects
claude mcp add --scope user --transport http context7 https://mcp.context7.com/mcp
```

**Precedence when the same name exists in more than one scope:** `local` → `project` → `user` (highest first). Claude connects to the server *once*, using the highest-precedence definition; fields are **not** merged across scopes. This lets a repo override a global server by defining a `local` or `project` server with the same name.

#### Monorepos

Two facts drive monorepo setups:

1. **`.mcp.json` is read from the project root** — the directory you start `claude` in.
2. **`local`-scoped servers are keyed by project path** in `~/.claude.json`.

That gives you clean per-package isolation without extra config:

- **Shared across the whole monorepo** → a single `.mcp.json` at the monorepo root (start `claude` from the root), or `user` scope.
- **Specific to one package** → either commit a `.mcp.json` inside that package directory and launch `claude` from there, **or** `cd` into the package and add the server at `local` scope — it's automatically bound to that package's path and won't load when you work in a sibling package.

```bash
# Package-specific server, isolated to packages/api by path
cd packages/api
claude mcp add api-fixtures -- node ./scripts/fixtures-mcp.js
# Working in packages/web later? api-fixtures is not registered there.
```

For a server that's shared at the root but unwanted in a particular package, disable it per-package with `disabledMcpjsonServers` (next section) rather than removing it globally.

### Managing MCP servers

```bash
claude mcp list                     # all servers + connection status
claude mcp get <name>               # details for one server
claude mcp remove <name>            # unregister a server entirely
claude mcp reset-project-choices    # forget approvals/rejections for .mcp.json servers
claude mcp login <name>             # OAuth sign-in for an HTTP server
```

Inside a session, `/mcp` shows connected servers, their tools, and handles OAuth sign-in.

**Approval of project servers.** For security, Claude Code prompts before using `project`-scoped servers from a `.mcp.json` (so cloning a repo can't silently run someone's server). Until approved they show as `⏸ Pending approval` in `claude mcp list` and **their tools don't load**. Approve them interactively, or pre-approve in `settings.json` (below). Reset your choices with `claude mcp reset-project-choices`.

### Keeping MCPs out of startup context

The concern — "servers loading at startup and eating context" — is mostly handled for you, with a few levers when it isn't.

**Tool Search (on by default) is the main defense.** With it enabled, only tool *names* and short server instructions load at session start; the full tool definitions are deferred and fetched on demand via the `ToolSearch` tool (see [Capabilities → ToolSearch](capabilities.md#toolsearch-and-deferred-tools)). Adding more servers therefore has minimal startup cost — only the tools Claude actually uses enter context. Control it with the `ENABLE_TOOL_SEARCH` environment variable:

| Value | Behavior |
|-------|----------|
| unset / `true` (default) | Defer all MCP tool definitions; discover on demand |
| `auto` | Load schemas upfront if they fit within ~10% of the context window, defer the rest |
| `auto:N` | Same, with a custom percentage `N` (0–100) |
| `false` | Disable — load all tool schemas upfront (the old behavior; most context-hungry) |

Leave it on. The opposite knob, **`alwaysLoad: true`** on a server's config, *forces* all that server's tools into startup context **and** blocks startup until the server connects — use it only for a couple of tools needed on literally every turn.

**To stop specific servers from loading at all**, control them in `settings.json` (`.claude/settings.json` for one repo, `~/.claude/settings.json` globally):

```json
{
  "enableAllProjectMcpServers": false,
  "enabledMcpjsonServers": ["github"],
  "disabledMcpjsonServers": ["filesystem", "heavy-analytics"]
}
```

| Key | Type | Effect |
|-----|------|--------|
| `enableAllProjectMcpServers` | boolean | Auto-approve *all* `.mcp.json` servers (skip the prompt) |
| `enabledMcpjsonServers` | string[] | Approve only these named `.mcp.json` servers |
| `disabledMcpjsonServers` | string[] | Reject these named `.mcp.json` servers — they won't connect or load |

So, the practical recipe for "load a few, deactivate the rest":

- **A server you never want anywhere** → `claude mcp remove <name>`.
- **A `.mcp.json` server unwanted in this repo (or this monorepo package)** → add its name to `disabledMcpjsonServers` in that scope's `settings.json`. It stays in the committed `.mcp.json` for teammates but won't load for you.
- **Approve only a subset of a repo's servers** → set `enabledMcpjsonServers` to the few you want and leave the rest unapproved.
- **A global (`user`) server that's only occasionally useful** → demote it to `local`/`project` scope so it stops loading in every project, and re-add it where needed.

Finally, MCP **output** (not startup) is capped separately: Claude warns past 10,000 tokens of tool output and truncates at a 25,000-token default. Raise it per session with `MAX_MCP_OUTPUT_TOKENS` if a server returns large payloads you actually need.

> Full reference: [Connect Claude Code to tools via MCP](https://code.claude.com/docs/en/mcp) · [Settings](https://code.claude.com/docs/en/settings).

---

## CCStatusLine

CCStatusLine is a status line integration that surfaces Claude Code session state directly in your terminal prompt. It shows the active model, current and remaining context window, and git state — removing the need to switch windows to check what Claude is doing mid-session.

Repo: [sirmalloc/ccstatusline](https://github.com/sirmalloc/ccstatusline)

No global install needed — point the `statusLine` setting in `~/.claude/settings.json` at it and `npx` (or `bunx`) fetches it:

```json
{
  "statusLine": { "type": "command", "command": "npx -y ccstatusline@latest", "padding": 0 }
}
```

Run `npx -y ccstatusline@latest` in a normal terminal to open its interactive layout editor. The layout used in this workflow is at [`config/ccstatusline.json`](../config/ccstatusline.json) — copy it to `~/.config/ccstatusline/settings.json` (`setup.sh` does both steps).

> `/statusline` in a session is a different thing: it asks Claude to *write you a custom* status-line script. Use it if you'd rather not depend on ccstatusline.

```json
{
  "version": 3,
  "lines": [[
    { "type": "git-root-dir",      "color": "brightWhite" },
    { "type": "separator" },
    { "type": "git-branch",        "color": "brightYellow" },
    { "type": "separator" },
    { "type": "git-insertions",    "color": "brightGreen" },
    { "type": "custom-text",       "customText": " " },
    { "type": "git-deletions",     "color": "hex:f7768e" },
    { "type": "separator" },
    { "type": "custom-text",       "customText": "Current Ctx: " },
    { "type": "context-length",    "color": "brightCyan",  "rawValue": true },
    { "type": "separator" },
    { "type": "custom-text",       "customText": "Remaining Ctx: " },
    { "type": "context-percentage","color": "brightGreen", "rawValue": true, "metadata": { "inverse": "true" } },
    { "type": "separator" },
    { "type": "model",             "color": "cyan",        "rawValue": true }
  ]],
  "flexMode": "full-minus-40",
  "compactThreshold": 60,
  "colorLevel": 3
}
```

What each segment shows:

| Segment | Description |
|---------|-------------|
| `git-root-dir` | Repository name — confirms which project Claude is working in |
| `git-branch` | Current branch |
| `git-insertions` / `git-deletions` | Lines added and removed since the last commit — a live diff summary |
| `context-length` | Raw token count of the current context window |
| `context-percentage` (inverse) | Remaining context as a percentage — counts down as the session grows |
| `model` | The active Claude model for the session |

`flexMode: "full-minus-40"` keeps the status line 40 characters shorter than the terminal width, leaving room for the shell prompt. `compactThreshold: 60` collapses to a shorter format on narrow terminals.

---

## Commit attribution

By default Claude Code appends a `Co-Authored-By: Claude …` trailer to commits and a "Generated with Claude Code" footer to PRs. Turn them off natively in `~/.claude/settings.json` (or a project's `.claude/settings.json`):

```json
{
  "attribution": { "commit": "", "pr": "", "sessionUrl": false }
}
```

An empty string hides that line; `sessionUrl: false` drops the session link. The old `includeCoAuthoredBy` setting is deprecated and ignored once `attribution` is set. For the full "atomic, no co-author" rule — and a git hook that enforces it regardless of tool — see [Memory & Rules](memory-and-rules.md#worked-example-atomic-commits-no-co-authoring).

---

## Permissions, auto mode and sandbox

Auto mode is the default permission mode: a classifier approves safe actions and blocks risky ones you didn't ask for. Set it up once, in this order (each step is explained in [Best Practices → Approving](best-practices.md#2-approving-auto-mode-deny-rules-sandbox-cloud)):

```bash
/permissions            # remove old broad allow rules; see "Recently blocked"
/auto-mode-setup        # draft autoMode trust lists (read before accepting)
claude auto-mode critique
/sandbox                # OS-level limits on files, folders and hosts for Bash
```

Then commit team deny rules for secrets and irreversible commands in `.claude/settings.json` (`Read(/.env)`, `Bash(git * --hard*)`, `Bash(gh pr merge *)`, …) and keep personal ones (`Read(~/.ssh/**)`, `Read(~/.aws/**)`, `permissions.ask` for `Bash(git push *)`) in `~/.claude/settings.json`.

---

## Hooks

Hooks are handlers that Claude Code executes automatically at specific points in the session lifecycle — session start, prompt submit, before or after a tool call, when Claude stops, when a subagent finishes, when a file changes, and more (30+ events). They run outside Claude's context and can block, modify, or log activity without consuming tokens. Handler types: `command` (shell), `http` (POST to a URL), `mcp_tool`, `prompt` (a quick model check), and `agent` (a subagent verifier).

Hooks are the only reliable way to enforce a rule *every single time* — Claude follows instructions in `CLAUDE.md` most of the time, but a hook runs deterministically because the harness executes it, not the model. See [Memory & Rules](memory-and-rules.md) for when to encode a rule as memory, as a `CLAUDE.md` instruction, or as a hook.

Common uses in this workflow:

| Hook event | Use |
|------------|-----|
| `PreToolUse` (Bash) | Block dangerous commands before they run |
| `PostToolUse` (Edit, Write) | Format/lint every file Claude just wrote |
| `SessionStart` | Inject context (current ticket, recent deploys) at session start |
| `Stop` | Send a desktop notification when Claude finishes a long task |
| `TeammateIdle` | Quality gate — block a teammate from going idle until a test passes |
| `TaskCompleted` | Prevent task completion until a required check has run |

Hooks are configured in `settings.json` under the `hooks` key (or interactively with `/hooks`). A command hook receives the event as **JSON on stdin** — `tool_name`, `tool_input` (e.g. `tool_input.file_path`, `tool_input.command`), `session_id`, `cwd` — so read it with `jq`:

```json
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Edit|Write",
        "hooks": [
          {
            "type": "command",
            "command": "jq -r '.tool_input.file_path' | grep '\\.py$' | xargs -r ruff check --fix"
          }
        ]
      }
    ],
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "osascript -e 'display notification \"Session complete\" with title \"Claude Code\"'"
          }
        ]
      }
    ]
  }
}
```

Exit codes: `0` = proceed (stdout may be parsed as JSON for finer control); `2` = **block** the action and feed stderr back to Claude; any other non-zero = non-blocking error shown to you, action proceeds. That last case bites on `Stop` hooks: a test runner that fails with exit `1` counts as a broken hook, so Claude finishes anyway. Convert failures to `2` (`npm test >&2 || { echo "Tests failed"; exit 2; }`). Hooks are cancelled after ten minutes unless you set a `timeout`. A full Stop-hook gate around `scripts/check.sh` is in [Best Practices → Run your checks in a hook](best-practices.md#run-your-checks-in-a-hook). Use `${CLAUDE_PROJECT_DIR}` to reference scripts in the repo (`"command": "${CLAUDE_PROJECT_DIR}/.claude/hooks/lint.sh"`).

> The `hookify` plugin (`claude plugin install hookify@claude-plugins-official`) writes hooks from plain-language rules, and the built-in `update-config` skill does the same when you say "from now on, whenever X…".

Full hook reference: [Claude Code hooks documentation](https://code.claude.com/docs/en/hooks)
