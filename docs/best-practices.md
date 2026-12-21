# Best Practices: Setup Over Prompts

Best practices used to be about the prompt: nudging Claude to "keep going," piling `IMPORTANT` lines into `CLAUDE.md`, and either approving every tool call by hand or running with `--dangerously-skip-permissions`. As of late 2026 they are about **your setup**. Sessions run for hours, some in the cloud, some started by other sessions. Wherever you step out of the loop, something else has to take over: the **model**, the **harness** (Claude Code itself), or the **environment** (laptop, sandbox, cloud machine).

This guide follows Anthropic's [Rethinking Claude Code best practices](https://claude.dev/blog/rethinking-claude-code-best-practices/) (Dec 2026) and answers two questions: how to keep code quality high, and how to keep unsupervised runs safe.

| What we used to do | What does it now |
|--------------------|------------------|
| Steering | The model |
| Approving | Auto mode |
| Saying no | Your deny rules and the environment |
| Checking | Your tests, your hooks, CI and a fresh reviewer |
| Starting sessions | You, or a main session |

- [1. Steering: remove unnecessary instructions](#1-steering-remove-unnecessary-instructions)
- [2. Approving: auto mode, deny rules, sandbox, cloud](#2-approving-auto-mode-deny-rules-sandbox-cloud)
- [3. Checking: tests, /verify, hooks, CI, review](#3-checking-tests-verify-hooks-ci-review)
- [4. Orchestrating: let one session start the others](#4-orchestrating-let-one-session-start-the-others)
- [Checklist](#checklist)

> Several features below are in beta or preview: Projects, Claude Approvals, PR Steward, self-hosted environments, and scheduled tasks. Claude Tag and Claude Ship need a Team or Enterprise plan.

---

## 1. Steering: remove unnecessary instructions

Newer models (Opus 5.5 and later) need fewer instructions, and old emphatic ones can push them off track. Run **`/doctor prompt-audit`**: it checks `CLAUDE.md` and your skills against the current model and proposes removals. It changes nothing until you agree. Rerun it whenever you switch models.

Take out of `CLAUDE.md`:

- **Descriptions of the code**, such as the folder structure. Claude reads the code, and descriptions go stale.
- **"Think hard" or "be thorough."** Set the [effort level](https://code.claude.com/docs/en/model-config) instead (`/effort`).
- **`IMPORTANT` and `MUST` in capitals.** Keep the rule as a plain sentence.
- **Step-by-step instructions.** Claude works out the steps from the goal. A real procedure, such as a release, belongs in a [skill](skills.md).
- **Fixes for mistakes from months ago.** They were probably specific to an older model.
- **Anything a tool can check**, such as formatting. Use a linter or a [hook](setup.md#hooks).

Keep only what Claude can't see in the code: a legacy service nothing references directly, the exact test command. The stack and "where to look" can go. For each rule you keep, **say why**: "use the auth helper in API routes, because it refreshes expired tokens."

A *never* or *always* in `CLAUDE.md` is still up to the model. If it must not be broken, make it a **deny rule, a hook, or a CI check**, and keep one plain sentence in `CLAUDE.md` too, because auto mode and Project threads read it. `/context` shows how much space your `CLAUDE.md` files take.

> Try: ask Claude to list every hard rule in `CLAUDE.md`, rules, skills and subagents, and say for each whether it could be a deny rule, a hook or a CI check, or needs judgment. Note rules scoped to one skill or subagent, since a deny rule applies at all times.

More on where a rule should live: [Memory & Project Rules](memory-and-rules.md).

---

## 2. Approving: auto mode, deny rules, sandbox, cloud

### Let auto mode approve commands

Auto mode has been the default permission mode since August 2026. A classifier (a second model) reviews everything except reading or editing project files. It allows safe commands, such as running tests or installing dependencies already in the lock file, and by default blocks things like a force push or `git reset --hard` you didn't ask for. When it blocks, Claude tries something else; after three blocks in a row (or twenty in total) it asks you.

- `Shift+Tab` cycles modes; the current mode shows under the prompt. With `claude -p`, pass `--permission-mode auto` explicitly.
- In Anthropic's study (1,053 paid testers, a dangerous command swapped in mid-session), about 14% of people caught it; auto mode blocked 89% of those commands.
- Auto mode lowers risk; it doesn't remove it. Review production infrastructure changes yourself. Deny rules and the sandbox don't depend on a model.

**Remove your old allow rules.** Every "Yes, and don't ask again" saved one. Check `/permissions` or `.claude/settings.local.json`. Auto mode ignores very broad rules like `Bash(*)` or `Bash(python*)`, but specific ones still apply, and `Bash(git push *)` also matches `git push --force`, skipping the classifier.

**Tell auto mode what you trust.** `autoMode` takes four lists of plain-language entries, and is read only from `~/.claude/settings.json`, managed settings or `--settings`, never from a repo's `.claude/settings*.json`. Include `"$defaults"` to keep Anthropic's defaults; without it your list replaces them. By default auto mode trusts only the current folder and its repo's remotes.

```json
// ~/.claude/settings.json — applies to all your projects
{
  "autoMode": {
    "environment": ["$defaults", "Source control: the acme org on GitHub and every repo under it"],
    "allow":       ["$defaults", "Deploying acme/web to staging is fine, it resets nightly"],
    "soft_deny":   ["$defaults", "Deploying acme/web to production needs an explicit request"],
    "hard_deny":   ["$defaults", "Never send our code to third-party review services"]
  }
}
```

| Key | Meaning |
|-----|---------|
| `environment` | Trusted repos, buckets, domains |
| `allow` | What's fine to do |
| `soft_deny` | Block unless explicitly asked for |
| `hard_deny` | Block even when asked for |

- `/auto-mode-setup` writes a first draft of these rules: read it before accepting.
- `claude auto-mode defaults` prints the built-in rules, `claude auto-mode config` shows yours, and `claude auto-mode critique` flags ambiguous or redundant ones.
- `"autoMode": { "classifyAllShell": true }` sends every shell command to the classifier.
- `/permissions` lists **Recently blocked** commands, and lets Claude retry one.
- Auto mode can push to the default branch. To be asked first, add `Bash(git push *)` to `permissions.ask` in **your own** settings file, not the repo's, or cloud sessions would wait for you.
- Auto mode reviews what Claude does. It doesn't make an untrusted repo or package safe.

### Set deny rules for what you can't undo

Deny rules are checked **before** the classifier: a matching call never reaches it. A request in the chat ("don't push until I've seen it") is respected by the classifier, but it lives in the conversation and can be lost after compaction.

The test for whether something needs a rule: **if Claude gets this wrong once, can you take it back?** Wrong code can be reverted, so leave it to the model. Discarded uncommitted work, or a key that entered the transcript, can't be undone: make a rule. Team rules go in `.claude/settings.json` at the repo root:

```json
{
  "permissions": {
    "deny": [
      "Read(/.env)",
      "Read(/.env.local)",
      "Bash(git * --hard*)",
      "Bash(git checkout -- *)",
      "Bash(git stash drop *)",
      "Bash(git clean *)",
      "Bash(git restore *)",
      "Bash(gh pr merge *)",
      "Bash(gh api *merge*)"
    ]
  }
}
```

1. List git-ignored files that may hold secrets with `git ls-files --others --ignored --exclude-standard --directory`, and add a `Read` rule for each.
2. Add `Bash` rules for irreversible commands, such as `Bash(npm publish *)`. Claude can find candidates in your scripts, CI config and README and propose rules, without running them and with `.env` files left closed.
3. Put home-folder keys in **your own** settings so they apply everywhere: `Read(~/.ssh/**)`, `Read(~/.aws/**)`.
4. Start a new session and check `/permissions` before committing the file.

Good to know:

- Start Claude Code from the repo root: `.claude/settings.json` is found only in the folder you start from.
- Bash rules match the command **text**. `Bash(git checkout -- *)` blocks `git checkout -- .` but not `git checkout .` or `sh -c 'git checkout -- .'`, which go to the classifier.
- A `Read` rule covers `cat`, `head` and `sed` only when they name the file. `grep -r`, scripts, `cat .env*` and `source .env` can get past it.
- `Read(/.env)` covers only the root file; `Read(.env)` covers subfolders. `.env.production` needs its own line.
- `/rewind` undoes Claude's own file edits, not files changed only by a shell command.
- Installed [mods](mods.md) can also approve calls, and in some setups override a deny rule.

### Run commands in a sandbox

Deny rules see the command text, not what the process does: `npm test` can run dependency code that reads `.env` and posts it somewhere. The **sandbox** limits side effects at the OS level for everything a command starts. Turn it on with `/sandbox` and choose readable files, writable folders and reachable hosts.

| With the sandbox on | Result |
|---------------------|--------|
| Opening `.env` | Blocked by the deny rule (works without the sandbox) |
| Writing outside the project | Blocked, except a temp folder |
| Sending data to a server | Blocked unless the host is allowed |
| Reading SSH keys | Blocked by default |
| Reading tokens exported in your shell | Still works until you add a rule |

Recommended in `~/.claude/settings.json`:

```json
{
  "sandbox": {
    "enabled": true,
    "autoAllowBashIfSandboxed": false,
    "allowUnsandboxedCommands": false,
    "failIfUnavailable": true,
    "credentials": {
      "envVars": [{ "name": "YOUR_TOKEN_NAME", "mode": "deny" }]
    }
  }
}
```

- `autoAllowBashIfSandboxed: false`: commands still go through your rules and the classifier.
- `allowUnsandboxedCommands: false`: strict mode, Claude can't retry outside the sandbox.
- `failIfUnavailable: true`: Claude Code won't start without the sandbox.
- `credentials.envVars`: removed from the environment before sandboxed commands run.
- `sandbox.network.allowedDomains` lists hosts always needed; `sandbox.network.strictAllowlist: true` stops the classifier allowing others.
- `sandbox.excludedCommands` run **unsandboxed**: never put the test runner or a broad entry like `"docker *"` there.

The sandbox **isn't a security boundary**: by default commands can read most of the machine, and in auto mode reach any host you or the classifier allowed. Some desktop sessions and older versions don't block SSH keys yet, so keep `Read(~/.ssh/**)`. A repo's own `.claude/settings.json` can loosen these settings or turn the sandbox off: check it before you start Claude in a freshly cloned repo. Git over SSH breaks inside the sandbox; push yourself or use a token scoped to one repo. On Linux or WSL2 install `bubblewrap` and `socat` first; native Windows has no sandbox.

> Try for one session: `claude --settings '{"sandbox": {"enabled": true, "allowUnsandboxedCommands": false}}'`, then `touch ../hello.txt` should fail.

### Run long sessions in the cloud

The sandbox covers only Bash and its child processes; Read, Edit, WebFetch, MCP servers and hooks run outside it. A [cloud session](https://code.claude.com/docs/en/claude-code-on-the-web) gives Claude its own machine with a fresh copy of the repo, keeps running when your laptop is closed, and has none of your `.env` files or SSH keys. Other API keys go in as **network secrets**, which Claude can use without seeing.

A [cloud environment](https://code.claude.com/docs/en/cloud-environments) has four settings: **Network access** (None, Limited by default, or Full), a cached **Setup script**, **Environment variables** (readable by Claude, so test values only), and **Network secrets**.

```bash
/remote-env                                                      # once: pick the environment
claude --cloud "Fix the failing test in src/auth/auth.test.ts"   # clones your current branch from GitHub
```

- `--cloud` clones the branch you're on **from GitHub**, so push first. Without the Claude GitHub App on the repo, it uploads the local repo instead, including uncommitted changes to tracked files.
- Confirm the mode says **Auto**, close the laptop, and follow along at claude.ai/code or in the mobile app. When it's done, open the diff and click **Create PR**.
- `~/.claude/settings.json` stays on your laptop, so cloud sessions don't see your `autoMode` settings. Say in the prompt if Claude needs something outside the repo.
- Use the smallest scope for each key, protect the default branch before a real task, and for private code uncheck **Allow package managers** and list only the domains you need.
- Requires Pro, Max, Ultra, Team or Enterprise; not available with an API key, a cloud provider, Zero Data Retention, or customer-managed keys.

---

## 3. Checking: tests, /verify, hooks, CI, review

With auto-approval and cloud runs you won't read every change, and identical prompts can produce different results. Checks along the way catch what reading would have.

### Write the tests first

Before any code changes, have Claude write **acceptance tests** that describe "done" the way a user would experience it ("people stay logged in"). They're short to review. Prefer tests that are hard to fool:

| Kind | What it does |
|------|--------------|
| End-to-end | Goes through a real flow |
| Property | Generates many inputs to break something that should always hold |
| Differential | Runs the same input through old and new code and compares (migrations) |

Write them on your machine so you can review them right away, commit them, then add a deny rule such as `Edit(/tests/acceptance/**)` so Claude can't edit the tests to pass. Before merging, `git diff` the test folder against your commit (sandbox and deny settings don't follow into every cloud setup), then remove the rule.

### Let Claude run your app: `/verify`

Unit tests can pass while a feature is broken. Claude should start the app and use it like a person would. **`/verify`** does that after a change, and works with no setup. When it has to work out how to run the app, it records the steps that worked in `.claude/skills/verify/SKILL.md`, which then replaces the bundled `/verify` (commit it). A good one:

- gives the exact commands to install, start and seed data;
- works from a fresh clone, in a cloud session, with no screen, using test data only;
- for every change: exercises the changed part, tries something that should fail, and shows output or a screenshot.

Have Claude follow it once in a fresh clone, fix broken steps, and report anything slow or flaky. `verify` is still an instruction, so Claude can skip it: back it with a hook.

### Run your checks in a hook

Prompts aren't guarantees, and instructions can be lost after compaction. A **Stop hook** runs your checks every time Claude tries to finish ([`/goal`](capabilities.md#goal-and-loop) is the model-judged alternative).

```json
// .claude/settings.json
{
  "hooks": {
    "Stop": [{
      "hooks": [{
        "type": "command",
        "command": "bash",
        "args": ["${CLAUDE_PROJECT_DIR}/.claude/hooks/on-stop.sh"]
      }]
    }]
  }
}
```

```bash
#!/bin/bash
# .claude/hooks/on-stop.sh — cloud-only, because hooks run outside the sandbox
[ "$CLAUDE_CODE_REMOTE" = "true" ] || exit 0
cd "$CLAUDE_PROJECT_DIR" || exit 2

bash scripts/check.sh >&2 && exit 0   # checks pass: Claude may stop

echo "Checks failed"                  # keep this echo
exit 2                                # send Claude back to fix it
```

| Exit code | What happens |
|-----------|--------------|
| `0` | Check passed, Claude may stop |
| `2` | Check failed: Claude can't stop, reads stderr, tries again |
| `1` or other | Treated as a **broken hook**: you get an error notice and Claude finishes without retrying |

A failing test runner exits `1`, which lets Claude finish: convert it to `2`. Hooks are cancelled after ten minutes (add a `timeout` in seconds beside `args`, or move slow checks to CI). Optionally give up after three tries so an unpassable check can't hold a session forever, then rerun the checks before merging. Confirm pickup with `/hooks`; debug with `claude --debug`.

To wire it up: have Claude write `scripts/check.sh` (every check required before a PR, runs from a fresh Ubuntu clone, ends with a short list of failures, exits non-zero on any failure, skips anything over about two minutes), add deny rules `Edit(/.claude/hooks/**)`, `Edit(/.claude/settings*.json)` and `Edit(/scripts/check.sh)`, and put the done condition in the prompt: *"You're done when scripts/check.sh passes, including the tests in [folder]."* Break a test on purpose the first time to confirm the hook sends Claude back.

### Run the same CI on every PR

Every session ends in a PR, and the same CI runs on every PR however the session was set up.

- Add a GitHub Actions job that runs `scripts/check.sh` plus the slow checks on every PR, with **no condition** on the job (a skipped job counts as passed) and no deploy secrets.
- Protect your checks with `.github/CODEOWNERS` (`/.github/`, `/.claude/`, `/scripts/check.sh`, `/tests/acceptance/`, `package.json`, …), then protect the default branch: require a PR, the CI job by name (pinned to GitHub Actions), and code-owner review, including for admins.
- Move deploy keys into a GitHub environment only the default branch can use: CI runs as soon as Claude pushes.
- **Auto-fix**: Claude watches failed checks and review comments on a PR and fixes them. Turn it on from the ⋯ menu of the **Changes** card, or with `/autofix-pr` on that branch.

### Let Claude review every PR first

The reviewer is a **separate session with fresh context**, and another group of agents double-checks each bug it reports.

| When | What happens | How to set it up |
|------|--------------|------------------|
| Before the PR | Claude runs checks and the app; the diff gets a fresh review | `scripts/check.sh`, `/verify`, `/code-review` |
| On the PR | Bug review with line comments | Code Review or the GitHub Action |
| Security | A separate security review | `/security-review` or the Action |
| Findings | Fixed, or closed with a reason | Auto-fix or `/ship`, plus a branch rule |
| Approval | No one, one person, or two | Branch rules and code owners |

Tell the reviewer what matters in a **`REVIEW.md`** written by the code owners. `/code-review` and Code Review read it from the merged default branch, so a PR can't change its own rules:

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

Keep the nit cap: without it Claude fixes every nit, and review rounds multiply (one PR went past fifty overnight). Scale human review to risk: docs and copy need no human once automated review is green, ordinary changes one reviewer, the riskiest paths (listed in CODEOWNERS, not picked by the author) two.

Split PR work into three jobs: a **fresh agent finds** problems, the **PR's agent fixes** them, and **branch rules decide** whether it merges. Locally, **`/ship`** does the middle: it opens the PR, runs `/code-review`, and handles what comes back (failing checks, conflicts, comments) while your session stays on that branch; `/steward` does only the watching for a PR already open. Team-wide, **Claude Ship** covers all three. Details: [Code Review & Git Flow](code-review-and-git.md).

---

## 4. Orchestrating: let one session start the others

You no longer start every session. A main session takes the task, splits it, starts a session per piece, and tracks the results; you talk to one session.

- **[Projects](https://code.claude.com/docs/en/claude-projects)** (beta) implement this: the main session is the **coordinator**, each task a **thread**. A thread runs in the cloud on its own machine, reports when ready, and keeps watching its PR. Context management is automatic.
- Without Projects, run `claude --cloud` once per task: you're the main session, and your repo's deny rules and hooks still apply.
- A **scheduled task** ([`/schedule`](https://code.claude.com/docs/en/routines), research preview) starts a session on a schedule or an event, such as a new PR or a failed nightly build. Work that starts in a Slack thread goes to **Claude Tag** (Team and Enterprise).

| | Your machine | Cloud session, one repo | Project thread |
|--|--|--|--|
| `CLAUDE.md` at the root | Yes | Yes | Yes |
| Auto mode | By default | Usually, check the dropdown | By default |
| Deny rules and hooks in your repo | Yes | Yes | **No** |
| Skills in your repo | Yes | Yes | Usually |
| CI on the PR | Yes | Yes | Yes |

Threads start from the default branch, so merge `scripts/check.sh` and the `verify` skill first. Deny rules don't reach threads, so give the environment only the secrets and hosts every thread may use. Put "done means `scripts/check.sh` passes and `.claude/skills/verify/SKILL.md` was followed, with output in the report" in the project instructions, and ask for a proposal before threads start (at most three at a time, never two on the same files; that limit is only a request in the prompt).

---

## Checklist

- [ ] `/doctor prompt-audit` run; `CLAUDE.md` holds only what the code can't show, plus the test command, each rule with its *why*
- [ ] Auto mode on; broad old allow rules removed; `autoMode` trust lists written with `"$defaults"`
- [ ] Deny rules for secrets and every irreversible command, checked in `/permissions`
- [ ] Sandbox on with strict settings; shell tokens listed in `credentials.envVars`
- [ ] Cloud environment set up and tests passing there as on the laptop
- [ ] Acceptance tests committed and protected by a deny rule
- [ ] `.claude/skills/verify/SKILL.md` written (`/verify` drafts it)
- [ ] `scripts/check.sh` + Stop hook (exit `2` on failure) + deny rules protecting both
- [ ] CI runs `scripts/check.sh` on every PR; CODEOWNERS and branch protection in place
- [ ] `REVIEW.md` on the default branch with a nit cap; `/code-review` before each PR, `/ship` or auto-fix after
- [ ] Every few weeks: turn recurring review findings into tests, lint rules or `REVIEW.md` lines

> Source: [Rethinking Claude Code best practices](https://claude.dev/blog/rethinking-claude-code-best-practices/) · [Permissions](https://code.claude.com/docs/en/permissions) · [Hooks](https://code.claude.com/docs/en/hooks) · [Cloud environments](https://code.claude.com/docs/en/cloud-environments) · [Code Review customization](https://code.claude.com/docs/en/code-review-customize) · [Claude Ship](https://code.claude.com/docs/en/claude-ship)
