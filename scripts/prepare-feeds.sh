#!/usr/bin/env bash
set -euo pipefail

# 参数：上游 OpenWrt 源码目录
SRC="${1:?usage: prepare-feeds.sh <openwrt-src>}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SRC"

# 7dollar 主题仓库根目录就是包本身（Makefile 位于仓库根目录），而 OpenWrt 的
# feeds 扫描器只索引子目录中的 Makefile，作为 feed 添加不会被安装；
# 因此直接克隆到 package/，由主树扫描收录。
rm -rf "package/luci-theme-7dollar"
git clone --depth=1 "https://github.com/itsmaiGe/luci-theme-7dollar" "package/luci-theme-7dollar"

# Ensure appended feeds start on a new line, then append the custom feed list.
printf '\n' >> feeds.conf.default
cat "$SCRIPT_DIR/../feeds.conf" >> feeds.conf.default
