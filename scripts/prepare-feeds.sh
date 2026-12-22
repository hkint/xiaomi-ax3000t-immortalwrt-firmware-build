#!/usr/bin/env bash
set -euo pipefail

# 参数：上游 OpenWrt 源码目录
SRC="${1:?usage: prepare-feeds.sh <openwrt-src>}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SRC"

# Add custom feeds (e.g., 7dollar theme, momo).
cp "$SCRIPT_DIR/../feeds.conf" feeds.conf.custom
cat feeds.conf.custom >> feeds.conf.default