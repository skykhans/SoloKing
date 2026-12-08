#!/usr/bin/env bash
set -euo pipefail

# 在 macOS 本地一键构建并封装标准 DMG 安装包
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
VERSION="${1:-1.0.0}"
OUT_DIR="$PROJECT_ROOT/dist/macos"
APP_PATH="$OUT_DIR/王者三国 SoloKing.app"
DMG_PATH="$OUT_DIR/SoloKing-macOS-Universal-v${VERSION}.dmg"

find_godot() {
  for cand in "${GODOT_BIN:-}" "$(command -v godot 2>/dev/null || true)" \
    "/Applications/Godot.app/Contents/MacOS/Godot" \
    "/Applications/Godot_4.7.2.app/Contents/MacOS/Godot" \
    "$HOME/Applications/Godot.app/Contents/MacOS/Godot"; do
    if [[ -n "$cand" && -x "$cand" ]]; then
      echo "$cand"
      return 0
    fi
  done
  return 1
}

GODOT_EXE="$(find_godot || true)"
if [[ -z "$GODOT_EXE" ]]; then
  echo "未找到 Godot 4.7.2，可先设置 GODOT_BIN=/path/to/Godot"
  exit 1
fi

TPL_DIR="$HOME/Library/Application Support/Godot/export_templates/4.7.2.stable"
if [[ ! -f "$TPL_DIR/macos.zip" ]]; then
  echo "未找到导出模板: $TPL_DIR/macos.zip"
  echo "正在下载 Godot 4.7.2-stable 官方导出模板..."
  mkdir -p "$TPL_DIR"
  TMP_TPZ="$(mktemp -t godot_tpl).zip"
  curl -fL "https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz" -o "$TMP_TPZ"
  unzip -j -o "$TMP_TPZ" "templates/macos.zip" "templates/version.txt" -d "$TPL_DIR"
  rm -f "$TMP_TPZ"
fi

mkdir -p "$OUT_DIR"
rm -rf "$APP_PATH" "$DMG_PATH"

echo "[1/4] 预导入资源..."
"$GODOT_EXE" --headless --path "$PROJECT_ROOT" --import --quit

echo "[2/4] 导出 macOS Universal .app..."
"$GODOT_EXE" --headless --path "$PROJECT_ROOT" --export-release "macOS" "$APP_PATH"

echo "[3/4] 清理隔离属性并 ad-hoc 签名..."
xattr -cr "$APP_PATH"
codesign --force --deep --sign - "$APP_PATH"

echo "[4/4] 封装标准 DMG 安装包..."
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
cp -R "$APP_PATH" "$STAGE/王者三国 SoloKing.app"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "王者三国 SoloKing" -srcfolder "$STAGE" -ov -format UDZO "$DMG_PATH"

echo "✅ 打包完成: $DMG_PATH"
