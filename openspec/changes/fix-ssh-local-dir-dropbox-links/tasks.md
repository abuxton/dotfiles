# Tasks

- [x] 1.1 Add `link_ssh_dir` to `setup.sh` and use it for both SSH sources
- [x] 1.2 Quote `readlink "$target"` in `create_symlink`
- [x] 1.3 `SETUP_SH_NO_MAIN=1` guard around `main "$@"`
- [x] 1.4 Add `tests/test-setup-ssh-links.sh` (symlink migration, dry run, idempotency, backups, new entries, sourcing)
- [x] 1.5 CHANGELOG entry
- [ ] 1.6 Apply on this machine and verify the launchd agent answers after a new login
