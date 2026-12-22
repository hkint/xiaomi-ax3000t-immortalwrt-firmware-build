#!/usr/bin/env bash
set -euo pipefail

# 参数：上游 OpenWrt 源码目录、本仓库的 defconfig 配置片段。
SRC="${1:?usage: prepare-build.sh <openwrt-src> <config-fragment>}"
FRAGMENT="${2:?usage: prepare-build.sh <openwrt-src> <config-fragment>}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SRC="$(cd -- "$SRC" && pwd)"
FRAGMENT="$(cd -- "$(dirname -- "$FRAGMENT")" && pwd)/$(basename -- "$FRAGMENT")"
cd "$SRC"

# 校验构建所需文件，避免在中途失败后留下不完整配置。
for file in \
  defconfig/mt7981-ax3000.config \
  package/base-files/files/bin/config_generate \
  "$FRAGMENT"; do
  [ -f "$file" ] || {
    echo "missing required build file: $file" >&2
    exit 1
  }
done

# 固件默认 LAN 地址。
perl -pi -e 's/192\.168\.1\.1/192.168.31.1/g' \
  package/base-files/files/bin/config_generate
grep -q '192\.168\.31\.1' package/base-files/files/bin/config_generate

# 首次启动时启用 TCP BBR拥塞控制。
mkdir -p package/base-files/files/etc/sysctl.d
cat > package/base-files/files/etc/sysctl.d/10-bbr.conf <<'EOF'
net.ipv4.tcp_congestion_control=bbr
EOF

# 安装独立首启脚本，集中维护 Wi-Fi AP 与 LAN/IPv6 配置。
DEFAULTS_SOURCE="$SCRIPT_DIR/99-ax3000t-defaults.sh"
DEFAULTS_TARGET="package/base-files/files/etc/uci-defaults/99-ax3000t-defaults"
[ -f "$DEFAULTS_SOURCE" ] || {
  echo "missing AX3000T defaults script: $DEFAULTS_SOURCE" >&2
  exit 1
}
mkdir -p "$(dirname "$DEFAULTS_TARGET")"
cp "$DEFAULTS_SOURCE" "$DEFAULTS_TARGET"
chmod 0755 "$DEFAULTS_TARGET"

# 清除上游多设备选择，只保留 AX3000T MTK U-Boot 设备。
awk '!/^#? ?CONFIG_TARGET_DEVICE_/ && !/^CONFIG_PACKAGE_/' \
  defconfig/mt7981-ax3000.config > .config
cat "$FRAGMENT" >> .config
