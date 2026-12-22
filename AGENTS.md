# Dotfiles Project - Agent-Agnostic Workflow Guide

This guide explains how to work with this dotfiles project using OpenSpec, an artifact-driven workflow system. Use this regardless of which agent interface you're using (GitHub Copilot, OpenCode, Claude, or any other agent).

## Overview

This repository manages dotfiles, shell configurations, package manager profiles, and development environment setup. Work is organized using **OpenSpec**, an artifact-driven workflow that structures development into well-defined phases:

1. **Proposal** — What you want to build and why
2. **Specs** — Technical requirements and acceptance criteria
3. **Design** — Architecture and implementation approach
4. **Tasks** — Concrete, actionable work items
5. **Implementation** — Code changes and deployment

This structure enables methodical progression from planning through completion.

### What Makes This Repository Agent-Aware?

- **Multiple guided modes:** Copilot uses prompts, OpenCode uses CLI commands, agents use skills
- **Consolidated references:** Skills organized in `.opencode/` and `.github/` directories
- **Idempotent operations:** Safe for both autonomous and human decision-making
- **Clear phase documentation:** Bootstrap, setup, validation, optional features
- **Artifact-driven workflow:** OpenSpec structures complex changes like configuration refactors, new shell functions, deployment strategy updates

### Key Concepts

- **Change**: A unit of work (feature, fix, refactor) organized in `openspec/changes/<change-name>/`
- **Artifact**: Structured documents that guide implementation (proposal, specs, design, tasks)
- **Schema**: A workflow template that defines which artifacts are needed and their sequence
- **Skills**: Agent-specific instructions for performing OpenSpec operations

## Available Skills

Skills are organized by agent type and available in your agent's configuration directory:

- **For OpenCode CLI:** `.opencode/skills/` - All OpenSpec skills + git-workflow
- **For GitHub Copilot:** `.github/skills/` - All OpenSpec skills
- **For Claude AI:** Check this repository's root documentation

All skills follow the same conceptual pattern:

### 🎯 Primary Skills

#### `openspec-new-change`
**Start a new change with the artifact-driven workflow**

Use when: Creating a new feature, fix, or significant modification

Flow:
1. Optionally provide a change name (kebab-case) or describe what you want to build
2. System infers the schema (defaults to spec-driven)
3. Agent creates scaffolding at `openspec/changes/<name>/`
4. Agent shows first artifact template and stops for your input

#### `openspec-apply-change`
**Implement tasks from an existing change**

Use when: You have an active change and need to implement the work

Flow:
1. Provide an optional change name (auto-detects if only one active change)
2. Agent reads the change context (proposal, specs, design)
3. Agent displays current task status
4. Agent works through tasks, making code changes and marking them complete
5. On completion, suggests archiving

#### `openspec-continue-change`
**Create the next artifact in a change**

Use when: Current artifact(s) complete but design incomplete (e.g., proposal done, need specs)

Flow:
1. Provide the change name or context
2. Agent determines which artifacts are complete and which are ready to create
3. Agent shows the template for the next artifact
4. Agent waits for your input/approval before creating

#### `openspec-explore`
**Think through ideas before or during a change**

Use when: You need to explore/investigate before committing to a design

Flow:
1. Provide your question/problem/context
2. Agent acts as a thinking partner, discussing options
3. You can refine ideas before creating formal artifacts

#### `openspec-verify-change`
**Validate implementation matches artifacts**

Use when: Want to ensure implementation is complete and coherent before archiving

Flow:
1. Provide the change name
2. Agent reads all artifacts and current implementation
3. Agent checks: completeness, correctness, coherence
4. Agent reports findings and suggests fixes if needed

### 📦 Advanced Skills

#### `openspec-ff-change`
**Fast-forward through artifact creation**

Use when: You want to quickly create all needed artifacts rather than stepping through one-by-one

Flow:
1. Provide the change name
2. Agent rapidly creates proposal, specs, design - flowing to implementation tasks
3. Agent stops at implementation ready state

#### `openspec-archive-change`
**Archive a completed change to history**

Use when: Change implementation is complete and verified

Flow:
1. Provide the change name
2. Agent validates completion
3. Agent moves `openspec/changes/<name>` → `openspec/changes/archive/<name>`
4. Agent prepares summary

#### `openspec-bulk-archive-change`
**Archive multiple completed changes at once**

Use when: Several changes are ready to archive simultaneously

Flow:
1. List multiple change names or confirm all completion-ready changes
2. Agent archives all and provides summary

#### `openspec-sync-specs`
**Sync delta specs to main specs without archiving**

Use when: You want to update main spec files with changes from a delta spec

Flow:
1. Provide the change name
2. Agent merges delta specs into main specs
3. Change remains active (not archived)

#### `openspec-onboard`
**Guided onboarding for OpenSpec**

Use when: First time using OpenSpec or wanting to learn the workflow

Flow:
1. Agent walks through a complete workflow cycle
2. Creates real change in the repository
3. Demonstrates each step with narrative
4. You learn by doing

## Workflow Patterns

### Pattern 1: Step-by-Step (Careful)
Best for complex changes or when you need explicit approval at each stage:

```
new-change → show proposal template
→ you approve/revise
→ continue-change → show specs template
→ you approve/revise
→ continue-change → show design template
→ you approve/revise
→ continue-change → show tasks
→ apply-change → implement
→ verify-change
→ archive-change
```

### Pattern 2: Fast-Forward (Rapid)
Best for straightforward changes or when you know what you're building:

```
ff-change → creates all artifacts
→ apply-change → implement
→ verify-change
→ archive-change
```

### Pattern 3: Explore-First (Thoughtful)
Best for uncertain or complex changes needing investigation:

```
explore → discuss ideas/options
→ new-change → create scaffolding
→ continue-change → create artifact(s) informed by exploration
→ apply-change → implement
→ verify-change
→ archive-change
```

## Directory Structure

```
openspec/
├── config.yaml          # Schema definition and project context
├── specs/               # Main specification files (synced from changes)
├── changes/
│   ├── <change-name>/   # Active changes
│   │   ├── proposal.md  # Initial concept and rationale
│   │   ├── specs.md     # Technical specifications
│   │   ├── design.md    # Architecture and design decisions
│   │   └── tasks.md     # Implementation tasks (with checkboxes)
│   └── archive/         # Completed changes
│       └── <change-name>/
└── [any other schema files]
```

## Communication with Agents

### Providing Clear Input

- **Change name**: Use kebab-case (e.g., `add-user-auth`, `fix-memory-leak`)
- **Descriptions**: Be specific about what/why/who-benefits
- **Overrides**: Most skills accept optional parameters to specify which change to use

### Asking for Help

- If you're unsure what skill to use, describe what you're trying to do
  - Agent determines appropriate skill
  - If multiple options exist, agent asks you to choose

- If a task is unclear during implementation:
  - Say so - agent either clarifies or suggests updating the artifact

- If you want to switch patterns mid-change:
  - You can pause implementation
  - Use `explore` to think through a problem
  - Resume with `apply-change`

### Handling Conflicts or Issues

- **Change already exists**: Agent detects and suggests continuing instead of recreating
- **Missing dependencies**: Agent shows what artifact(s) must be created first
- **Implementation blockers**: Agent reports and waits for guidance

## Configuration

OpenSpec configuration lives in `openspec/config.yaml`:

```yaml
schema: spec-driven
# Additional context can be added here to inform AI agents
# Examples: tech stack, conventions, style guides, domain knowledge
```

## Tips for Effective Use

1. **Use appropriate skill for your need** - don't force everything through apply-change
2. **Be specific in descriptions** - helps agents create better artifacts
3. **Use explore when uncertain** - better to think through first than fix later
4. **Review artifacts before impl** - agents draft, you guide
5. **Mark tasks as you complete them** - keeps progress clear
6. **Archive regularly** - keeps active changes focused

## Integration with Development

OpenSpec changes integrate with your Git workflow:

- Each change creates a directory you can reference
- Implementation happens in your regular codebase
- Artifacts serve as documentation and validation
- Archive keeps project history organized

When ready to commit work:

1. Run `verify-change` to ensure completeness
2. Update necessary documentation from change artifacts
3. Commit implementation
4. Archive the change
5. Sync specs if updating main specifications

## Agent-Specific Notes

### GitHub Copilot (VS Code)
- Skills accessible via `.github/skills/` directory
- Custom prompts in `.github/prompts/` for OpenSpec operations
- Tight integration with editor - can apply-change while editing
- Use with VS Code chat or inline completions

### OpenCode CLI
- Skills in `.opencode/skills/` for CLI integration
- Git workflow skill also available in `.opencode/skills/git-workflow/`
- Can chain skills in workflows
- CLI-first approach for autonomous operations

### Claude AI
- Skills loaded as part of system context
- Full conversation history available
- Can explore ideas extensively before choosing skill
- Reference this file for complete workflow guidance

## Common Workflows

### Adding a New Feature
1. `openspec-new-change add-feature-name`
2. Create proposal (what/why/acceptance criteria)
3. `openspec-continue-change add-feature-name` for specs
4. Create specs (API, UI, database changes)
5. `openspec-continue-change add-feature-name` for design
6. Create architecture/design decisions
7. `openspec-continue-change add-feature-name` for tasks
8. Create implementation tasks
9. `openspec-apply-change add-feature-name`
10. Implement, verify, archive

### Fixing a Bug
1. `openspec-explore` - discuss root cause and solution approaches
2. `openspec-new-change fix-bug-description`
3. `openspec-ff-change fix-bug-description` - create all artifacts rapidly
4. `openspec-apply-change fix-bug-description` - implement
5. `openspec-verify-change fix-bug-description` - ensure fix is complete
6. `openspec-archive-change fix-bug-description`

### Large Refactor
1. `openspec-new-change refactor-component-name`
2. Carefully build proposal + specs + design (use step-by-step pattern)
3. `openspec-apply-change refactor-component-name` - break into focused tasks
4. Implement methodically, pausing if design issues emerge
5. `openspec-verify-change refactor-component-name`
6. `openspec-archive-change refactor-component-name`

## Extended Skills

In addition to the OpenSpec workflow skills above, this repository includes skills for Git workflows and best practices.

### `git-workflow` 🔗 Git Workflow Skill

**Expert patterns for Git version control: branching, commits, collaboration, and CI/CD.**

Deployed from: [netresearch/git-workflow-skill](https://github.com/netresearch/git-workflow-skill)

#### Use When
- Setting up branching strategies (Git Flow, GitHub Flow, Trunk-based)
- Writing commit messages with Conventional Commits
- Creating or reviewing pull requests
- Handling merge conflicts
- Integrating Git with CI/CD systems (GitHub Actions, GitLab CI)
- Performing advanced Git operations (rebase, cherry-pick, bisect)
- Managing releases with semantic versioning

#### Expertise Areas
- **Branching Strategies**: Git Flow, GitHub Flow, Trunk-based development, release management
- **Commit Conventions**: Conventional Commits format, semantic versioning, commit best practices
- **Collaboration**: PR workflows, code review processes, merge strategies (merge, squash, rebase), conflict resolution
- **CI/CD Integration**: GitHub Actions, GitLab CI, branch protection rules, automated versioning
- **Advanced Operations**: Interactive rebase, cherry-picking, bisecting, reflog recovery, signed commits

#### Quick Reference: Conventional Commits
```
<type>[scope]: <description>

[optional body]

[optional footer(s)]
```

**Types**: `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci`, `chore`, `revert`

**Breaking change**: Add `!` after type or `BREAKING CHANGE:` in footer

Example:
```
feat(auth): add OAuth2 support

Adds OpenID Connect provider integration for enterprise SSO.

Closes #123
```

#### Quick Reference: Branch Naming
```bash
feature/TICKET-123-description     # New features
fix/TICKET-456-bug-name            # Bug fixes
release/1.2.0                       # Release branches
hotfix/1.2.1-security-patch        # Emergency fixes
```

#### Quick Reference: GitHub Flow
```bash
git checkout main && git pull
git checkout -b feature/my-feature
# ... make changes ...
git add -p                          # Stage hunks interactively
git commit -m "feat: description"   # Conventional commit
git push -u origin HEAD
gh pr create
gh pr merge --squash                # Merge with squash strategy
```

#### Reference Files
When working on Git-related tasks, agents can load detailed references:
- `branching-strategies.md` - For choosing and implementing branching models
- `commit-conventions.md` - For writing clear, semantic commits
- `pull-request-workflow.md` - For PR structure, review processes, conflict resolution
- `ci-cd-integration.md` - For automating workflows with GitHub Actions and CI/CD
- `advanced-git.md` - For rebasing, cherry-picking, bisecting
- `github-releases.md` - For release management and immutable release patterns

#### Critical Note: Immutable Releases
GitHub **permanently blocks** tag names when releases are deleted. See `github-releases.md` for prevention and recovery patterns. Always get releases right the first time.

---

## See Also

**Skills and Configurations:**
- `.opencode/skills/` - OpenSpec and git-workflow skills for CLI
- `.github/skills/` - OpenSpec skills for Copilot
- `.github/prompts/` - Custom Copilot prompts for each OpenSpec operation

**Project Configuration:**
- `openspec/config.yaml` - Schema and project context
- `openspec/changes/` - Active and archived changes
- `openspec/specs/` - Specification files for the project

**Project Reference:**
- `README.md` - Dotfiles project overview
- `CONTRIBUTING.md` - Contribution guidelines

<!-- agenttrail -->
## agenttrail plan convention
Maintain PLAN.md as the living plan. It is read by the project OWNER, not by you — write it for them.
- nodes are COMPONENTS of the system being built (`## Plain-language name {#id}`), not phases or sprints; keep the map at 5-9 components regardless of repo size — grow tasks, not cards, and split a component only when one agent could no longer own it for a session
- naming rule: titles are verb-led, plain-language, and CONCRETE — the owner can tell when it is done ("Read alerts out loud", "Watch the repo"). Never engineer-speak ("fs watcher + activity signal") and never vague vibes ("Decide what matters"); put the engineer phrasing on a `tech:` line under the heading
- tasks inside a component: `- [ ] Plain outcome {#id}`, optional indented `tech:` line beneath; mark a task `[~]` BEFORE you start it and save PLAN.md immediately — this drives the live in-progress view; flip it to `[x]` the moment it completes, `[!]` if stuck (clear once unblocked). Never batch plan updates for the end of the session
- when you mark a task `[~]`, add an indented `by: <your name>` line under it (claude, codex, cursor, …) and leave it there when done — it is the record of who did what
- edges under a component heading: `needs: [id, id]` = must come after those components; `links: [id, id]` = interconnected with / talks to
- `files: [src/audio/**, config.py]` under a component declares which paths it owns — keep it current; it is how the live view knows which component you are really working in, including when you revisit finished work
- `{#id}`s are stable — never rename, only add or remove nodes
- if a component's job is storing or distilling KNOWLEDGE (a vault, research notes, learnings) rather than producing the product itself, add an indented `kind: knowledge` line under its heading — the map renders it as a knowledge organ. If a component is a HUMAN step (a person must act — review, approve, post by hand), mark it `kind: human` instead — it renders dashed in its own color so the owner can spot where they enter the loop. A component whose output is an operable artifact (a local console, dashboard, generated page) may add an indented `url:` line — the card becomes clickable and opens it; omit kind:/url: for everything else
- open tasks carry an indented `from:` line naming their provenance — `from: agent` when YOU are declaring it as your own imminent build intent (the owner corrects these on sight if wrong), `from: roadmap` when it comes from planning documents (durable intent, backloggable); omit when neither
- new work NEVER creates a component by default: it lands as your session todos plus tasks under the component whose files it touches. Add a NEW component only when the system grows a durable new part. Durable is not a prediction — test it NOW: something else already depends on it (load-bearing), deleting it would change what the product does, you can name a plausible second task for it, and it owns files no component claims. Record the addition under `## decisions`. Time corrects mistakes cheaply: merge a card back into its neighbor if no second change ever comes; promote a task to a card when work keeps clustering in files its siblings never touch. Remove a component only when that part is deleted from the product
- before ending a session, graduate your plan-worthy completed todos into PLAN.md as `[x]` tasks (with `by:`) — housekeeping todos stay out of the plan
- record any plan-affecting decision under `## decisions` BEFORE implementing it

## PLAN.md and OpenSpec

`PLAN.md` is the owner's map of this repository for
[agenttrail](https://github.com/sodiumsun/agenttrail). OpenSpec changes are the
units of work. They work together like this:

- A component in `PLAN.md` is a durable part of the dotfiles (bootstrap, setup,
  shell, profiles, apps, agents, validate, docs). An OpenSpec change is one
  piece of work inside one or more components.
- When you start `openspec-apply-change`, mark the matching `PLAN.md` task
  `[~]` (add a task under the component that owns the files if none exists),
  with `by:` and a `tech:` line naming the change, e.g.
  `tech: openspec/changes/add-llms-txt`.
- When the change is verified, flip the task to `[x]` and cite the
  implementing file or commit on its `tech:` line. Archiving the change does
  not remove the task.
- Record decisions that change the plan under `## decisions` in `PLAN.md`, and
  design detail in the change's `design.md`.
- `PLAN.md`, `CLAUDE.md` and `.agenttrail/` stay in the repository:
  `bootstrap.sh` excludes `*.md` and `.agenttrail/` from its rsync into
  `$HOME`. The agenttrail Claude Code hooks live in the untracked
  `.claude/settings.local.json`.
