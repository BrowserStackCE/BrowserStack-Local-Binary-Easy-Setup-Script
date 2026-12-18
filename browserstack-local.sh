#!/bin/bash
# =============================================================================
# browserstack-local.sh  -  start BrowserStack Local on macOS (simple version)
#
# ONE-TIME SETUP (Terminal):
#   chmod +x ~/Downloads/browserstack-local.sh
#   xattr -d com.apple.quarantine ~/Downloads/browserstack-local.sh   # only if macOS blocks it
#
# RUN:
#   ~/Downloads/browserstack-local.sh
#
# The key is asked every run. Use --saved-key to reuse a key you saved before.
# CLEAR A SAVED KEY: rm ~/.browserstack-local/access_key
#
# STOP: press Ctrl+C (or close the Terminal window).
# STUCK / CONFLICT: pkill -9 -f BrowserStackLocal; ~/Downloads/browserstack-local.sh
# Access Key: https://www.browserstack.com/accounts/profile/details
# =============================================================================

DIR="$HOME/.browserstack"
BIN="$DIR/BrowserStackLocal"
KEY_FILE="$HOME/.browserstack-local/access_key"
LOG="$DIR/local.log"
SELF="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
PID=""

info() { printf '\033[1;34m[INFO]\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[ OK ]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[WARN]\033[0m %s\n' "$*"; }
fail() { printf '\033[1;31m[FAIL]\033[0m %s\n' "$*"; exit 1; }

# --- 1. Download the binary only if it is missing -----------------------------
if [ ! -x "$BIN" ]; then
  case "$(uname -m)" in
    arm64) ZIP="BrowserStackLocal-darwin-arm64.zip" ;;
    *)     ZIP="BrowserStackLocal-darwin-x64.zip" ;;
  esac
  info "Downloading $ZIP ..."
  mkdir -p "$DIR" || fail "Cannot create $DIR"
  curl -fL -o "$DIR/bs.zip" "https://www.browserstack.com/browserstack-local/$ZIP" \
    || fail "Download failed. Check your internet / VPN and try again."
  unzip -o -q "$DIR/bs.zip" -d "$DIR" || fail "Unzip failed. Delete $DIR and try again."
  rm -f "$DIR/bs.zip"
fi
chmod +x "$BIN" 2>/dev/null
xattr -d com.apple.quarantine "$BIN" 2>/dev/null
ok "Binary ready: $BIN"

# --- 2. Stop any old BrowserStack Local processes -----------------------------
if pgrep -f BrowserStackLocal >/dev/null 2>&1; then
  warn "Old BrowserStackLocal process found. Stopping it..."
  pkill -9 -f BrowserStackLocal 2>/dev/null
  sleep 2
fi

# --- 3. Get the Access Key ----------------------------------------------------
KEY="$BROWSERSTACK_ACCESS_KEY"
if [ -z "$KEY" ] && [ "$1" = "--saved-key" ] && [ -s "$KEY_FILE" ]; then
  KEY="$(tr -d '[:space:]' < "$KEY_FILE")"
  info "Using saved key (from --saved-key)."
fi
while [ -z "$KEY" ]; do
  echo "Copy your Access Key from: https://www.browserstack.com/accounts/profile/details"
  printf "Paste Access Key (hidden): "
  read -r -s KEY
  echo
  KEY="$(echo "$KEY" | tr -d '[:space:]')"
done
if [ "$1" != "--saved-key" ] && [ -z "$BROWSERSTACK_ACCESS_KEY" ]; then
  printf "Save this key for next time? [y/N]: "
  read -r SAVE
  case "$SAVE" in
    y|Y) mkdir -p "$(dirname "$KEY_FILE")"; ( umask 077; echo "$KEY" > "$KEY_FILE" ); chmod 600 "$KEY_FILE"; ok "Key saved. Reuse it with: --saved-key" ;;
  esac
fi

# --- 4. Stop the tunnel when the script ends (Ctrl+C / window closed) ---------
stop() {
  trap - EXIT INT TERM
  [ -n "$PID" ] && kill "$PID" 2>/dev/null
  sleep 1
  pkill -9 -f BrowserStackLocal 2>/dev/null
  echo
  ok "Tunnel stopped."
  exit 0
}
trap stop EXIT INT TERM

# --- 5. Start the tunnel ------------------------------------------------------
info "Starting tunnel..."
"$BIN" --key "$KEY" --force-local > "$LOG" 2>&1 &
PID=$!

for i in $(seq 1 60); do
  grep -q "You can now access your local server" "$LOG" 2>/dev/null && break
  kill -0 "$PID" 2>/dev/null || break
  sleep 1
done

if ! grep -q "You can now access your local server" "$LOG" 2>/dev/null; then
  printf '\033[1;31m[FAIL]\033[0m Tunnel did not start. Log:\n'
  tail -n 8 "$LOG"
  echo
  echo "Wipe all running instances and start fresh with:"
  echo "    pkill -9 -f BrowserStackLocal; \"$SELF\""
  echo "If the key was wrong, just run again and paste the correct key."
  exit 1
fi

echo
ok "Tunnel CONNECTED. In Website Scanner, enable 'Local Testing'."
echo "       Keep this window open. Press Ctrl+C to stop."
wait "$PID"
