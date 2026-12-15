# Tasks

## 1. Agent index

- [ ] 1.1 Write `llms.txt` (H1, summary, run order, rules, link sections)
- [ ] 1.2 Exclude `llms.txt` from `bootstrap.sh` rsync
- [ ] 1.3 Assert the exclude in `tests/test-strap-integration.sh`

## 2. Documentation

- [ ] 2.1 README: "Running with an AI agent" subsection and Contents/Documentation entries
- [ ] 2.2 CHANGELOG `[Unreleased]` entry

## 3. Diagram

- [ ] 3.1 Add the llms.txt entry node to `bootstrap-order.workflow.json`, pin revision
- [ ] 3.2 Regenerate HTML with Archify `finalize`, export SVG
- [ ] 3.3 Update `docs/diagrams/README.md` lane table

## 4. Verify

- [ ] 4.1 Run `tests/test-strap-integration.sh`, `bash -n bootstrap.sh`, `openspec validate add-llms-txt`
- [ ] 4.2 Confirm no reference to private resources in changed files
