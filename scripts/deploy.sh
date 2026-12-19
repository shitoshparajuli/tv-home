#!/bin/bash
# Build, sign and install the launcher on the TV, then open it.
# Settings come from tv.env (copy tv.env.example). Environment variables override it.
#   TV_IP    the TV's address            PROFILE  Samsung certificate profile name
#   MAC_IP   optional: enables the launcher's debug log to scripts/log-collector.py
set -euo pipefail
TIZEN="$HOME/tizen-studio/tools/ide/bin/tizen"
SDB="$HOME/tizen-studio/tools/sdb"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ENV_TV_IP="${TV_IP:-}"; ENV_PROFILE="${PROFILE:-}"; ENV_MAC_IP="${MAC_IP:-}"
[ -f "$ROOT/tv.env" ] && { set -a; . "$ROOT/tv.env"; set +a; }
TV_IP="${ENV_TV_IP:-${TV_IP:-}}"; PROFILE="${ENV_PROFILE:-${PROFILE:-home2}}"; MAC_IP="${ENV_MAC_IP:-${MAC_IP:-}}"
[ -n "$TV_IP" ] || { echo "Set TV_IP in tv.env (see tv.env.example)" >&2; exit 1; }
BUILD="$(mktemp -d)"
trap 'rm -rf "$BUILD"' EXIT

# Certificate Manager runs its own copy of sdb, which blocks connections. Quit it first.
pkill -f "Certificate-manager.app" 2>/dev/null || true

connect() {
  "$SDB" kill-server >/dev/null 2>&1 || true
  "$SDB" start-server >/dev/null 2>&1
  for _ in 1 2 3; do
    "$SDB" connect "$TV_IP:26101" | grep -q "connected to" && return 0
    sleep 4
  done
  echo "Could not connect to the TV at $TV_IP. Is Developer Mode on, with this Mac's IP?" >&2
  exit 1
}
connect
TARGET="$("$SDB" devices | awk -v ip="$TV_IP:26101" '$1==ip {print $3}')"

cp -R "$ROOT/launcher/." "$BUILD/"
LOG_URL=""; [ -n "$MAC_IP" ] && LOG_URL="http://$MAC_IP:8765/diag"
sed -i.bak "s#__LOG_URL__#$LOG_URL#" "$BUILD/index.html" && rm -f "$BUILD/index.html.bak"
(cd "$BUILD" && "$TIZEN" package -t wgt -s "$PROFILE" -- . | grep -E "Package File|rror")
"$TIZEN" install -n Home.wgt -t "$TARGET" -- "$BUILD" | grep -E "success|fail|rror"
"$TIZEN" run -p HmBase0001.HomeBase -t "$TARGET" | tail -1
