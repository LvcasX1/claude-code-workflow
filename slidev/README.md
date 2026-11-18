# Claude Code — Slidev deck

Browser-based dev presentation. Source: `slides.md`.

## Run

```bash
pnpm install          # first time
pnpm dev              # live preview at localhost:3030 (--open)
```

Present: arrow keys advance; code highlights and bullet reveals step through clicks.

## Export

```bash
pnpm export           # -> slides-export.pdf (needs playwright-chromium)
pnpm build            # static SPA in dist/ (deployable)
```

## Layout

- `slides.md` — the deck (one slide per `---`)
- `style.css` — Tokyo Night palette, callout/table/diagram styles (auto-loaded)
- `setup/shiki.ts` — code theme (`tokyo-night`)

Note: the "From keypress to answer" flow is hand-built HTML/CSS (`.diagram`),
not Mermaid — Mermaid rendered blank in this Slidev build.
