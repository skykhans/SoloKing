#!/usr/bin/env bash
set -euo pipefail

# 把从 Windows 导出的 SoloKing-macOS-Universal*.zip 放在同目录下，在 Mac 上双击即可：
# 1) 解压并用 xattr -cr 移除浏览器/隔空投送下载隔离属性 + ad-hoc 签名
# 2) 使用 hdiutil 生成带 /Applications 拖拽入口的标准 .dmg 安装包

DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR"

ZIP_FILE="$(ls -1t SoloKing-macOS-Universal*.zip 2>/dev/null | head -n 1 || true)"
if [[ -z "$ZIP_FILE" ]]; then
  echo "未在当前目录找到 SoloKing-macOS-Universal*.zip"
  exit 1
fi

STAGE_DIR="$(mktemp -d)"
trap 'rm -rf "$STAGE_DIR"' EXIT

echo "正在解压 $ZIP_FILE ..."
ditto -xk "$ZIP_FILE" "$STAGE_DIR/unzipped"
APP_PATH="$(find "$STAGE_DIR/unzipped" -maxdepth 2 -name "*.app" | head -n 1)"
if [[ -z "$APP_PATH" ]]; then
  echo "压缩包内未找到 .app 应用包！"
  exit 1
fi

APP_NAME="$(basename "$APP_PATH")"
echo "解除隔离属性并执行本地 ad-hoc 签名: $APP_NAME ..."
xattr -cr "$APP_PATH"
codesign --force --deep --sign - "$APP_PATH"

DMG_STAGE="$STAGE_DIR/dmg_root"
mkdir -p "$DMG_STAGE"
cp -R "$APP_PATH" "$DMG_STAGE/$APP_NAME"
ln -s /Applications "$DMG_STAGE/Applications"

OUT_DMG="$DIR/${ZIP_FILE%.zip}.dmg"
rm -f "$OUT_DMG"
echo "正在生成 DMG 安装包: $OUT_DMG ..."
hdiutil create -volname "王者三国 SoloKing" -srcfolder "$DMG_STAGE" -ov -format UDZO "$OUT_DMG"

echo "✅ 已生成 macOS DMG 安装包: $OUT_DMG"
