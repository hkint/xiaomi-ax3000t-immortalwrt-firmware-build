#!/usr/bin/env bash
set -euo pipefail

# 参数：上游 OpenWrt 源码目录
SRC="${1:?usage: prepare-feeds.sh <openwrt-src>}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SRC"

# Ensure appended feeds start on a new line, then append the custom feed list.
printf '\n' >> feeds.conf.default
cat "$SCRIPT_DIR/../feeds.conf" >> feeds.conf.default
