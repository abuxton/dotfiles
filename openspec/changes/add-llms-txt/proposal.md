# Proposal

## Why

Coding agents (Claude Code, GitHub Copilot, OpenAI Codex) asked to set up a Mac
with this repository have no single, short entry point that says how to run it.
`AGENTS.md` describes how to *change* the repo with OpenSpec, and the README is
written for people. Agents end up guessing script order and flags.

## What Changes

- Add `llms.txt` at the repository root, following the llms.txt convention
  (H1, blockquote summary, H2 link lists): a short run order, safety rules, and
  links to the scripts, adapters and docs an agent needs to run the project.
- Exclude `llms.txt` from `bootstrap.sh`'s rsync so it is never copied to `$HOME`.
- README: explain how to point an agent at `llms.txt` and how it relates to
  `AGENTS.md`.
- Bootstrap-order diagram: add the agent entry point to the Entry lane and
  regenerate the HTML and SVG.
- CHANGELOG `[Unreleased]` entry.

## Capabilities

### New Capabilities
- `agent-run-index`: a machine-readable index that tells coding agents how to run, preview and validate the dotfiles deployment.

### Modified Capabilities

## Impact

- New `llms.txt`; edits to `bootstrap.sh` (one rsync exclude), `README.md`,
  `CHANGELOG.md`, `docs/diagrams/*`, `tests/test-strap-integration.sh`.
- No change to script behaviour beyond the exclude.
