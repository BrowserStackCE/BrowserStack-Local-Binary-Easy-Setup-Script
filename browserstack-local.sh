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

fail() { echo "[FAIL] $*"; exit 1; }

# --- 1. Download the binary only if it is missing -----------------------------
if [ ! -x "$BIN" ]; then
  case "$(uname -m)" in
    arm64) ZIP="BrowserStackLocal-darwin-arm64.zip" ;;
    *)     ZIP="BrowserStackLocal-darwin-x64.zip" ;;
  esac
  echo "[INFO] Downloading $ZIP ..."
  mkdir -p "$DIR" || fail "Cannot create $DIR"
  curl -fL -o "$DIR/bs.zip" "https://www.browserstack.com/browserstack-local/$ZIP" \
    || fail "Download failed. Check your internet / VPN and try again."
  unzip -o -q "$DIR/bs.zip" -d "$DIR" || fail "Unzip failed. Delete $DIR and try again."
  rm -f "$DIR/bs.zip"
fi
chmod +x "$BIN" 2>/dev/null
xattr -d com.apple.quarantine "$BIN" 2>/dev/null
echo "[ OK ] Binary ready: $BIN"

# --- 2. Stop any old BrowserStack Local processes -----------------------------
if pgrep -f BrowserStackLocal >/dev/null 2>&1; then
  echo "[WARN] Old BrowserStackLocal process found. Stopping it..."
  pkill -9 -f BrowserStackLocal 2>/dev/null
  sleep 2
fi

# --- 3. Get the Access Key ----------------------------------------------------
KEY="$BROWSERSTACK_ACCESS_KEY"
if [ -z "$KEY" ] && [ -s "$KEY_FILE" ]; then
  KEY="$(tr -d '[:space:]' < "$KEY_FILE")"
  echo "[INFO] Using saved key (delete $KEY_FILE to reset it)."
fi
while [ -z "$KEY" ]; do
  echo "Copy your Access Key from: https://www.browserstack.com/accounts/profile/details"
  printf "Paste Access Key (hidden): "
  read -r -s KEY
  echo
  KEY="$(echo "$KEY" | tr -d '[:space:]')"
  if [ -n "$KEY" ]; then
    mkdir -p "$(dirname "$KEY_FILE")"
    ( umask 077; echo "$KEY" > "$KEY_FILE" )
    chmod 600 "$KEY_FILE"
  fi
done

# --- 4. Stop the tunnel when the script ends (Ctrl+C / window closed) ---------
stop() {
  trap - EXIT INT TERM
  [ -n "$PID" ] && kill "$PID" 2>/dev/null
  sleep 1
  pkill -9 -f BrowserStackLocal 2>/dev/null
  echo
  echo "[ OK ] Tunnel stopped."
  exit 0
}
trap stop EXIT INT TERM

# --- 5. Start the tunnel ------------------------------------------------------
echo "[INFO] Starting tunnel..."
"$BIN" --key "$KEY" --force-local > "$LOG" 2>&1 &
PID=$!

for i in $(seq 1 60); do
  grep -q "You can now access your local server" "$LOG" 2>/dev/null && break
  kill -0 "$PID" 2>/dev/null || break
  sleep 1
done

if ! grep -q "You can now access your local server" "$LOG" 2>/dev/null; then
  echo "[FAIL] Tunnel did not start. Log:"
  tail -n 8 "$LOG"
  echo
  echo "Wipe all running instances and start fresh with:"
  echo "    pkill -9 -f BrowserStackLocal; \"$SELF\""
  echo "If the key was wrong: rm \"$KEY_FILE\" and run again."
  exit 1
fi

echo
echo "[ OK ] Tunnel CONNECTED. In Website Scanner, enable 'Local Testing'."
echo "       Keep this window open. Press Ctrl+C to stop."
wait "$PID"
