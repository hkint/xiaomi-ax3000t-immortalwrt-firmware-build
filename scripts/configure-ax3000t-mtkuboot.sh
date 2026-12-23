#!/usr/bin/env bash
set -euo pipefail

# Apply and verify the AX3000T MTK U-Boot build profile.
SRC="${1:?usage: configure-ax3000t-mtkuboot.sh <openwrt-src> <config-fragment>}"
FRAGMENT="${2:?usage: configure-ax3000t-mtkuboot.sh <openwrt-src> <config-fragment>}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SRC="$(cd -- "$SRC" && pwd)"
FRAGMENT="$(cd -- "$(dirname -- "$FRAGMENT")" && pwd)/$(basename -- "$FRAGMENT")"

"$SCRIPT_DIR/prepare-build.sh" "$SRC" "$FRAGMENT"
cd "$SRC"

# momo provides its own sing-box-extended-lite binary; never select the upstream package.
sed -i '/^CONFIG_PACKAGE_sing-box=/d; /^# CONFIG_PACKAGE_sing-box is not set$/d' .config
make defconfig

grep -qx 'CONFIG_TARGET_DEVICE_mediatek_filogic_DEVICE_xiaomi_mi-router-ax3000t-mtkuboot=y' .config
grep -qx 'CONFIG_PACKAGE_momo=y' .config
grep -qx 'CONFIG_PACKAGE_luci-app-momo=y' .config
if grep -qx 'CONFIG_PACKAGE_sing-box=y' .config; then
  echo "official sing-box package must not be selected" >&2
  exit 1
fi
grep -qx 'CONFIG_PACKAGE_kmod-mt_wifi=y' .config
grep -qx 'CONFIG_PACKAGE_luci-app-mtwifi-cfg=y' .config
while IFS= read -r pkg; do
  grep -Fxq "CONFIG_PACKAGE_${pkg}=y" .config || {
    echo "configured package missing from .config after defconfig: ${pkg}" >&2
    exit 1
  }
done < <(sed -n 's/^CONFIG_PACKAGE_\(.*\)=y$/\1/p' "$FRAGMENT")
extra="$(grep -E '^CONFIG_TARGET_DEVICE_mediatek_filogic_DEVICE_.*=y$' .config | grep -v 'xiaomi_mi-router-ax3000t-mtkuboot' || true)"
[ -z "$extra" ] || {
  echo "Unexpected device profiles: $extra" >&2
  exit 1
}
