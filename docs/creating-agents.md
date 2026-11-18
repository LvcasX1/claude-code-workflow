# Creating Agents by Repo

An agent in this workflow is a specialized Claude invocation configured with a specific role, set of tools, and scope of authority. Rather than using a generic Claude session for every task, you create a purpose-built agent for each repository or domain. (For where agents sit relative to skills, MCP, and hooks, see [Skills → Skills vs subagents, MCP, and hooks](skills.md#skills-vs-subagents-mcp-and-hooks).)

Agents are defined as Markdown files with YAML frontmatter stored in `.claude/agents/`. Committing that directory makes the agents available to everyone who clones the repository — no manual registration required.

- [How to Create an Agent](#how-to-create-an-agent)
- [Example: Python LangChain Expert Agent](#example-python-langchain-expert-agent)
- [Model, effort, and isolation](#model-effort-and-isolation)

---

## How to Create an Agent

The fastest way is to ask Claude inside a session — it writes the file for you:

```
> Create a project subagent in .claude/agents/ that reviews SQL migrations for locking issues. Read-only tools, sonnet.
```

Or create the file directly. Project agents live in `.claude/agents/<name>.md` (commit them); personal ones in `~/.claude/agents/`; plugins can ship them too. `/agents` lists what's loaded. The structure:

```markdown
---
name: <agent-name>
description: <one-line description — used by the orchestrator to decide when to dispatch this agent>
tools: Read, Write, Edit, Bash, Grep, Glob
model: sonnet
---

## Role
<One paragraph: what this agent does, what it does not do, and its primary goal>

## Domain Knowledge
<Key facts about the codebase, architecture, conventions, or domain that Claude needs
to do its job correctly — things not obvious from reading the code>

## Workflow Rules
<Required steps before committing, testing conventions, lint requirements, etc.>

## Do Not Modify
<Files, directories, or systems that are off-limits>
```

The frontmatter controls dispatch and execution. The `description` field is what the orchestrator reads when deciding which subagent to invoke — write it as a capability statement with trigger phrases ("Use when…"), not a title. The body is the agent's system prompt, read at the start of every invocation.

Frontmatter fields worth knowing:

| Field | Purpose |
|-------|---------|
| `tools` / `disallowedTools` | Allow-list or deny-list of tools (omit `tools` to inherit all) |
| `model` | `haiku`, `sonnet`, `opus`, `fable`, a full ID, or `inherit` (default) |
| `effort` | Reasoning depth: `low` … `max` |
| `permissionMode` | e.g. `plan` for a read-only planner, `acceptEdits` for an implementer |
| `skills` | Skills preloaded into the agent's context at start |
| `mcpServers` | MCP servers scoped to this agent only (kept out of the main context) |
| `hooks` | Hooks active only while this agent runs |
| `memory` | Persistent per-agent memory: `user`, `project`, or `local` |
| `isolation: worktree` | Run in its own git worktree |
| `background` | Always run in the background |
| `maxTurns` | Hard cap on agent turns |
| `color` | Color in the UI |

---

## Example: Python LangChain Expert Agent

Saved as `.claude/agents/langchain-expert.md`:

```markdown
---
name: langchain-expert
description: Implements, debugs, and refactors LangChain chains, agents, tools, and memory components using the LCEL interface
tools: Read, Write, Edit, Bash, Grep, Glob
model: sonnet
mcpServers:
  - context7
skills:
  - superpowers:test-driven-development
---

## Role
You are a Python developer specializing in LangChain-based applications. Your job is to
implement, debug, and refactor chains, agents, tools, and memory components. You do not
modify deployment configuration, Docker files, or CI pipelines.

## Domain Knowledge
- This project uses LangChain with the LCEL (LangChain Expression Language) interface.
  All chains must be composed with the pipe operator (|), not the legacy LLMChain class.
- The LLM client is initialized once in src/llm.py and imported everywhere else.
  Never instantiate ChatOpenAI or ChatAnthropic directly in chain files.
- Prompt templates live in src/prompts/. Add new templates there; do not define them
  inline inside chain functions.
- All tools registered with an agent must inherit from BaseTool and live in src/tools/.
- Conversation history: use RunnableWithMessageHistory wrapping a create_history_aware_retriever
  + create_retrieval_chain pipeline. Do not use ConversationBufferWindowMemory or
  ConversationalRetrievalChain — both are removed in LangChain v1.

## Workflow Rules
1. Before implementing any chain or agent, query context7 for the current LangChain and
   LangGraph API to avoid relying on deprecated interfaces.
2. Confirm the LCEL pipe operator interface is used — never the legacy LLMChain class.
3. Run the type checker before marking a task complete:
   mypy src/
4. Run the linter and auto-fix:
   ruff check src/ --fix
5. Run the test suite:
   pytest tests/ -v
6. All new public functions must have a docstring and type annotations.

## Do Not Modify
- docker-compose.yml
- .github/
- pyproject.toml (dependency changes require a separate task and human approval)
```

With this file committed, any Claude Code session in the repository can dispatch to `langchain-expert` as a subagent, or the orchestrator will invoke it automatically when a task matches its description.

---

## Model, effort, and isolation

A few frontmatter fields tune *how* the agent runs:

The `model` field sets the model; `effort` controls reasoning depth independently:

```yaml
---
name: architect
description: Designs system architecture and evaluates trade-offs for complex tasks
model: opus
effort: max
---
```

Subagents can run in isolated git worktrees so their changes do not affect the working tree until merged ([why this matters](capabilities.md#worktree-isolation)):

```yaml
---
name: refactor-agent
description: Performs large-scale refactors in an isolated branch
model: sonnet
isolation: worktree
---
```

For how the model is resolved across env vars, invocation parameters, and this field, see [The Workflow → Model selection per task](workflow.md#model-selection-per-task).
