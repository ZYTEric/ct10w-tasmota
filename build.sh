#!/usr/bin/env bash
# ============================================================================
#  CT10W 社区固件 —— 构建脚本
#
#  作用：拉取指定版本的 Tasmota 源码 → 打上本仓库的补丁 → 编译固件
#  用法：./build.sh                 # 默认构建 v15.1.0 / env:tasmota-ir-zh
#        TASMOTA_TAG=v15.1.0 ./build.sh
#        ENVNAME=tasmota-ir-zh ./build.sh
#  产物：dist/ct10w-tasmota-ir-zh-<tag>.bin
# ============================================================================
set -euo pipefail

TAG="${TASMOTA_TAG:-v15.1.0}"
ENVNAME="${ENVNAME:-tasmota-ir-zh}"
ROOT="$(cd "$(dirname "$0")" && pwd)"
WORK="$ROOT/.work"
DIST="$ROOT/dist"
SRC="$WORK/Tasmota-${TAG#v}"

command -v pio >/dev/null 2>&1 || {
  cat >&2 <<'HINT'
[错误] 找不到 pio（PlatformIO）。

请安装固定的版本组合，新版 PlatformIO 会因
    No module named 'SCons.Tool.FortranCommon'
编译失败：

    pip install "platformio==6.1.18" "scons==4.5.2"
HINT
  exit 1
}

mkdir -p "$WORK" "$DIST"

if [ ! -d "$SRC" ]; then
  echo ">> 下载 Tasmota $TAG"
  curl -fL --retry 3 --retry-delay 2 \
    -o "$WORK/tasmota-$TAG.tar.gz" \
    "https://github.com/arendst/Tasmota/archive/refs/tags/$TAG.tar.gz"
  mkdir -p "$SRC"
  tar -xzf "$WORK/tasmota-$TAG.tar.gz" -C "$SRC" --strip-components=1
fi

echo ">> 应用补丁"
cd "$SRC"
for p in "$ROOT"/patches/*.patch; do
  [ -e "$p" ] || continue
  name="$(basename "$p")"
  if git apply --check "$p" >/dev/null 2>&1; then
    git apply "$p"; echo "   已应用 $name"
  elif patch -p1 --dry-run --forward < "$p" >/dev/null 2>&1; then
    patch -p1 --forward < "$p"; echo "   已应用 $name (patch)"
  else
    echo "   跳过 $name（已应用或不适用）"
  fi
done
cp "$ROOT/platformio_override.ini" .

echo ">> 编译 env:$ENVNAME"
pio run -e "$ENVNAME"

OUT="$DIST/ct10w-${ENVNAME}-${TAG}.bin"
cp ".pio/build/$ENVNAME/firmware.bin" "$OUT"

echo
echo ">> 完成"
ls -l "$OUT"
sha256sum "$OUT"
