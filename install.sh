#!/bin/bash
set -euo pipefail

APP_PATH="/Applications/Antigravity.app"
ASAR_FILE="$APP_PATH/Contents/Resources/app.asar"
PATCH_DIR="$HOME/.antigravity_chinese_patch"
TOOLS_DIR="$PATCH_DIR/tools"
PLIST_PATH="$HOME/Library/LaunchAgents/com.antigravity.autopatch.plist"
LAUNCH_DOMAIN="gui/$(id -u)"
ASAR_PACKAGE="@electron/asar@3.4.1"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

fail() {
    echo "安装失败：$*" >&2
    exit 1
}

[ "$(uname -s)" = "Darwin" ] || fail "此插件仅支持 macOS。"
[ -f "$ASAR_FILE" ] || fail "未找到 $ASAR_FILE，请先将 Antigravity 安装到 /Applications。"
[ -f "$SCRIPT_DIR/src/patch_payload.js" ] || fail "缺少 src/patch_payload.js。"
[ -f "$SCRIPT_DIR/scripts/auto_patch.sh" ] || fail "缺少 scripts/auto_patch.sh。"

command -v node >/dev/null 2>&1 || fail "未找到 Node.js，请先安装 Node.js 10.12 或更高版本。"
command -v npm >/dev/null 2>&1 || fail "未找到 npm，请先安装 npm。"
command -v launchctl >/dev/null 2>&1 || fail "未找到 launchctl。"
command -v shasum >/dev/null 2>&1 || fail "未找到 shasum。"
NODE_BIN="$(command -v node)"
"$NODE_BIN" -e 'const [major, minor] = process.versions.node.split(".").map(Number); process.exit(major > 10 || (major === 10 && minor >= 12) ? 0 : 1)' \
    || fail "Node.js 版本过低，需要 10.12 或更高版本。"

echo "开始安装 Antigravity 持续汉化插件..."

mkdir -p "$PATCH_DIR" "$TOOLS_DIR" "$(dirname "$PLIST_PATH")"
cp "$SCRIPT_DIR/src/patch_payload.js" "$PATCH_DIR/patch_payload.js"
cp "$SCRIPT_DIR/scripts/auto_patch.sh" "$PATCH_DIR/auto_patch.sh"
chmod 0644 "$PATCH_DIR/patch_payload.js"
chmod 0755 "$PATCH_DIR/auto_patch.sh"
PAYLOAD_HASH="$(shasum -a 256 "$PATCH_DIR/patch_payload.js" | awk '{print $1}')"
printf '\n// __ANTIGRAVITY_ZH_CN_PATCH__:sha256:%s\n' "$PAYLOAD_HASH" >> "$PATCH_DIR/patch_payload.js"
printf 'NODE_BIN=%q\nPAYLOAD_HASH=%q\n' "$NODE_BIN" "$PAYLOAD_HASH" > "$PATCH_DIR/config.sh"
chmod 0600 "$PATCH_DIR/config.sh"

echo "正在准备 ASAR 工具（仅安装时需要联网）..."
npm install --prefix "$TOOLS_DIR" --no-save --no-audit --no-fund "$ASAR_PACKAGE"
[ -f "$TOOLS_DIR/node_modules/@electron/asar/bin/asar.js" ] || fail "ASAR 工具安装失败。"

cat > "$PLIST_PATH" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.antigravity.autopatch</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>$PATCH_DIR/auto_patch.sh</string>
    </array>
    <key>WatchPaths</key>
    <array>
        <string>$APP_PATH/Contents/Resources</string>
    </array>
    <key>StartInterval</key>
    <integer>300</integer>
    <key>RunAtLoad</key>
    <true/>
    <key>ProcessType</key>
    <string>Background</string>
    <key>StandardOutPath</key>
    <string>$PATCH_DIR/autopatch.log</string>
    <key>StandardErrorPath</key>
    <string>$PATCH_DIR/autopatch.error.log</string>
</dict>
</plist>
EOF

plutil -lint "$PLIST_PATH" >/dev/null
launchctl bootout "$LAUNCH_DOMAIN" "$PLIST_PATH" 2>/dev/null || true
launchctl bootstrap "$LAUNCH_DOMAIN" "$PLIST_PATH"
launchctl enable "$LAUNCH_DOMAIN/com.antigravity.autopatch"

echo "安装成功。后台任务已启动，并会在 Antigravity 更新后自动重新应用汉化。"
