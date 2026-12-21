# Code Review & Git Flow

The review loop runs before any commit, and commits stay small and meaningful. Together they keep the history reviewable and double as a [cross-session continuity layer](session-continuity.md#git-history-as-memory).

- [Code Review](#code-review)
  - [`/verify`: prove it works before review](#verify-prove-it-works-before-review)
  - [Native `/code-review` and `/simplify`](#native-code-review-and-simplify)
  - [`REVIEW.md`: tell the reviewer what matters](#reviewmd-tell-the-reviewer-what-matters)
  - [After the PR opens: `/ship`, `/steward`, auto-fix, Claude Ship](#after-the-pr-opens-ship-steward-auto-fix-claude-ship)
  - [mattpocock `code-review`: the two-axis review](#mattpocock-code-review-the-two-axis-review)
  - [Which review when](#which-review-when)
- [Git Flow](#git-flow)

---

## Code Review

When a significant piece of work is complete, the review loop runs before any commit is made.

```mermaid
flowchart TD
    A[Implementation complete] --> B["/superpowers:requesting-code-review"]
    B --> C[Claude generates structured review]
    C --> D[Review diff]
    D --> E{Changes needed?}
    E -- Yes --> F["/superpowers:receiving-code-review"]
    F --> G[Apply changes]
    G --> D
    E -- No --> H[Commit]
```

> Quick alternative: the built-in **`/code-review`**, **`/security-review`**, and **`/simplify`** give a fast pass without a plan — see [Native `/code-review` and `/simplify`](#native-code-review-and-simplify). Use the Superpowers loop below when you want the review tied to a plan.

1. Run `/superpowers:requesting-code-review` — Claude reviews the implementation against the original plan and coding standards, then produces a structured report: issues found, severity, suggested fixes.

2. Review the pending diff — `git diff`, or your IDE (the VS Code and JetBrains integrations show Claude's edits as native diffs).

3. If the review flagged issues, run `/superpowers:receiving-code-review` before applying the suggested changes. This skill enforces that Claude verifies its suggestions are technically sound rather than agreeing with feedback blindly.

4. If tests are part of the project, run them before marking the task complete:

```bash
npm test
# or
pytest
# or whatever the project's test command is
```

The `superpowers:verification-before-completion` skill blocks Claude from claiming work is done until verification commands have been run and their output confirmed.

> For a broader, parallelized review (multiple independent reviewers, or adversarial verification of each finding), promote the review into a [dynamic workflow](capabilities.md#dynamic-workflows).

The layers, from the laptop to the merge button ([Best Practices → Checking](best-practices.md#3-checking-tests-verify-hooks-ci-review)):

| When | What happens | Set it up with |
|------|--------------|----------------|
| Before the PR | Claude runs the checks and the app; the diff gets a fresh review | `scripts/check.sh`, `/verify`, `/code-review` |
| On the PR | Bug review with line comments | Code Review, or the GitHub Action (`/install-github-app`) |
| Security | A separate security review | `/security-review`, or the Action |
| Findings | Fixed, or closed with a reason | Auto-fix (`/autofix-pr`) or `/ship`, plus a branch rule |
| Approval | No one, one person, or two | Branch rules and CODEOWNERS (Claude Approvals, beta) |

### `/verify`: prove it works before review

Unit tests can pass while a feature is broken. **`/verify`** has Claude start the app and use the change the way a person would, then show the output or a screenshot. It works with no setup. When it has to work out how to run the app, it records the steps that worked (install commands, env vars, the launch script) in `.claude/skills/verify/SKILL.md` (in the package folder in a monorepo), which then replaces the bundled `/verify`; Claude edits it only when a run went wrong, so commit it. `/verify` is user-invoked only, so `/loop` can't run it. A good `verify` skill:

- gives exact commands to install, start and seed data;
- works from a fresh clone, in a cloud session, with no screen, on test data only;
- for each change, exercises the changed part, tries something that should fail, and shows the evidence.

```bash
/verify                       # after a change: run the app and prove it works
```

Write the skill once per repo, then have Claude follow it in a fresh clone and fix whatever step breaks. Because `verify` is an instruction, back it with a Stop hook around `scripts/check.sh` ([how](best-practices.md#run-your-checks-in-a-hook)). Its cousins: `/run` launches the app and drives it so you can see a change working, and `/run-skill-generator` records that recipe in `.claude/skills/run-<name>/`.

### Native `/code-review` and `/simplify`

Claude Code ships two review skills of its own. They don't need Superpowers and work on any repo.

**`/code-review`** hunts for correctness bugs in the current diff, or in a target you name (a PR number, a branch, or a path). Where the model's review recipe covers them, it also reports reuse, simplification, and efficiency cleanups.

```bash
/code-review                    # review the current diff at the last-used effort level
/code-review high               # review at a given effort level: low | medium | high | xhigh | max
/code-review 142                # review PR #142
/code-review feature/rate-limit # review a branch
/code-review src/payments/      # review a path
/code-review 142 --comment      # post each finding as an inline comment on PR #142
/code-review --fix              # review, then apply the findings to the working tree
/code-review --max-findings all # report every finding (or a number; `default` resets)
/code-review --include-nits     # also report nits (and --include-pre-existing for old bugs)
/code-review HEAD~15..HEAD      # review a revision range
/code-review ultra              # deep multi-agent review in the cloud
/code-review ultra 142 --post   # ... and post the finished review on PR #142
```

- **Effort level** trades precision for coverage. `low` / `medium` return fewer, high-confidence findings. `high` → `max` cover more ground and may include uncertain findings. With no level given, it reuses the level you typed last. `max` and `ultra` start many reviewer agents and cost the most: use them on purpose.
- **`ultra`** bundles the branch (or a PR number) and runs a deep multi-agent review in the cloud (research preview). It's user-triggered and billed: Pro, Max and Ultra get a few free runs, then usage credits. `/ultrareview` is an alias, and `claude ultrareview [PR] --json` runs it non-interactively. On a github.com PR, `--post` posts the findings as one comment from your account.
- **Targets**: no argument (your branch against upstream), a PR number, a branch (`main...my-feature`), a path, or a revision range. Stacked branches (Graphite, git-town) are detected automatically. `/review` is an alias of `/code-review`.
- **Nits and pre-existing bugs**: on Fable and Opus 5.5 or later, every level but `max` leaves them out unless you pass `--include-nits` or `--include-pre-existing`. `--max-findings <n|all>` raises the cap, and the choice sticks until `--max-findings default`.
- **`--comment`** posts the findings as inline PR comments (via `gh`; on GitLab, one note on the MR via `glab`), so the review lands where teammates see it. Findings come back as **Important**, **Pre-existing** or **Nit**.
- **`--fix`** applies the findings to the working tree after the review. The changes are uncommitted — read the diff before committing, exactly as you would for any other edit.
- **`/security-review`** is the separate security pass over the diff between your branch and `origin`'s default branch.

**`/simplify`** is the quality-only counterpart: it reviews changed code for reuse, simplification, efficiency, and altitude (is this at the right layer?) cleanups, then applies the fixes. It does **not** hunt for bugs — use `/code-review` for that.

A typical native pass before opening a PR:

```bash
/code-review high --fix   # find and fix bugs
/simplify                 # tidy what's left
npm test                  # verify
```

And on a PR that's already open:

```bash
/code-review 142 --comment
```

### `REVIEW.md`: tell the reviewer what matters

Put a `REVIEW.md` at the repo root, written by the code owners, and add it to CODEOWNERS. `/code-review` and Code Review read it from the **merged default branch**, so a PR can't loosen its own rules (the GitHub Action doesn't have this protection).

```markdown
# Review instructions

Failure in this repo means [the worst thing a bug can cause here,
like "someone sees another user's data"]. That's always Important.

- A claim about behavior needs a file and a line as evidence.
- If a bug is part of a pattern, say so, so every case gets fixed.
- When [this part] changes, check [what broke there last time].
- Skip lockfiles, generated code, and anything CI already checks.
- Style and naming are a Nit. Report five of those at most.
```

Keep the nit cap: without it Claude fixes every nit and review rounds multiply. Every few weeks, ask Claude to read the comments and reverts of the last 50 merged PRs (`gh`, locally) and propose a test, lint rule or `REVIEW.md` line for each problem that appears twice. Docs: [Customize Code Review](https://code.claude.com/docs/en/code-review-customize).

### After the PR opens: `/ship`, `/steward`, auto-fix, Claude Ship

Split PR work into three jobs: a **fresh agent finds** problems (it didn't write the code), the **PR's agent fixes** them (it has the context), and **branch rules decide** whether it merges (written before the PR existed).

| Command | What it does |
|---------|--------------|
| `/ship [level] [pr]` | Commits and pushes your work, opens the PR if there's none, runs `/code-review` (effort `high` by default), then fixes real problems (failing checks, conflicts, review comments) and watches the PR until it's merged or closed, up to 7 days. Never merges. `/ship stop` ends it. Needs `gh` 2.63+ on GitHub; also works on GitLab, Bitbucket and Azure DevOps. |
| `/steward [pr]` | Only the watching: handles conflicts, CI failures and comments on the branch's open PR. No review first. `/steward stop` ends it. |
| `/autofix-pr [prompt]` | Starts a cloud session that watches this branch's PR and pushes fixes when CI fails or reviewers comment (needs the Claude GitHub App; also in the ⋯ menu of the **Changes** card at claude.ai/code). |
| `/install-github-app` | Installs the Claude GitHub App and the review workflow (your token becomes a repository secret). |

`/ship` and `/steward` run in your own session, so the laptop stays awake and you stay on that branch. `/ship` commits pending changes and runs tests as you: check `git status` first, and use it only where everyone who can merge is trusted. Both are typed by you; Claude won't start them on its own.

Team-wide, an admin can turn on **[Claude Ship](https://code.claude.com/docs/en/claude-ship)** for a GitHub repo (Team and Enterprise): **Code Review** finds problems (Quick, Standard or Deep, set per org or repo), **PR Steward** (beta, start it in Manual mode with `@claude steward`) works on them and never approves or merges, and **Claude Approvals** (beta) approves from a policy file, `.claude/approvals.yml` (`mode: observe|enforce`, rules with `paths` and a `verdict`), with optional custom classifiers in `.claude/classifiers/`. Set a spend limit first, start Approvals in observe mode, put the policy file in CODEOWNERS, and keep a rule that names Code Review or automatic reviews stop. The built-in `eval-builder` skill tests Code Review or an Approvals classifier against the repo's past PRs.

### mattpocock `code-review`: the two-axis review

[mattpocock/skills](setup.md#mattpocockskills) ships its own `code-review` skill with a different goal. Instead of hunting bugs, it reviews a diff against a fixed point (commit, branch, tag, or merge-base) on **two independent axes**:

1. **Standards** — does the code follow the repo's documented standards (`CODING_STANDARDS.md`, `CONTRIBUTING.md`) plus a baseline of Fowler code smells (Mysterious Name, Duplicated Code, Feature Envy, Shotgun Surgery, and so on)? Repo-documented standards override the baseline.
2. **Spec** — does the change actually do what the originating issue or spec asked? It looks for the spec in commit references, paths you give it, or `docs/`, `specs/`, `.scratch/`.

Each axis runs as its own sub-agent so one can't mask the other — a change can pass Standards and still fail Spec. Results come back under `## Standards` and `## Spec` headings, with a one-line summary of findings per axis.

It is **model-invoked**: ask for it in plain language rather than with flags.

```
Review this branch against main with the two-axis code-review — spec is issue #88.
```

The mattpocock `implement` skill also runs this review automatically before it commits.

> **Name clash:** the mattpocock skill and the built-in both answer to `code-review`. The built-in takes `--comment` / `--fix` and effort levels; the mattpocock one does not. If you install both, check the skill listing to see which one `/code-review` resolves to, and name the one you want in your prompt.

### Which review when

| Need | Use |
|------|-----|
| Prove the change works in the running app | `/verify` |
| Catch bugs in the diff, fast | `/code-review` (built-in) |
| Deep, multi-agent review of a big change | `/code-review ultra` |
| Security pass on the branch | `/security-review` |
| Open the PR and see it through review | `/ship` (or `/steward` for a PR already open) |
| Fix what the review found, automatically | `/code-review --fix` |
| Put the review on the PR for the team | `/code-review <pr> --comment` |
| Clean up code quality, no bug hunt | `/simplify` |
| Check the change against the spec and repo standards | mattpocock `code-review` |
| Review against the original plan with a receive-feedback discipline | `superpowers:requesting-code-review` → `superpowers:receiving-code-review` |

---

## Git Flow

Short, meaningful commits. One logical change per commit. No "WIP" or "misc fixes."

```mermaid
gitGraph
   commit id: "init: add CLAUDE.md and project context"
   branch feature/rate-limiting
   commit id: "feat: add rate limiting middleware"
   commit id: "test: add rate limiter unit tests"
   commit id: "docs: document rate limit headers"
   checkout main
   merge feature/rate-limiting id: "merge: rate limiting"
```

**Branch naming:**

```
feature/<short-description>
fix/<issue-or-description>
refactor/<what-is-changing>
```

**Commit message format:**

```
<type>: <short imperative description>

<optional body — why this change, not what it does>
```

Types: `feat`, `fix`, `refactor`, `test`, `docs`, `chore`, `ci`

**Example:**

```
feat: add idempotency key validation to payment endpoint

Stripe requires idempotency keys for all POST requests to prevent
duplicate charges on retried requests.
```

Ask Claude to "commit this" and it follows this format (especially with the rule in `CLAUDE.md`). For a repeatable flow, wrap it in a skill — see the [`/ship-pr` example](skills.md#example-a-ship-pr-skill) — or install `commit-commands@claude-plugins-official` for ready-made `/commit` and `/commit-push-pr` skills.

### Atomic commits, no co-authoring

This workflow keeps commits **atomic, short, and free of any `Co-Authored-By` / "Generated with Claude Code" trailer.** Turn off Claude Code's own trailer with the [`attribution` setting](setup.md#commit-attribution). To make the rest of the rule stick across sessions — and to enforce it deterministically — see [Memory & Rules → Worked example](memory-and-rules.md#worked-example-atomic-commits-no-co-authoring), which shows the same rule encoded in `CLAUDE.md`, in memory, and as a git hook.
