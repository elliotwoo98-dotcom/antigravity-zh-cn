#!/bin/bash
set -euo pipefail

APP_PATH="/Applications/Antigravity.app"
RESOURCES_DIR="$APP_PATH/Contents/Resources"
ASAR_FILE="$RESOURCES_DIR/app.asar"
PATCH_DIR="$HOME/.antigravity_chinese_patch"
BACKUP_FILE="$PATCH_DIR/backups/latest-unpatched.asar"
PLIST_PATH="$HOME/Library/LaunchAgents/com.antigravity.autopatch.plist"
LAUNCH_DOMAIN="gui/$(id -u)"
APP_WAS_RUNNING=0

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

[ "$(uname -s)" = "Darwin" ] || { echo "卸载失败：此插件仅支持 macOS。" >&2; exit 1; }

echo "开始卸载 Antigravity 持续汉化插件..."

launchctl bootout "$LAUNCH_DOMAIN" "$PLIST_PATH" 2>/dev/null || true
rm -f "$PLIST_PATH"

if [ -f "$BACKUP_FILE" ] && [ -d "$RESOURCES_DIR" ]; then
    if pgrep -f "$APP_PATH" >/dev/null 2>&1; then
        APP_WAS_RUNNING=1
        osascript -e 'tell application "Antigravity" to quit' >/dev/null 2>&1 || true
        wait_count=0
        while pgrep -f "$APP_PATH" >/dev/null 2>&1 && [ "$wait_count" -lt 10 ]; do
            sleep 1
            wait_count=$((wait_count + 1))
        done
        if pgrep -f "$APP_PATH" >/dev/null 2>&1; then
            echo "卸载失败：Antigravity 仍在运行，请关闭后重试。" >&2
            exit 1
        fi
    fi

    if ! replace_with_finder "$BACKUP_FILE"; then
        echo "卸载失败：无法恢复原始 app.asar，备份仍保留在 $BACKUP_FILE。" >&2
        exit 1
    fi
    echo "已恢复安装补丁前的 app.asar。"
elif [ -d "$APP_PATH" ]; then
    echo "未找到原始 app.asar 备份；当前界面会在 Antigravity 下次官方更新后恢复。"
fi

rm -rf "$PATCH_DIR"

if [ "$APP_WAS_RUNNING" -eq 1 ]; then
    open "$APP_PATH" || true
fi

echo "卸载成功。后台任务和本地汉化文件已清除。"
