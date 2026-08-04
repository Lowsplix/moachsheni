#!/usr/bin/env bash
# email-connect engine: drive one gws (Google Workspace CLI) install against
# several Google accounts, and keep every one of them logged in.
#
# gws has no built-in multi-account support. The workaround is one config dir
# per account, selected with GOOGLE_WORKSPACE_CLI_CONFIG_DIR. This script keeps
# the account list in a single file and does the routing for you.
#
# Accounts file (default ~/.config/gws/accounts.conf), one "slug=email" per line:
#   main=you@gmail.com
#   biz=you@yourcompany.com
#
# The browser approval during a login is done by a human (or by an agent driving
# a local browser). This script never types a password and never bypasses a 2FA
# or passkey prompt.
#
# Usage:
#   gws-accounts.sh add    <slug> <email>       register an account
#   gws-accounts.sh list                        show every account and its state
#   gws-accounts.sh run    <slug> <gws args...> run any gws command as that account
#   gws-accounts.sh check  <slug|all>           live Gmail ping -> OK / WRONG / FAIL
#   gws-accounts.sh status <slug>               local token state, no API call
#   gws-accounts.sh start  <slug>               begin login, print URL=..., run in bg
#   gws-accounts.sh wait   <slug>               block until that login finishes
#   gws-accounts.sh cancel <slug>               kill a stuck login
#   gws-accounts.sh selftest                    self-check, no network, no accounts touched
set -uo pipefail

GWS_BIN="${GWS_BIN:-gws}"
GWS_ROOT="${GWS_ROOT:-$HOME/.config/gws}"
CONF="${GWS_ACCOUNTS_CONF:-$GWS_ROOT/accounts.conf}"
RUNDIR="${TMPDIR:-/tmp}/gws-accounts"

# --- accounts file -----------------------------------------------------------

# Strip comments and whitespace, keep only well-formed slug=email lines.
conf_lines() {
  [ -f "$CONF" ] || return 0
  sed -e 's/#.*//' -e 's/[[:space:]]//g' "$CONF" | grep -E '^[A-Za-z0-9_-]+=[^@]+@[^@]+$'
}

slugs() { conf_lines | cut -d= -f1; }

acct_email() { conf_lines | grep -E "^$1=" | cut -d= -f2- | head -1; }

# A slug becomes a directory name, so validate it before it ever touches a path.
valid_slug() { printf '%s' "${1:-}" | grep -qE '^[A-Za-z0-9_-]{1,32}$'; }

known_slug() {
  valid_slug "${1:-}" || { echo "invalid account name: '${1:-}' (letters, digits, - and _ only)" >&2; return 1; }
  if [ -z "$(acct_email "$1")" ]; then
    echo "unknown account: $1" >&2
    echo "known accounts: $(slugs | tr '\n' ' ')" >&2
    echo "add one with: $(basename "$0") add <slug> <email>" >&2
    return 1
  fi
}

cfgdir() { echo "$GWS_ROOT/$1"; }

# --- commands ----------------------------------------------------------------

cmd_add() {
  local slug="${1:-}" email="${2:-}"
  [ -n "$slug" ] && [ -n "$email" ] || { echo "usage: add <slug> <email>" >&2; return 1; }
  valid_slug "$slug" || { echo "invalid account name: '$slug' (letters, digits, - and _ only)" >&2; return 1; }
  printf '%s' "$email" | grep -qE '^[^@[:space:]]+@[^@[:space:]]+$' || { echo "that does not look like an email: $email" >&2; return 1; }
  [ -z "$(acct_email "$slug")" ] || { echo "account '$slug' already exists ($(acct_email "$slug"))" >&2; return 1; }

  local dir; dir="$(cfgdir "$slug")"
  mkdir -p "$dir" "$(dirname "$CONF")"
  if [ -f "$GWS_ROOT/client_secret.json" ]; then
    cp "$GWS_ROOT/client_secret.json" "$dir/"
  else
    echo "NOTE: no $GWS_ROOT/client_secret.json yet." >&2
    echo "      Create one OAuth desktop client in Google Cloud Console, save it there," >&2
    echo "      then copy it into $dir/ before logging in. See references/oauth-setup.md." >&2
  fi
  printf '%s=%s\n' "$slug" "$email" >> "$CONF"
  echo "added $slug -> $email  ($dir)"
  echo "next: $(basename "$0") start $slug     then approve in the browser, then: wait $slug"
}

cmd_list() {
  local n=0
  while IFS= read -r slug; do
    [ -n "$slug" ] || continue
    n=$((n + 1))
    printf '%-12s %-32s %s\n' "$slug" "$(acct_email "$slug")" "$(cfgdir "$slug")"
  done < <(slugs)
  [ "$n" -gt 0 ] || echo "no accounts yet. add one with: $(basename "$0") add <slug> <email>"
}

cmd_run() {
  local slug="${1:-}"; shift || true
  known_slug "$slug" || return 1
  [ $# -gt 0 ] || { echo "usage: run <slug> <gws args...>" >&2; return 1; }
  GOOGLE_WORKSPACE_CLI_CONFIG_DIR="$(cfgdir "$slug")" "$GWS_BIN" "$@"
}

# Live ping. Also reports which address the token is actually bound to, which
# catches the most common setup mistake: approving the wrong Google account.
cmd_check_one() {
  local slug="$1" want got
  want="$(acct_email "$slug")"
  got="$(GOOGLE_WORKSPACE_CLI_CONFIG_DIR="$(cfgdir "$slug")" "$GWS_BIN" gmail users getProfile \
        --params '{"userId":"me"}' 2>/dev/null \
        | sed -n 's/.*"emailAddress"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -1)"
  if [ -z "$got" ]; then
    echo "FAIL  $slug ($want) -> not logged in or token dead. Fix: start $slug"
    return 1
  elif [ "$got" != "$want" ]; then
    echo "WRONG $slug -> expects $want but the token belongs to $got. Fix: start $slug and pick $want"
    return 1
  fi
  echo "OK    $slug ($want)"
}

cmd_check() {
  local target="${1:-all}" rc=0
  if [ "$target" = all ]; then
    [ -n "$(slugs)" ] || { echo "no accounts yet. add one with: $(basename "$0") add <slug> <email>"; return 0; }
    while IFS= read -r slug; do
      [ -n "$slug" ] || continue
      cmd_check_one "$slug" || rc=1
    done < <(slugs)
    return $rc
  fi
  known_slug "$target" || return 1
  cmd_check_one "$target"
}

# Local only. Says whether a token exists, not whether Google still accepts it.
cmd_status() {
  local slug="${1:-}"
  known_slug "$slug" || return 1
  GOOGLE_WORKSPACE_CLI_CONFIG_DIR="$(cfgdir "$slug")" "$GWS_BIN" auth status 2>/dev/null | python3 -c "
import sys, json
raw = sys.stdin.read()
try:
    d = json.loads(raw[raw.index('{'):raw.rindex('}') + 1])
    print(json.dumps({k: d.get(k) for k in ('user', 'token_valid', 'has_refresh_token')}))
except Exception as e:
    print('could not read auth status:', e)
"
}

cmd_start() {
  local slug="${1:-}"; shift || true
  known_slug "$slug" || return 1
  local email dir log pidf
  email="$(acct_email "$slug")"; dir="$(cfgdir "$slug")"
  mkdir -p "$RUNDIR"; log="$RUNDIR/$slug.log"; pidf="$RUNDIR/$slug.pid"
  : > "$log"

  GOOGLE_WORKSPACE_CLI_CONFIG_DIR="$dir" nohup "$GWS_BIN" auth login "$@" >"$log" 2>&1 &
  local pid=$!
  echo "$pid" > "$pidf"
  disown 2>/dev/null || true

  local url=""
  for _ in $(seq 1 50); do
    url=$(grep -Eo 'https://accounts\.google\.com/o/oauth2/auth[^[:space:]]*' "$log" | head -1)
    [ -n "$url" ] && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.2
  done
  if [ -z "$url" ]; then
    echo "ERROR: gws did not print a consent URL. Its output was:" >&2
    cat "$log" >&2
    rm -f "$pidf"
    return 1
  fi

  local port; port=$(printf '%s' "$url" | grep -Eo 'localhost%3A[0-9]+|localhost:[0-9]+' | grep -Eo '[0-9]+' | head -1)
  echo "ACCOUNT=$slug"
  echo "EMAIL=$email"
  echo "PID=$pid"
  echo "PORT=${port:-?}"
  echo "URL=$url"
  echo "# Open that URL in a browser ON THIS MACHINE, sign in as $email, click through"
  echo "# the unverified-app warning (Advanced -> Go to ... (unsafe)), then Allow."
  echo "# Then run: $(basename "$0") wait $slug"
}

cmd_wait() {
  local slug="${1:-}"
  known_slug "$slug" || return 1
  local pidf="$RUNDIR/$slug.pid" log="$RUNDIR/$slug.log"
  [ -f "$pidf" ] || { echo "no login in progress for $slug (run start first)" >&2; return 1; }
  local pid; pid=$(cat "$pidf")
  for _ in $(seq 1 90); do
    kill -0 "$pid" 2>/dev/null || break
    sleep 1
  done
  if kill -0 "$pid" 2>/dev/null; then
    echo "TIMEOUT: no approval after 90s. The login is still waiting. Last lines:"
    tail -5 "$log"
    return 1
  fi
  echo "--- login output ---"; cat "$log"
  rm -f "$pidf"
  echo "--- verify ---"; cmd_check_one "$slug"
}

cmd_cancel() {
  local slug="${1:-}"
  known_slug "$slug" || return 1
  local pidf="$RUNDIR/$slug.pid"
  [ -f "$pidf" ] && kill "$(cat "$pidf")" 2>/dev/null
  rm -f "$pidf"
  echo "cancelled $slug"
}

# Parsing and slug validation are the only real logic here, so check them.
cmd_selftest() {
  local tmp rc=0
  tmp="$(mktemp -d)"
  CONF="$tmp/accounts.conf"
  GWS_ROOT="$tmp/root"
  cat > "$CONF" <<'EOF'
# a comment
main=you@gmail.com

  biz = you@company.com
bad line without equals
oops=not-an-email
EOF
  assert() { [ "$2" = "$3" ] || { echo "FAIL $1: got '$2', want '$3'" >&2; rc=1; }; }
  assert "slugs"        "$(slugs | tr '\n' ',')"   "main,biz,"
  assert "email main"   "$(acct_email main)"       "you@gmail.com"
  assert "email biz"    "$(acct_email biz)"        "you@company.com"
  assert "junk dropped" "$(acct_email oops)"       ""
  assert "cfgdir"       "$(cfgdir biz)"            "$tmp/root/biz"
  valid_slug "ok-1_A"        || { echo "FAIL valid_slug rejected a good slug" >&2; rc=1; }
  valid_slug "../escape"     && { echo "FAIL valid_slug accepted a path escape" >&2; rc=1; }
  valid_slug ""              && { echo "FAIL valid_slug accepted empty" >&2; rc=1; }
  known_slug nope 2>/dev/null && { echo "FAIL known_slug accepted an unknown slug" >&2; rc=1; }
  rm -rf "$tmp"
  [ "$rc" -eq 0 ] && echo "selftest OK"
  return $rc
}

case "${1:-}" in
  add)      shift; cmd_add "$@" ;;
  list)     shift; cmd_list "$@" ;;
  run)      shift; cmd_run "$@" ;;
  check)    shift; cmd_check "$@" ;;
  status)   shift; cmd_status "$@" ;;
  start)    shift; cmd_start "$@" ;;
  wait)     shift; cmd_wait "$@" ;;
  cancel)   shift; cmd_cancel "$@" ;;
  selftest) shift; cmd_selftest ;;
  *) sed -n '/^# Usage:/,/^set -uo/p' "$0" | sed -e 's/^# \{0,1\}//' -e '/^set -uo/d'; exit 1 ;;
esac
