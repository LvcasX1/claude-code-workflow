# Memory & Project Rules

How to make a rule *stick* — like "every commit must be atomic, short, and have no co-author line." There are three places a rule can live, and they trade off **reach** against **reliability**. Picking the wrong one is why rules get ignored.

- [Three places a rule can live](#three-places-a-rule-can-live)
- [How to write a memory rule](#how-to-write-a-memory-rule)
- [Worked example: atomic commits, no co-authoring](#worked-example-atomic-commits-no-co-authoring)
- [Making it deterministic with a hook](#making-it-deterministic-with-a-hook)
- [Writing good rules](#writing-good-rules)
- [Decision guide](#decision-guide)

---

## Three places a rule can live

| Where | Scope | Reliability | Good for |
|-------|-------|-------------|----------|
| **`CLAUDE.md`** | One repo (or all, from `~/.claude/CLAUDE.md`), every session | High (always in context) but model *follows*, can lapse | What the code can't show: the test command, do-not-touch areas, external constraints |
| **Auto memory** | One project, written by Claude | Medium (index loaded each session, details recalled) | Learned preferences, corrections, project facts |
| **Hook / setting** | Wherever configured | Deterministic — the harness runs it, not the model | Hard rules that must hold *every single time* |

### Where `CLAUDE.md` files live

| File | Scope |
|------|-------|
| `~/.claude/CLAUDE.md` | You, every project |
| `./CLAUDE.md` or `./.claude/CLAUDE.md` | The repo — commit it |
| `./CLAUDE.local.md` | The repo, just you — gitignore it |
| `.claude/rules/*.md` | Modular rules; add `paths:` frontmatter (e.g. `paths: ["src/api/**"]`) to load a rule only when working on matching files |
| `AGENTS.md` | Also read, so one file can serve several agent tools |

Files are discovered walking up from the working directory, and a `CLAUDE.md` can pull in others with `@path/to/file.md` imports. Edit them in-session with `/memory`.

The crucial distinction: **`CLAUDE.md` and memory are instructions Claude reads and usually obeys. A hook, a deny rule or a CI check is enforced outside the model, so it cannot be skipped.** If a rule is a strong preference, an instruction is enough. If it must be guaranteed, you need one of those.

### What belongs in `CLAUDE.md` now

Current models need fewer instructions, and emphatic old ones can push them off track ([Best Practices → Steering](best-practices.md#1-steering-remove-unnecessary-instructions)). Run **`/doctor prompt-audit`** to check `CLAUDE.md` and skills against the current model; it proposes removals and changes nothing until you agree. `/context` shows how much space the files take.

| Keep | Remove |
|------|--------|
| What Claude can't see in the code (a legacy service, an external constraint) | Folder tours and stack descriptions |
| The exact test command | "Think hard" / "be thorough": set `/effort` instead |
| Each rule's *why* | `IMPORTANT` / `MUST` in capitals |
| One plain sentence for each enforced rule (auto mode and Project threads read it) | Step-by-step procedures: make them a [skill](skills.md) |
| | Fixes for an older model's mistakes |
| | Anything a linter or hook can check |

---

## How to write a memory rule

**Auto memory** is a persistent, file-based store Claude maintains itself under `~/.claude/projects/<project>/memory/`. It saves corrections and preferences as it learns them; the index (`MEMORY.md`, first ~200 lines) loads every session. Turn it off with `"autoMemoryEnabled": false` in settings. The simplest way to add a rule is to tell Claude in plain language:

```
Remember: all commits must be atomic, short and concise, no co-authoring line.
```

Claude writes it to a memory file and indexes it. Each memory is one fact in its own file with frontmatter, plus a one-line pointer in `MEMORY.md` (the index loaded each session). A `feedback`-type memory — guidance on *how you want Claude to work* — looks like this:

```markdown
---
name: atomic-commits
description: Commit style — atomic, short, no co-author line
metadata:
  type: feedback
---

All commits must be atomic (one logical change each), with short, concise
messages. Do NOT add a "Co-Authored-By" / "Generated with Claude Code" trailer.

**Why:** keeps `git log` a clean, reviewable history and keeps authorship honest.
**How to apply:** one change per commit; imperative subject ≤ ~50 chars; body only
when the *why* isn't obvious; never append co-author or tool-attribution trailers.

Related: [[branch-naming]]
```

Key points about memory entries:

- **One fact per file.** Don't cram unrelated rules together.
- **`type: feedback`** for "how to work" rules; `user` for who you are; `project` for ongoing work; `reference` for links.
- **Include the *why*.** A rule with a reason survives edge cases better than a bare command.
- **Link related rules** with `[[name]]`.

> Memory is recalled *when relevant*, not injected on every turn. For a rule you want present in **every** session of a given repo, also (or instead) put it in that repo's `CLAUDE.md`.

---

## Worked example: atomic commits, no co-authoring

This exact rule is a good case study because it benefits from **all four** layers, depending on how strict you need to be.

### Layer 1 — `CLAUDE.md` (per-repo, recommended baseline)

Add to the repo's `CLAUDE.md` so it's in context every session:

```markdown
## Commit rules
- One logical change per commit. No "WIP" or "misc fixes" commits.
- Subject: imperative mood, ≤ 50 chars. Body only to explain *why*.
- Do NOT add a "Co-Authored-By" or "Generated with Claude Code" trailer.
```

### Layer 2 — Memory (cross-repo, your default everywhere)

If you want this in *every* project without editing each `CLAUDE.md`, save it as the `feedback` memory shown above. It'll be recalled whenever you're committing.

### Layer 3 — Setting (deterministic, native)

The co-author trailer and PR footer are added by Claude Code itself, so switch them off at the source in `~/.claude/settings.json`:

```json
{ "attribution": { "commit": "", "pr": "", "sessionUrl": false } }
```

This is harness behavior, not an instruction — it holds every time.

### Layer 4 — Git hook (deterministic, tool-agnostic)

If "no AI co-author line" must be *guaranteed* no matter which tool or person writes the commit, enforce it in git. A `commit-msg` hook that strips the trailer:

```bash
#!/usr/bin/env bash
# .git/hooks/commit-msg  (or a tracked hooks dir via core.hooksPath)
# Strip AI co-author / tool-attribution trailers before the commit lands.
sed -i.bak -E '/^Co-Authored-By:.*(Claude|anthropic\.com)/Id; /Generated with \[?Claude Code/d' "$1"
rm -f "$1.bak"
```

Make it executable (`chmod +x`). [`setup.sh`](../setup.sh) installs layers 1–4 for you (layer 1 globally, layer 4 in the current repo).

> The repo documents this discipline in [Code Review & Git Flow](code-review-and-git.md); a [`/ship-pr` skill](skills.md#example-a-ship-pr-skill) can bake the same rules into your PR flow.

---

## Making it deterministic with a hook

A general principle, and the single most common mistake with rules: **anything phrased as "from now on, always / never / whenever X" is asking for deterministic behavior, and the model can't guarantee it — only the harness can.** Those belong in [hooks](setup.md#hooks) in `settings.json`, not in memory.

Examples that *must* be hooks, not memory:

| Desired rule | Mechanism |
|--------------|-----------|
| "Run the linter before every file write" | `PreToolUse` hook on `Edit`/`Write` |
| "Never add Claude's co-author trailer" | `attribution` setting |
| "Never let *any* commit keep an AI co-author trailer" | `commit-msg` git hook |
| "Block task completion until tests pass" | `TaskCompleted` hook, or a `Stop` hook that exits `2` while `scripts/check.sh` fails |
| "Notify me when a long task finishes" | `Stop` hook |
| "Never read `.env`" / "never force-push" | `permissions.deny` rule (`Read(/.env)`, `Bash(git * --hard*)`) |
| "Never let the tests be weakened to pass" | Deny rule `Edit(/tests/acceptance/**)` + CODEOWNERS + branch protection |

The test for whether something needs an enforced rule: **if Claude gets it wrong once, can you take it back?** Wrong code can be reverted, so leave it to the model. Lost uncommitted work or a leaked key can't: make it a deny rule. The full deny-rule and sandbox setup is in [Best Practices → Approving](best-practices.md#2-approving-auto-mode-deny-rules-sandbox-cloud).

Examples that are fine as memory / `CLAUDE.md` instructions (preferences, not guarantees):

| Desired rule | Mechanism |
|--------------|-----------|
| "Prefer atomic commits with short messages" | `CLAUDE.md` + memory |
| "Use async/await, not callbacks" | `CLAUDE.md` |
| "I like terse, caveman-style answers" | memory (`feedback`) |

The `update-config` skill can set up hooks for you when you describe an automated behavior.

---

## Writing good rules

- **Be specific and testable.** "Good commits" is unenforceable; "≤ 50-char imperative subject, one logical change, no co-author trailer" is.
- **State the why.** Rules with rationale generalize to cases you didn't enumerate.
- **Don't duplicate the repo.** Don't memorize things already obvious from the code, `CLAUDE.md`, or git history. If asked to remember something obvious, capture *what was non-obvious about it* instead.
- **Prune.** Wrong or stale rules are worse than none — delete them.
- **Match reach to reliability.** Preference → instruction (`CLAUDE.md`/memory). Guarantee → hook.

---

## Decision guide

```
Mistake can't be undone (secrets, lost work)?    → Deny rule in .claude/settings.json (+ sandbox)
Rule must hold EVERY time, no exceptions?        → Setting or hook (settings.json / git hook / CI)
Rule is a strong preference for THIS repo?       → CLAUDE.md
Rule is how YOU like to work, everywhere?        → Memory (feedback type)
One-off for this task only?                      → Just say it in the prompt
```

For the atomic-commit example: put it in `CLAUDE.md` as the baseline, add it to `~/.claude/CLAUDE.md` or memory if you want it everywhere, set `attribution` to stop Claude adding the trailer, and add the `commit-msg` hook if the rule must be airtight across every tool.
