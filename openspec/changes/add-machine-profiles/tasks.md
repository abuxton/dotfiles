# Tasks

- [x] 1.1 Add `machines/` (load.sh, default/home/work, hosts, gitconfigs, README)
- [x] 1.2 Load profiles through `dotfiles_profiles` in `.zshrc` and `.bash_profile`; filter the `nomad` plugin
- [x] 1.3 Tag Consul, Nomad and Instruqt parts of `.hashicorp_profile`
- [x] 1.4 Read Dropbox secrets only when present
- [x] 1.5 Replace `/Users/abuxton` with `$HOME`/`~`; `GITHUB_USER` from git config
- [x] 1.6 `.gitconfig` include; move Vault Radar and GCM to `home.gitconfig`
- [x] 1.7 `setup.sh --machine NAME`: write the name, link the machine gitconfig
- [x] 1.8 `brewfile-setup.sh` uses `Brewfile.<machine>`; validate reports the machine
- [x] 1.9 Tests: `tests/test-machine-profiles.sh` (bash + zsh); startup test still passes
- [x] 1.10 Docs and CHANGELOG
- [x] 1.11 Verify on this Mac: same profiles, git config and plugins as before
- [x] 2.1 Opt-in profiles by tag; `machines/tags` and `dotfiles_unknown_tags`
- [x] 2.2 Machines: home, work (`abuxton-VC9K654WF7`), work2, default; Vault Radar on work only
- [x] 2.3 Tags in profiles: vault-ent, ghe, hashicorp-work, octoprint, mongodb
- [x] 2.4 Remove hashiqube, `hashicorp_health`, `tfx` install, `hashicorp_ipv6_disable`; add `ipv6` to `.osx` (`tests/test-osx-ipv6.sh`)
- [x] 2.5 `DOTFILES_AWS_PROFILE` replaces `AWS_WORK_PROFILE`; gcloud SDK moves to `.gcloud_profile`
