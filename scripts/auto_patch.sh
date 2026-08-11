#!/bin/bash
set -euo pipefail

export PATH="/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

APP_PATH="/Applications/Antigravity.app"
RESOURCES_DIR="$APP_PATH/Contents/Resources"
ASAR_FILE="$RESOURCES_DIR/app.asar"
PATCH_DIR="$HOME/.antigravity_chinese_patch"
PAYLOAD_FILE="$PATCH_DIR/patch_payload.js"
CONFIG_FILE="$PATCH_DIR/config.sh"
ASAR_CLI="$PATCH_DIR/tools/node_modules/@electron/asar/bin/asar.js"
BACKUP_DIR="$PATCH_DIR/backups"
BACKUP_FILE="$BACKUP_DIR/latest-unpatched.asar"
LOCK_DIR="$PATCH_DIR/run.lock"
PATCH_FAMILY_MARKER="__ANTIGRAVITY_ZH_CN_PATCH__"
TEMP_DIR=""
APP_WAS_RUNNING=0

log() {
    printf '%s: %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"
}

fail() {
    log "ERROR: $*"
    exit 1
}

cleanup() {
    status=$?
    trap - EXIT INT TERM
    [ -z "$TEMP_DIR" ] || rm -rf "$TEMP_DIR"
    rm -rf "$LOCK_DIR"
    exit "$status"
}

replace_with_finder() {
    source_file=$1
    rm -f "$ASAR_FILE"
    osascript - "$source_file" "$RESOURCES_DIR" <<'APPLESCRIPT'
on run argv
    set sourceFile to POSIX file (item 1 of argv)
    set destinationFolder to POSIX file (item 2 of argv)
    tell application "Finder" to duplicate sourceFile to destinationFolder
end run
APPLESCRIPT
}

restart_if_needed() {
    if [ "$APP_WAS_RUNNING" -eq 1 ] && [ -d "$APP_PATH" ]; then
        log "Restarting Antigravity..."
        open "$APP_PATH" || true
    fi
}

acquire_lock() {
    if mkdir "$LOCK_DIR" 2>/dev/null; then
        echo "$$" > "$LOCK_DIR/pid"
        return
    fi

    existing_pid=""
    [ ! -f "$LOCK_DIR/pid" ] || existing_pid="$(cat "$LOCK_DIR/pid" 2>/dev/null || true)"
    case "$existing_pid" in
        ''|*[!0-9]*) ;;
        *)
            if kill -0 "$existing_pid" 2>/dev/null; then
                log "Another patch process is already running. Exiting."
                exit 0
            fi
            ;;
    esac

    rm -rf "$LOCK_DIR"
    mkdir "$LOCK_DIR"
    echo "$$" > "$LOCK_DIR/pid"
}

[ "$(uname -s)" = "Darwin" ] || fail "This patch only supports macOS."
mkdir -p "$PATCH_DIR"
acquire_lock
trap cleanup EXIT INT TERM

[ -f "$ASAR_FILE" ] || fail "Antigravity app.asar was not found."
[ -f "$PAYLOAD_FILE" ] || fail "Patch payload was not found. Re-run install.sh."
[ -f "$CONFIG_FILE" ] || fail "Node.js configuration was not found. Re-run install.sh."
[ -f "$ASAR_CLI" ] || fail "ASAR tool was not found. Re-run install.sh."
# shellcheck source=/dev/null
source "$CONFIG_FILE"
[ -n "${NODE_BIN:-}" ] && [ -x "$NODE_BIN" ] || fail "Configured Node.js executable is unavailable. Re-run install.sh."
[ -n "${PAYLOAD_HASH:-}" ] || fail "Patch version is missing. Re-run install.sh."
PATCH_MARKER="$PATCH_FAMILY_MARKER:sha256:$PAYLOAD_HASH"

if grep -a -q "$PATCH_MARKER" "$ASAR_FILE"; then
    log "Antigravity already has the current patch."
    exit 0
fi

SOURCE_ASAR="$ASAR_FILE"
if grep -a -q "$PATCH_FAMILY_MARKER" "$ASAR_FILE"; then
    [ -s "$BACKUP_FILE" ] || fail "An older patch is installed but its original backup is missing. Update or reinstall Antigravity, then retry."
    SOURCE_ASAR="$BACKUP_FILE"
    log "An older patch version was found. Rebuilding from the saved original app.asar."
elif grep -a -q "injectReactHook" "$ASAR_FILE"; then
    fail "A legacy patch is installed without a safe rollback source. Update or reinstall Antigravity, then retry."
fi

before_state="$(stat -f '%z:%m' "$ASAR_FILE")"
sleep 3
after_state="$(stat -f '%z:%m' "$ASAR_FILE")"
if [ "$before_state" != "$after_state" ]; then
    log "app.asar is still being updated. Deferring this patch run."
    exit 0
fi

TEMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/antigravity-zh-cn.XXXXXX")"
EXTRACT_DIR="$TEMP_DIR/extracted"
PATCHED_ASAR="$TEMP_DIR/app.asar"

log "Extracting app.asar..."
"$NODE_BIN" "$ASAR_CLI" extract "$SOURCE_ASAR" "$EXTRACT_DIR"
[ -f "$EXTRACT_DIR/dist/preload.js" ] || fail "dist/preload.js was not found in app.asar."

printf '\n' >> "$EXTRACT_DIR/dist/preload.js"
cat "$PAYLOAD_FILE" >> "$EXTRACT_DIR/dist/preload.js"
"$NODE_BIN" "$ASAR_CLI" pack "$EXTRACT_DIR" "$PATCHED_ASAR"
[ -s "$PATCHED_ASAR" ] || fail "The patched app.asar is empty."
grep -a -q "$PATCH_MARKER" "$PATCHED_ASAR" || fail "Patch marker verification failed."

if [ "$SOURCE_ASAR" = "$ASAR_FILE" ]; then
    mkdir -p "$BACKUP_DIR"
    backup_tmp="$BACKUP_FILE.tmp.$$"
    cp "$ASAR_FILE" "$backup_tmp"
    mv "$backup_tmp" "$BACKUP_FILE"
fi

if pgrep -f "$APP_PATH" >/dev/null 2>&1; then
    APP_WAS_RUNNING=1
    log "Requesting Antigravity to quit before replacing app.asar..."
    osascript -e 'tell application "Antigravity" to quit' >/dev/null 2>&1 || true
    wait_count=0
    while pgrep -f "$APP_PATH" >/dev/null 2>&1 && [ "$wait_count" -lt 10 ]; do
        sleep 1
        wait_count=$((wait_count + 1))
    done
    if pgrep -f "$APP_PATH" >/dev/null 2>&1; then
        fail "Antigravity is still running. Close it manually; the patch will retry later."
    fi
fi

log "Replacing app.asar..."
if ! replace_with_finder "$PATCHED_ASAR"; then
    log "Replacement failed. Restoring the original app.asar..."
    replace_with_finder "$BACKUP_FILE" || log "CRITICAL: Automatic restore failed. Backup: $BACKUP_FILE"
    restart_if_needed
    fail "Failed to replace app.asar."
fi

if [ ! -s "$ASAR_FILE" ] || ! grep -a -q "$PATCH_MARKER" "$ASAR_FILE"; then
    log "Post-install verification failed. Restoring the original app.asar..."
    replace_with_finder "$BACKUP_FILE" || log "CRITICAL: Automatic restore failed. Backup: $BACKUP_FILE"
    restart_if_needed
    fail "Patched app.asar verification failed."
fi

log "Patch applied and verified successfully."
restart_if_needed
