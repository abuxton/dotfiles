# Diagrams

Visual explanations of how this repository runs, generated with
[Archify](https://github.com/tt-a1i/archify) from source-backed JSON.

## Bootstrap order on a new Mac

![Bootstrap order: entry, bootstrap.sh, setup.sh, deploy-agents.sh, after Homebrew, every new zsh](./bootstrap-order.svg)

| File | What it is |
|------|------------|
| [`bootstrap-order.svg`](./bootstrap-order.svg) | Static image, rendered inline on GitHub |
| [`bootstrap-order.html`](./bootstrap-order.html) | Interactive viewer: click a step for its explanation and source links, search, focus, light/dark |
| [`bootstrap-order.workflow.json`](./bootstrap-order.workflow.json) | Editable source of truth for both files above |

GitHub shows `.html` files as source, so open the interactive version locally:

```bash
open docs/diagrams/bootstrap-order.html
```

### How to read it

Read the six lanes top to bottom; within a lane, steps run left to right.
Each box is one script step or function, in the order it is **called**, which
is not always the order it is declared (for example `bootstrap.sh` declares
`doIt`, `makeItHappen`, `nodeKnows` but calls `makeItHappen` → `doIt` →
`nodeKnows`).

| Lane | Script | Notes |
|------|--------|-------|
| 1 · Entry | Strap, a manual clone, or an AI agent reading [`llms.txt`](../../llms.txt) | `script/setup` runs the next three lanes in order; the agent's dashed edge means it previews and you run the sudo steps |
| 2 · bootstrap.sh | CLT, Rosetta, `git pull`, Oh My Zsh, rsync, npm | npm skipped by `--skip-npm` under Strap |
| 3 · setup.sh | dirs, secrets, symlinks, functions, Homebrew, validation | Homebrew skipped by `--skip-brew` under Strap |
| 4 · deploy-agents.sh | agent links, global skills, zsh AI plugins | `--force` under Strap |
| 5 · After Homebrew | `brew bundle`, deferred npm, optional `macos-setup.sh`, validation | `script/strap-after-setup` |
| 6 · Every new zsh | `.zshrc` load order | profiles load brew → languages → cloud → devops |

Box colours (see the legend) mark the kind of step: network installs, writes
into `$HOME`, secrets/sudo, and optional or flag-gated steps. Edge labels show
the flags or prompts that gate a hand-off.

The diagram shows the Strap path. Running the scripts by hand differs in two
places, noted in the HTML viewer's cards: `nodeKnows` runs inside
`bootstrap.sh`, and `setup.sh` offers to install Homebrew itself.

## Reviewing and keeping it accurate

Every box cites the lines of source it describes, pinned to a commit in
`meta.repository.revision`. When you change a setup script:

1. Check whether the change alters the order, a flag, or a step shown here.
2. If it does, edit `bootstrap-order.workflow.json`: node labels, `sources`
   line ranges, and `meta.repository.revision` (set it to the commit that
   contains your change, once pushed).
3. Regenerate with the Archify skill; `finalize` re-verifies every cited line
   range against that commit and fails on stale citations:

   ```bash
   ARCHIFY=~/.claude/skills/archify/bin   # wherever the skill is installed
   node $ARCHIFY/archify.mjs finalize workflow \
     docs/diagrams/bootstrap-order.workflow.json docs/diagrams/bootstrap-order.html \
     --repo-root . --quality showcase --out-dir .archify/build
   rm -f docs/diagrams/bootstrap-order.svg
   node $ARCHIFY/export-svg.mjs docs/diagrams/bootstrap-order.html docs/diagrams/bootstrap-order.svg auto
   ```

4. Commit the JSON, HTML and SVG together. Build receipts (`*.delivery.json`,
   `.archify/`) are git-ignored.

When reviewing a PR that touches the diagram, compare the JSON diff with the
script diff: labels and `sources` ranges should move with the code they cite.
