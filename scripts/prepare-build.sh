#!/usr/bin/env bash
set -euo pipefail

SRC="${1:?usage: prepare-build.sh <openwrt-src> <config-fragment>}"
FRAGMENT="${2:?usage: prepare-build.sh <openwrt-src> <config-fragment>}"

cd "$SRC"

[ -f defconfig/mt7981-ax3000.config ] || {
  echo "missing upstream defconfig/mt7981-ax3000.config" >&2
  exit 1
}
[ -f package/base-files/files/bin/config_generate ] || {
  echo "missing package/base-files/files/bin/config_generate" >&2
  exit 1
}
[ -f "$FRAGMENT" ] || {
  echo "missing config fragment: $FRAGMENT" >&2
  exit 1
}

if ! grep -q '^src-git nikki ' feeds.conf.default; then
  echo 'src-git nikki https://github.com/nikkinikki-org/OpenWrt-nikki.git;main' >> feeds.conf.default
fi

# 上游 config_generate 中 LAN 默认地址为 192.168.1.1
perl -pi -e 's/192\.168\.1\.1/192.168.31.1/g' package/base-files/files/bin/config_generate
grep -q '192\.168\.31\.1' package/base-files/files/bin/config_generate

# 默认开启 Wi-Fi：2.4G 使用 WPA2、5G 使用 WPA3，并预置 5G STA 中继接口
WIFI_UC="package/mtk/applications/mtwifi-cfg-ucode/files/lib/wifi/mtwifi.uc"
WIFI_KEY='qwerasdf'
[ -f "$WIFI_UC" ] || {
  echo "missing upstream Wi-Fi defaults script: $WIFI_UC" >&2
  exit 1
}

for expected in \
  'ssid: "ImmortalWrt-2.4G"' \
  'ssid: "ImmortalWrt-5G"' \
  'ssid: "ImmortalWrt-6G"' \
  '"encryption": "none"' \
  'let iface_name = "default_" + devname;' \
  '    need_commit = true;'; do
  grep -Fq "$expected" "$WIFI_UC" || {
    echo "unexpected upstream Wi-Fi defaults script (missing: $expected)" >&2
    exit 1
  }
done

WIFI_KEY="$WIFI_KEY" perl -0pi -e '
  s/return \{ htmode: "HE40", htbsscoex: 1, ssid: "ImmortalWrt-2\.4G" \};/return { htmode: "HE40", htbsscoex: 1, ssid: "Wi-Fi", encryption: "psk2", key: "$ENV{WIFI_KEY}" };/;
  s/return \{ htmode: "HE160", htbsscoex: 0, ssid: "ImmortalWrt-5G" \};/return { htmode: "HE160", htbsscoex: 0, ssid: "ImmortalWrt", encryption: "sae", key: "$ENV{WIFI_KEY}" };/;
  s/return \{ htmode: "HE160", htbsscoex: 0, ssid: "ImmortalWrt-6G" \};/return { htmode: "HE160", htbsscoex: 0, ssid: "ImmortalWrt-6G", encryption: "sae", key: "$ENV{WIFI_KEY}" };/;
  s/"ssid": defs\.ssid,\n        "encryption": "none"\n    \}\);/"ssid": defs.ssid,\n        "encryption": defs.encryption,\n        "key": defs.key\n    });/;
  s/    need_commit = true;/    if (band == "5g") {\n        let sta_name = "relay_" + devname;\n        cursor.set("wireless", sta_name, "wifi-iface");\n        set_section_options("wireless", sta_name, {\n            "device": devname,\n            "network": "WWAN",\n            "mode": "sta",\n            "ssid": "",\n            "encryption": "none",\n            "key": "",\n            "disabled": 1\n        });\n    }\n\n    need_commit = true;/;
' "$WIFI_UC"

for expected in \
  'ssid: "Wi-Fi", encryption: "psk2"' \
  'ssid: "ImmortalWrt", encryption: "sae"' \
  '"encryption": defs.encryption,' \
  'let sta_name = "relay_" + devname;' \
  '"network": "WWAN",' \
  '"disabled": 1'; do
  grep -Fq "$expected" "$WIFI_UC" || {
    echo "failed to apply Wi-Fi defaults (missing: $expected)" >&2
    exit 1
  }
done
grep -Fq -- "$WIFI_KEY" "$WIFI_UC" || {
  echo "failed to apply Wi-Fi key" >&2
  exit 1
}

# 让 LuCI 的“加入网络”默认接口名与预置的 WWAN 保持一致
WIRELESS_JS="package/mtk/applications/luci-app-mtwifi-cfg/root/usr/share/luci-app-mtwifi-cfg/wireless-mtk.js"
[ -f "$WIRELESS_JS" ] || {
  echo "missing upstream MTK wireless LuCI JS: $WIRELESS_JS" >&2
  exit 1
}
for expected in \
  "name.default = 'wwan';" \
  "name.default = 'wwan%d'.format(i);"; do
  grep -Fq "$expected" "$WIRELESS_JS" || {
    echo "unexpected upstream MTK wireless LuCI JS (missing: $expected)" >&2
    exit 1
  }
done
perl -pi -e "s/name\.default = 'wwan';/name.default = 'WWAN';/; s/name\.default = 'wwan%d'\.format\(i\);/name.default = 'WWAN%d'.format(i);/" "$WIRELESS_JS"
for expected in \
  "name.default = 'WWAN';" \
  "name.default = 'WWAN%d'.format(i);"; do
  grep -Fq "$expected" "$WIRELESS_JS" || {
    echo "failed to update MTK wireless LuCI JS (missing: $expected)" >&2
    exit 1
  }
done

# 预置 5GHz STA 无线中继使用的逻辑接口，并加入 WAN 防火墙区域
RELAY_DEFAULTS="package/base-files/files/etc/uci-defaults/99-ax3000t-relay"
mkdir -p "$(dirname "$RELAY_DEFAULTS")"
cat > "$RELAY_DEFAULTS" <<'EOF'
#!/bin/sh

# 预置基于 5GHz STA 的无线中继逻辑接口 WWAN / WWAN6
if ! uci -q get network.WWAN.proto >/dev/null 2>&1; then
    uci -q batch <<'UCI'
set network.WWAN='interface'
set network.WWAN.proto='dhcp'
commit network
UCI
fi

if ! uci -q get network.WWAN6.proto >/dev/null 2>&1; then
    uci -q batch <<'UCI'
set network.WWAN6='interface'
set network.WWAN6.proto='dhcpv6'
set network.WWAN6.device='@WWAN'
commit network
UCI
fi

for section in $(uci -q show firewall | sed -n 's/^firewall\.\([^.=]*\)=zone$/\1/p'); do
    [ "$(uci -q get "firewall.$section.name")" = "wan" ] || continue
    for iface in WWAN WWAN6; do
        uci -q del_list "firewall.$section.network=$iface"
        uci -q add_list "firewall.$section.network=$iface"
    done
    uci -q commit firewall
    break
done

exit 0
EOF
chmod 0755 "$RELAY_DEFAULTS"
[ -x "$RELAY_DEFAULTS" ] || {
  echo "failed to install relay uci-defaults script" >&2
  exit 1
}

# 去掉上游 defconfig 里所有设备选择，只保留我们指定的 mtkuboot 设备
awk '!/^#? ?CONFIG_TARGET_DEVICE_/' defconfig/mt7981-ax3000.config > .config
cat "$FRAGMENT" >> .config
