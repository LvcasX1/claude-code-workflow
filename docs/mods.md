# Mods

A **mod** is a plugin whose code runs inside Claude Code. Skills tell Claude *how* to do something, MCP servers give it tools, settings hooks run shell commands at lifecycle events. None of those can touch the interface. A mod can: it hooks events such as `tool.call`, `ui.render` and `command.run`, and from there it can draw panes, bands, buttons and spinner text, add commands and tools, and approve or deny tool calls.

Mods are on by default from Claude Code v2.1.287 (CLI) and v2.1.286 (Desktop).

- [What a mod can do](#what-a-mod-can-do)
- [Anatomy of a mod](#anatomy-of-a-mod)
- [Make one](#make-one)
- [Load, test and install](#load-test-and-install)
- [Share it](#share-it)
- [Security: mods run as you](#security-mods-run-as-you)
- [Limits](#limits)

---

## What a mod can do

| Want | Example |
|------|---------|
| A theme | Recolor the session to match your terminal |
| A pane beside the chat that stays up to date | Token usage chart, current ticket, CI status of the branch |
| A band or toast | "On `main`: push carefully" when the branch is the default one |
| Status line or spinner text | Show the model, effort level and cost |
| A slash command | `/standup` that summarizes today's commits |
| A hook on tool calls | Ask before any `Bash` call that touches `infra/` |

Where it fits next to the other extension points:

| | Skill | Subagent | MCP | Settings hook | Plugin | **Mod** |
|--|-------|----------|-----|---------------|--------|---------|
| What it is | Process knowledge | Isolated context | External tools | Shell command at an event | A bundle of the others | Code running inside Claude Code |
| Can draw in the UI | No | No | No | No | Only through a mod | **Yes** |
| Invoked by | Model or you | Either | Model | Harness | — | Harness events |

A mod is packaged and installed **as a plugin**, so it can ship next to skills, agents and MCP servers in the same plugin.

---

## Anatomy of a mod

```
first-mod/
├── .claude-plugin/
│   ├── plugin.json        # the plugin manifest; mods add no required fields
│   └── types/             # type declarations Claude writes for you
├── hooks/
│   ├── hooks.json         # "modules": ["./register.js"]  ← this makes it a mod
│   └── register.js        # exports register(on, options)
└── tests/
    └── first.test.ts      # optional, run with `claude plugin test`
```

```json
// hooks/hooks.json
{ "modules": ["./register.js"] }
```

`hooks/register.js` exports `register(on, options)`; `on` subscribes to events (`tool.call`, `ui.render`, `command.run`, …). Plain `.js` or `.ts` loads without a build step. The full event and API list is in the [mods reference](https://code.claude.com/docs/en/plugins/mods/reference.md).

---

## Make one

The easy way is to ask for it. The built-in **`plugin-authoring`** skill (`/plugin-authoring`, or just describe what you want) writes the mod, loads it and iterates with you:

```
> Make a mod: a pane beside the chat that shows the CI status of this branch,
  refreshed every minute.
```

Claude writes drafts to `~/.claude/dev-mods/<session-id>/`. **Copy the folder out** to keep it, ideally into a repo or your own plugin marketplace. Guide: [Create a mod](https://code.claude.com/docs/en/plugins/mods/create.md).

---

## Load, test and install

```bash
claude --plugin-dir ./first-mod        # load it for one session
/reload-plugins                        # reload after an edit
/plugin                                # Installed tab: "1 mod active · first-mod"
claude plugin validate ./first-mod     # lists its hooks: and calls: without running it
claude plugin test                     # runs tests/*.test.ts (import from claude-code/testing)

/plugin install token-chart@your-org   # install from a marketplace
claude plugin install token-chart@your-org
```

Built-in mods are listed on the **Built-in** tab of `/plugin`, where you can turn them off.

---

## Share it

- Send the folder or a `.zip` (`--plugin-dir`, or `--plugin-url` for a zip).
- Add it to a marketplace (`.claude-plugin/marketplace.json`, then `claude plugin marketplace add`).
- An organization can install it for everyone through managed settings.
- Submit it to Anthropic's directory at claude.ai/directory/manage (paid claude.ai plan).

Details: [Publish plugins](https://code.claude.com/docs/en/plugins/publish.md).

---

## Security: mods run as you

Mods are **not sandboxed**: they run with your user's permissions.

- With the built-in guard `cc-plugin-sec-default` loaded (through managed settings or `managed-mcp.json`, or a Team/Enterprise `/login`), deny rules hold, ask rules still prompt, and `PreToolUse` blocks hold against user mods by default.
- **Without the guard, a mod can approve calls that a deny rule or a `PreToolUse` hook blocked**, and a user mod can get around checks through its filesystem, process and tool-call APIs.
- Admin controls: `allowManagedModsOnly`, `allowModsToOverrideDenyRules`, `prependPlugins` / `appendPlugins`, `disableSideloadFlags`, `disableAllHooks`; `--safe-mode` and `--bare` start a session without them. See [Mods for admins](https://code.claude.com/docs/en/plugins/mods/admin.md) and [precedence among rules, hooks and mods](https://code.claude.com/docs/en/permissions.md#precedence-among-rules-hooks-and-mods).

Treat a mod like any code you run: read it (`claude plugin validate` shows what it hooks and calls) before installing one you didn't write.

---

## Limits

- Not loaded in WSL, or in SSH sessions for user-only installs.
- In `claude -p` and the Agent SDK, hooks run but draw nothing.
- Each event handler is time-limited (40 s on v2.1.339+); the mod's store is capped at 4 MiB.

> Sources: [Mods overview](https://code.claude.com/docs/en/plugins/mods/overview.md) · [Create a mod](https://code.claude.com/docs/en/plugins/mods/create.md) · [Reference](https://code.claude.com/docs/en/plugins/mods/reference.md) · [Admin](https://code.claude.com/docs/en/plugins/mods/admin.md)
