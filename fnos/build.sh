#!/usr/bin/env bash
# 构建飞牛 fnOS Docker 版 PanWatch .fpk。
#
# 用法：
#   ./build.sh                 # 使用默认版本 0.26.1，生成无签名调试包
#   ./build.sh 0.26.1          # 指定 fpk 版本
#   PANWATCH_IMAGE_TAG=latest ./build.sh 0.26.1
#   ./build.sh 0.26.1 --sign   # 使用已导入的开发者证书签名

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VERSION="${1:-${PANWATCH_VERSION:-0.26.1}}"
IMAGE_TAG="${PANWATCH_IMAGE_TAG:-$VERSION}"
SIGN_MODE="${2:-}"
FNPACK_BIN="${FNPACK:-fnpack}"

if ! printf '%s' "$VERSION" | grep -Eq '^[0-9A-Za-z][0-9A-Za-z._-]*$'; then
  echo "版本号格式不合法：$VERSION" >&2
  exit 1
fi

if ! command -v "$FNPACK_BIN" >/dev/null 2>&1; then
  echo "未找到 fnpack。请从 https://developer.fnnas.com/docs/cli/fnpack/ 下载并加入 PATH。" >&2
  exit 1
fi

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

cp -R "$SCRIPT_DIR/panwatch/." "$WORK_DIR/"

# 让 fpk 版本、镜像 tag 与发布版本保持一致。
sed -i.bak -e "s|^version  *=.*|version               = ${VERSION}|" "$WORK_DIR/manifest"
sed -i.bak -e "s|image: sunxiao0721/panwatch:.*|image: sunxiao0721/panwatch:${IMAGE_TAG}|" \
  "$WORK_DIR/app/docker/docker-compose.yaml"
rm -f "$WORK_DIR/manifest.bak" "$WORK_DIR/app/docker/docker-compose.yaml.bak"

mkdir -p "$SCRIPT_DIR/dist"

if [ "$SIGN_MODE" = "--sign" ]; then
  (cd "$WORK_DIR" && "$FNPACK_BIN" build)
else
  (cd "$WORK_DIR" && "$FNPACK_BIN" build --nosign)
fi

mv "$WORK_DIR/panwatch.fpk" "$SCRIPT_DIR/dist/panwatch-${VERSION}.fpk"

echo "已生成：$SCRIPT_DIR/dist/panwatch-${VERSION}.fpk"
echo "镜像：sunxiao0721/panwatch:${IMAGE_TAG}"
