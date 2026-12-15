# Tasks

## 1. Agent index

- [x] 1.1 Write `llms.txt` (H1, summary, run order, rules, link sections)
- [x] 1.2 Exclude `llms.txt` from `bootstrap.sh` rsync
- [x] 1.3 Assert the exclude in `tests/test-strap-integration.sh`

## 2. Documentation

- [x] 2.1 README: "Running with an AI agent" subsection and Contents/Documentation entries
- [x] 2.2 CHANGELOG `[Unreleased]` entry

## 3. Diagram

- [x] 3.1 Add the llms.txt entry node to `bootstrap-order.workflow.json`, pin revision
- [x] 3.2 Regenerate HTML with Archify `finalize`, export SVG
- [x] 3.3 Update `docs/diagrams/README.md` lane table

## 4. Verify

- [x] 4.1 Run `tests/test-strap-integration.sh`, `bash -n bootstrap.sh`, `openspec validate add-llms-txt`
- [x] 4.2 Confirm no reference to private resources in changed files
