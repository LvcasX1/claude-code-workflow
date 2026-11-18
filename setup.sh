#!/usr/bin/env bash
# setup.sh — Claude Code agentic workflow setup
#
# Installs (or offers to install) everything this guide uses:
#   1. Claude Code itself (native installer) + update check
#   2. Plugins: Superpowers (required), Caveman, episodic-memory, skill-creator
#   3. Skills: mattpocock/skills (grill-me, handoff, to-spec, ...), Graphify
#   4. Integrations: Context7, GitHub, Figma, Linear, Notion (official plugins), Coda (MCP)
#   5. Status line: ccstatusline wired into ~/.claude/settings.json
#   6. Commit rules: native attribution off, atomic-commit rule, optional commit-msg hook
#
# Re-running is safe: every step checks current state first and skips what's done.
# Usage: ./setup.sh [--help]
set -euo pipefail

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'
  exit 0
fi

if [[ ! -t 0 ]]; then
  echo "This script is interactive and needs a terminal (stdin is not a TTY)."
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
USER_SETTINGS="$CLAUDE_DIR/settings.json"
OFFICIAL="claude-plugins-official"

# ── Output helpers ────────────────────────────────────────────────────────────
if [[ -t 1 ]]; then
  RED=$'\033[0;31m'; GREEN=$'\033[0;32m'; YELLOW=$'\033[1;33m'; DIM=$'\033[2m'; BOLD=$'\033[1m'; RESET=$'\033[0m'
else
  RED=""; GREEN=""; YELLOW=""; DIM=""; BOLD=""; RESET=""
fi

INSTALLED=()
TODO=()

step() { printf '\n%s── %s ──────────────────────────────────────────────%s\n' "$BOLD" "$1" "$RESET"; }
ok()   { printf '  %s✓%s %s\n' "$GREEN" "$RESET" "$1"; }
info() { printf '  → %s\n' "$1"; }
note() { printf '  %s%s%s\n' "$DIM" "$1" "$RESET"; }
warn() { printf '  %s⚠%s %s\n' "$YELLOW" "$RESET" "$1"; }
err()  { printf '  %s✗%s %s\n' "$RED" "$RESET" "$1" >&2; }

prompt_yn() {
  local question="$1" default="${2:-n}" hint answer
  if [[ "$default" == "y" ]]; then hint="[Y/n]"; else hint="[y/N]"; fi
  read -rp "  $question $hint " answer </dev/tty || answer=""
  answer="${answer:-$default}"
  [[ "$answer" =~ ^[Yy]$ ]]
}

# Secret prompt: label to stderr so $(...) captures only the value.
prompt_secret() {
  local label="$1" value
  printf '  %s: ' "$label" >&2
  read -rs value </dev/tty || value=""
  printf '\n' >&2
  printf '%s' "$value"
}

have() { command -v "$1" &>/dev/null; }

# ── State checks ──────────────────────────────────────────────────────────────
PLUGIN_JSON=""
refresh_plugins() { PLUGIN_JSON="$(claude plugin list --json 2>/dev/null || echo '[]')"; }

# Exact match on "<name>@<marketplace>" (or "<name>@" for any marketplace).
plugin_installed() {
  grep -qE "\"id\": *\"$1" <<<"$PLUGIN_JSON"
}

mcp_registered() { claude mcp get "$1" &>/dev/null; }

# Install a plugin. $1 = id (name@marketplace), $2 = label, [$3 = marketplace source to add first]
install_plugin() {
  local id="$1" label="$2" source="${3:-}"
  if plugin_installed "$id"; then
    ok "$label already installed"
    return 0
  fi
  info "Installing $label ($id)..."
  local args=(plugin install "$id" --scope user)
  [[ -n "$source" ]] && args=(plugin install "${id%@*}" --marketplace "$source" --scope user)
  if claude "${args[@]}"; then
    ok "$label installed"
    INSTALLED+=("$label")
  else
    warn "$label install failed — retry later with: claude ${args[*]}"
  fi
}

# Merge a JSON object into a settings file (deep merge, existing keys overwritten
# only where the patch defines them). Uses jq, node, or python3 — whichever exists.
json_merge() {
  local file="$1" patch="$2" tmp
  mkdir -p "$(dirname "$file")"
  [[ -s "$file" ]] || echo '{}' >"$file"
  cp "$file" "$file.bak"
  tmp="$(mktemp)"
  if have jq; then
    jq --argjson p "$patch" '. * $p' "$file" >"$tmp"
  elif have node; then
    node -e '
      const fs=require("fs");
      const deep=(a,b)=>{for(const k of Object.keys(b)){a[k]=(b[k]&&typeof b[k]==="object"&&!Array.isArray(b[k])&&a[k]&&typeof a[k]==="object")?deep(a[k],b[k]):b[k]}return a};
      const cur=JSON.parse(fs.readFileSync(process.argv[1],"utf8"));
      process.stdout.write(JSON.stringify(deep(cur,JSON.parse(process.argv[2])),null,2)+"\n");
    ' "$file" "$patch" >"$tmp"
  elif have python3; then
    python3 -I -c '
import json,sys
def deep(a,b):
    for k,v in b.items():
        a[k]=deep(a[k],v) if isinstance(v,dict) and isinstance(a.get(k),dict) else v
    return a
cur=json.load(open(sys.argv[1]))
print(json.dumps(deep(cur,json.loads(sys.argv[2])),indent=2))
' "$file" "$patch" >"$tmp"
  else
    rm -f "$tmp"
    warn "No jq, node, or python3 found — add this to $file manually:"
    printf '%s\n' "$patch"
    return 1
  fi
  mv "$tmp" "$file"
  note "(backup: $file.bak)"
}

# ══════════════════════════════════════════════════════════════════════════════
# 1. Prerequisites + Claude Code
# ══════════════════════════════════════════════════════════════════════════════
step "1/6 Prerequisites"

if have git; then ok "git $(git --version | awk '{print $3}')"
else warn "git not found — needed for the commit hook and most workflows"; fi
NODE_OK=false
if have node; then ok "node $(node --version)"; NODE_OK=true
else warn "node not found — mattpocock/skills, Coda MCP, and ccstatusline need npx"; fi
have jq || have node || have python3 || warn "no jq/node/python3 — settings.json edits will be printed for you to apply by hand"

if ! have claude; then
  warn "Claude Code not found"
  case "$(uname -s)" in
    Darwin|Linux)
      if prompt_yn "Install Claude Code now with the native installer?" y; then
        curl -fsSL https://claude.ai/install.sh | bash
        export PATH="$HOME/.local/bin:$PATH"
      fi ;;
    *)
      note "Windows: run in PowerShell →  irm https://claude.ai/install.ps1 | iex"
      note "         or                 →  winget install Anthropic.ClaudeCode" ;;
  esac
  have claude || { err "claude still not on PATH. Install it, open a new shell, and re-run."; exit 1; }
fi
ok "claude $(claude --version 2>/dev/null | awk '{print $1}')"

if prompt_yn "Check for a Claude Code update now?" n; then
  claude update || warn "update check failed (offline?) — continuing"
fi

if claude auth status 2>/dev/null | grep -q '"loggedIn": *true'; then
  ok "signed in"
else
  TODO+=("Sign in: run 'claude auth login' (or just 'claude' and follow the browser prompt)")
fi

refresh_plugins

# ══════════════════════════════════════════════════════════════════════════════
# 2. Plugins
# ══════════════════════════════════════════════════════════════════════════════
step "2/6 Plugins"
note "Official marketplace ($OFFICIAL) is built in; others are added on demand."
echo

# Superpowers — required, it is the workflow.
install_plugin "superpowers@$OFFICIAL" "Superpowers"

echo
if plugin_installed "caveman@"; then ok "Caveman already installed"
elif prompt_yn "Caveman — terse replies, ~22–87% fewer output tokens. Install?"; then
  install_plugin "caveman@caveman" "Caveman" "JuliusBrussee/caveman"
fi

if plugin_installed "episodic-memory@"; then ok "episodic-memory already installed"
elif prompt_yn "episodic-memory — search past Claude Code conversations. Install?"; then
  install_plugin "episodic-memory@superpowers-marketplace" "episodic-memory" "obra/superpowers-marketplace"
fi

if plugin_installed "skill-creator@"; then ok "skill-creator already installed"
elif prompt_yn "skill-creator — scaffold, test, and tune your own skills. Install?"; then
  install_plugin "skill-creator@$OFFICIAL" "skill-creator"
fi

# ══════════════════════════════════════════════════════════════════════════════
# 3. Skills
# ══════════════════════════════════════════════════════════════════════════════
step "3/6 Skills"

if [[ -e "$CLAUDE_DIR/skills/grill-me" ]]; then
  ok "mattpocock/skills already present (grill-me found)"
elif ! $NODE_OK; then
  warn "skipping mattpocock/skills (needs npx)"
elif prompt_yn "mattpocock/skills — grill-me, grill-with-docs, handoff, to-spec, implement, code-review. Install?"; then
  info "Launching the skills installer — pick grill-me, grill-with-docs, handoff, to-spec, implement, code-review, setup-matt-pocock-skills"
  if npx -y skills@latest add mattpocock/skills </dev/tty; then
    ok "mattpocock/skills installed"
    INSTALLED+=("mattpocock/skills")
    TODO+=("Run /setup-matt-pocock-skills once inside a session")
  else
    warn "skills installer exited with an error"
  fi
fi

# Graphify — persistent knowledge graph of the repo, queried instead of re-reading files.
echo
if [[ -f "$CLAUDE_DIR/skills/graphify/SKILL.md" ]]; then
  ok "Graphify skill already installed"
elif prompt_yn "Graphify — knowledge graph of your codebase, queried via /graphify. Install?"; then
  if ! have graphify; then
    if have uv; then info "Installing graphifyy with uv..."; uv tool install graphifyy || true
    elif have pipx; then info "Installing graphifyy with pipx..."; pipx install graphifyy || true
    else warn "uv or pipx not found — install one, then: uv tool install graphifyy"; fi
  fi
  if have graphify; then
    if graphify install --platform claude; then
      ok "Graphify installed"
      INSTALLED+=("Graphify")
      TODO+=("Run /graphify once per repo to build the graph; 'graphify hook install' keeps it current")
    else
      warn "graphify install failed"
    fi
  fi
fi

# ══════════════════════════════════════════════════════════════════════════════
# 4. Integrations (MCP)
# ══════════════════════════════════════════════════════════════════════════════
step "4/6 Integrations (MCP)"
note "Official integrations install as plugins that bundle a remote MCP server."
note "Most sign in with OAuth on first use (/mcp inside a session) — no keys stored here."

mark() { if plugin_installed "$1"; then printf '[✓ installed]'; fi; }
CODA_MARK=""; mcp_registered coda && CODA_MARK="[✓ configured]"

echo
printf '    1) Context7  — live, version-aware library docs        %s\n' "$(mark "context7@")"
printf '    2) GitHub    — PRs, issues, repos (needs a PAT)        %s\n' "$(mark "github@")"
printf '    3) Figma     — design files and components             %s\n' "$(mark "figma@")"
printf '    4) Linear    — issues and projects                     %s\n' "$(mark "linear@")"
printf '    5) Notion    — pages and databases                     %s\n' "$(mark "notion@")"
printf '    6) Coda      — docs, tables, rows (API token)          %s\n' "$CODA_MARK"
echo
read -rp "  Numbers to install (space-separated, Enter to skip): " selection </dev/tty || selection=""

for num in $selection; do
  case "$num" in
    1) install_plugin "context7@$OFFICIAL" "Context7" ;;
    2) install_plugin "github@$OFFICIAL" "GitHub"
       if [[ -z "${GITHUB_PERSONAL_ACCESS_TOKEN:-}" ]]; then
         TODO+=("GitHub MCP reads \$GITHUB_PERSONAL_ACCESS_TOKEN — add to your shell rc:")
         if have gh; then TODO+=("  export GITHUB_PERSONAL_ACCESS_TOKEN=\"\$(gh auth token)\"")
         else TODO+=("  export GITHUB_PERSONAL_ACCESS_TOKEN=<fine-grained PAT>"); fi
       fi ;;
    3) install_plugin "figma@$OFFICIAL" "Figma" ;;
    4) install_plugin "linear@$OFFICIAL" "Linear" ;;
    5) install_plugin "notion@$OFFICIAL" "Notion" ;;
    6) if [[ -n "$CODA_MARK" ]]; then ok "Coda already configured"
       elif ! $NODE_OK; then warn "Coda needs npx — skipped"
       else
         key="$(prompt_secret "Coda API token (coda.io/account → API settings)")"
         if [[ -z "$key" ]]; then warn "empty token — Coda skipped"
         else
           if claude mcp add --scope user -e API_KEY="$key" coda -- npx -y coda-mcp@latest; then
             ok "Coda registered (user scope)"; INSTALLED+=("Coda MCP")
           else
             warn "Coda registration failed"
           fi
         fi
       fi ;;
    *) warn "unknown option '$num' — skipped" ;;
  esac
done

refresh_plugins

# ══════════════════════════════════════════════════════════════════════════════
# 5. Status line
# ══════════════════════════════════════════════════════════════════════════════
step "5/6 Status line"

if grep -q '"statusLine"' "$USER_SETTINGS" 2>/dev/null; then
  ok "statusLine already set in $USER_SETTINGS"
elif ! $NODE_OK; then
  warn "ccstatusline needs node — skipped"
elif prompt_yn "ccstatusline — repo, branch, diff, context left, model under the prompt. Set it up?" y; then
  if json_merge "$USER_SETTINGS" '{"statusLine":{"type":"command","command":"npx -y ccstatusline@latest","padding":0}}'; then
    ok "statusLine → npx -y ccstatusline@latest"
    INSTALLED+=("ccstatusline")
  fi
  CCSL_CFG="$HOME/.config/ccstatusline/settings.json"
  if [[ -f "$CCSL_CFG" ]] && ! prompt_yn "Overwrite your existing $CCSL_CFG with this repo's layout?"; then
    note "kept existing ccstatusline layout"
  else
    mkdir -p "$(dirname "$CCSL_CFG")"
    [[ -f "$CCSL_CFG" ]] && cp "$CCSL_CFG" "$CCSL_CFG.bak"
    cp "$SCRIPT_DIR/config/ccstatusline.json" "$CCSL_CFG"
    ok "layout copied → $CCSL_CFG"
  fi
fi

# ══════════════════════════════════════════════════════════════════════════════
# 6. Commit rules
# ══════════════════════════════════════════════════════════════════════════════
step "6/6 Commit rules"

# 6a. Native setting — Claude Code stops writing the trailer/footer itself.
if grep -q '"attribution"' "$USER_SETTINGS" 2>/dev/null; then
  ok "attribution already configured in $USER_SETTINGS"
elif prompt_yn "Turn off Claude's Co-Authored-By trailer and PR footer (settings 'attribution')?" y; then
  json_merge "$USER_SETTINGS" '{"attribution":{"commit":"","pr":"","sessionUrl":false}}' \
    && { ok "attribution disabled for commits and PRs"; INSTALLED+=("attribution off"); }
fi

# 6b. Style rule — atomic, short commits — in user memory (all projects).
GLOBAL_CLAUDE_MD="$CLAUDE_DIR/CLAUDE.md"
MARKER="<!-- claude-code-workflow: commit rule -->"
if grep -qF "$MARKER" "$GLOBAL_CLAUDE_MD" 2>/dev/null; then
  ok "commit style rule already in $GLOBAL_CLAUDE_MD"
elif prompt_yn "Add an 'atomic, short commits' rule to $GLOBAL_CLAUDE_MD (all projects)?"; then
  mkdir -p "$CLAUDE_DIR"
  cat >>"$GLOBAL_CLAUDE_MD" <<EOF

$MARKER
## Commit rules
- One logical change per commit. No "WIP" or "misc fixes" commits.
- Subject: Conventional Commits type, imperative mood, <= 50 chars. Body only to explain *why*.
- Never add a "Co-Authored-By" trailer or "Generated with Claude Code" footer.
EOF
  ok "rule appended to $GLOBAL_CLAUDE_MD"
  INSTALLED+=("commit rule (CLAUDE.md)")
fi

# 6c. Belt and braces — git hook strips trailers no matter who wrote them.
if have git && git rev-parse --is-inside-work-tree &>/dev/null; then
  HOOK_PATH="$(git rev-parse --git-path hooks)/commit-msg"
  if grep -qF "claude-code-workflow" "$HOOK_PATH" 2>/dev/null; then
    ok "commit-msg hook already installed in this repo"
  elif [[ -f "$HOOK_PATH" ]]; then
    note "this repo already has a commit-msg hook — left untouched"
  elif prompt_yn "Install a commit-msg hook in THIS repo that strips AI co-author trailers?"; then
    mkdir -p "$(dirname "$HOOK_PATH")"
    cat >"$HOOK_PATH" <<'EOF'
#!/usr/bin/env bash
# claude-code-workflow: strip AI co-author / tool-attribution trailers before commit
sed -i.bak -E '/^Co-Authored-By:.*(Claude|anthropic\.com)/Id; /Generated with \[?Claude Code/d' "$1"
rm -f "$1.bak"
EOF
    chmod +x "$HOOK_PATH"
    ok "hook installed at $HOOK_PATH"
    INSTALLED+=("commit-msg hook (this repo)")
  fi
fi

# ══════════════════════════════════════════════════════════════════════════════
# Summary
# ══════════════════════════════════════════════════════════════════════════════
step "Verification"
info "Plugins:"
claude plugin list 2>/dev/null | grep '❯' | sed 's/^/    /' || true
note "(run 'claude mcp list' to health-check every MCP server — slow with many connectors)"

step "Done"
if [[ ${#INSTALLED[@]} -gt 0 ]]; then
  echo "  Installed this run:"
  for item in "${INSTALLED[@]}"; do printf '    %s✓%s %s\n' "$GREEN" "$RESET" "$item"; done
else
  echo "  Nothing new — everything selected was already in place."
fi
if [[ ${#TODO[@]} -gt 0 ]]; then
  echo
  echo "  To finish:"
  for item in "${TODO[@]}"; do printf '    • %s\n' "$item"; done
fi
cat <<EOF

  Next:
    claude              start a session (restart any open session to load new plugins)
    /init               generate CLAUDE.md for the repo you're in
    /skills             list available skills
    /plugin             browse, enable, or disable plugins
    /mcp                check integrations and sign in (OAuth)
    claude doctor       diagnose install or config problems

EOF
