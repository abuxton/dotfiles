#!/usr/bin/env bash
# Tests for the service status (github_status, gitlab_status, git_hosts_status) and
# local SSH (ssh_status) functions in .github_profile. No network is needed.
set -eu

repo=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-gitstatus.XXXXXX")
trap 'rm -rf -- "$work"' EXIT
fail=0
pass() { echo "✓ $*"; }
bad() { echo "✗ $*" >&2; fail=1; }

# Load only the status section: the rest of the profile reads tokens and sets up git-secrets.
sed -n '/^# --- GitHub \/ GitLab service status/,$p' "$repo/.github_profile" > "$work/status.sh"
for fn in git_hosts_status ssh_status ssh_debug ssh_agent_restart ssh_trust_host; do
  grep -q "function $fn" "$work/status.sh" && pass "$fn defined" || { bad "$fn missing"; exit 1; }
done

cat > "$work/gh-ok.json" <<'J'
{"status":{"indicator":"none","description":"All Systems Operational"},
 "components":[{"name":"Git Operations","status":"operational","group":false},
               {"name":"Visit www.githubstatus.com for more information","status":"operational","group":false}],
 "incidents":[],"scheduled_maintenances":[]}
J
cat > "$work/gh-bad.json" <<'J'
{"status":{"indicator":"major","description":"Partial System Outage"},
 "components":[{"name":"Git Operations","status":"operational","group":false},
               {"name":"Actions","status":"major_outage","group":false}],
 "incidents":[{"name":"Actions delayed","status":"investigating","shortlink":"https://stspg.io/x"}],
 "scheduled_maintenances":[]}
J
cat > "$work/gl-ok.json" <<'J'
{"result":{"status_overall":{"status":"Operational","status_code":100},
 "status":[{"name":"API","status":"Operational","status_code":100}],
 "incidents":[],"maintenance":{"active":[],"upcoming":[]}}}
J
cat > "$work/gl-bad.json" <<'J'
{"result":{"status_overall":{"status":"Degraded Performance","status_code":300},
 "status":[{"name":"API","status":"Operational","status_code":100},
           {"name":"CI/CD","status":"Degraded Performance","status_code":300}],
 "incidents":[{"name":"Slow CI runners","_id":"abc"}],"maintenance":{"active":[],"upcoming":[]}}}
J

run() { # $1 = shell, $2 = gh fixture, $3 = gl fixture, rest = command
  local sh=$1 gh=$2 gl=$3; shift 3
  GITHUB_STATUS_URL="file://$work/$gh" GITLAB_STATUS_URL="file://$work/$gl" \
    "$sh" -c ". '$work/status.sh'; $*; echo rc=\$?" 2>&1
}

for sh in bash zsh; do
  out=$(run "$sh" gh-ok.json gl-ok.json git_hosts_status)
  [[ "$out" == *"✓ GitHub: All Systems Operational"* && "$out" == *"✓ GitLab: Operational"* && "$out" == *rc=0 ]] \
    && pass "$sh: operational -> rc 0" || bad "$sh operational: $out"
  [[ "$out" != *"Git Operations"* ]] && pass "$sh: healthy components hidden by default" || bad "$sh default filter: $out"

  out=$(run "$sh" gh-ok.json gl-ok.json github_status -a)
  [[ "$out" == *"✓ Git Operations: operational"* && "$out" != *"Visit "* ]] \
    && pass "$sh: -a lists components" || bad "$sh -a: $out"

  out=$(run "$sh" gh-bad.json gl-ok.json github_status)
  [[ "$out" == *"✗ Actions: major outage"* && "$out" == *"Incident: Actions delayed"* && "$out" == *rc=1 ]] \
    && pass "$sh: GitHub outage reported, rc 1" || bad "$sh github outage: $out"

  out=$(run "$sh" gh-ok.json gl-bad.json gitlab_status)
  [[ "$out" == *"⚠ GitLab: Degraded Performance"* && "$out" == *"⚠ CI/CD: Degraded Performance"* \
     && "$out" == *"Incident: Slow CI runners"* && "$out" == *rc=1 ]] \
    && pass "$sh: GitLab degradation reported, rc 1" || bad "$sh gitlab degraded: $out"

  out=$(run "$sh" missing.json gl-ok.json git_hosts_status)
  [[ "$out" == *"could not reach"* && "$out" == *rc=2 ]] \
    && pass "$sh: unreachable endpoint -> rc 2" || bad "$sh unreachable: $out"
done

# --- ssh_status agent checks (-n: no network) ---
sshrun() { # $1 = shell, $2 = SSH_AUTH_SOCK
  SSH_AUTH_SOCK="$2" "$1" -c ". '$work/status.sh'; ssh_status -n github.com; echo rc=\$?" 2>&1
}
# A socket that accepts connections but never answers, like a wedged agent.
python3 - "$work/hung.sock" <<'PYS' &
import socket, sys, time
s = socket.socket(socket.AF_UNIX); s.bind(sys.argv[1]); s.listen(5)
conns = []
end = time.time() + 60
s.settimeout(1)
while time.time() < end:
    try: conns.append(s.accept()[0])
    except OSError: pass
PYS
hung_pid=$!
ssh-agent -a "$work/live.sock" >/dev/null
live_pid=$(pgrep -f "ssh-agent -a $work/live.sock" | head -1)
trap 'kill $hung_pid $live_pid 2>/dev/null; rm -rf -- "$work"' EXIT
for _ in 1 2 3 4 5; do [ -S "$work/hung.sock" ] && break; sleep 0.2; done

for sh in bash zsh; do
  out=$(sshrun "$sh" "$work/nope.sock")
  [[ "$out" == *"✗ agent: socket missing"* && "$out" == *rc=1 ]] && pass "$sh: missing agent socket reported" || bad "$sh missing socket: $out"

  out=$(sshrun "$sh" "$work/live.sock")
  [[ "$out" == *"⚠ agent: responding, no keys loaded"* ]] && pass "$sh: live agent detected" || bad "$sh live agent: $out"
  [[ "$out" != *"authentication:"* ]] && pass "$sh: -n skips network checks" || bad "$sh -n: $out"

  start=$SECONDS
  out=$(sshrun "$sh" "$work/hung.sock")
  [[ "$out" == *"✗ agent: not responding"* && "$out" == *rc=1 ]] && pass "$sh: hung agent detected" || bad "$sh hung agent: $out"
  [ $((SECONDS - start)) -lt 15 ] && pass "$sh: hung agent check is time-limited" || bad "$sh hung check took $((SECONDS - start))s"
done

exit "$fail"
