#!/bin/sh
# AX3000T first-boot defaults, installed under /etc/uci-defaults.
set -eu

# Preserve settings already applied on a previous install/sysupgrade.
if [ "$(uci -q get system.@system[0].ax3000t_defaults 2>/dev/null || true)" = "1" ]; then
    exit 0
fi

LAN_IP='192.168.31.1'
LAN_PREFIX='24'
AP2_SSID='Wi-Fi'
AP2_PASSWORD='qwerasdf'
AP5_SSID='ImmortalWrt'
AP5_PASSWORD='qwerasdf'

# Find an existing AP section belonging to the specified radio.
find_ap_iface() {
    device=$1
    for candidate in $(uci -q show wireless | sed -n 's/^wireless\.\([^.=]*\)=wifi-iface$/\1/p'); do
        [ "$(uci -q get "wireless.$candidate.device" 2>/dev/null || true)" = "$device" ] || continue
        [ "$(uci -q get "wireless.$candidate.mode" 2>/dev/null || true)" = ap ] || continue
        printf '%s\n' "$candidate"
        return 0
    done
    return 0
}

# Set hostname and the router's LAN address, DHCP and IPv6 RA defaults.
uci set 'system.@system[0].hostname=Mi'
uci set network.lan=interface
uci set network.lan.proto=static
uci set network.lan.device=br-lan
uci -q delete network.lan.ipaddr || true
uci add_list "network.lan.ipaddr=${LAN_IP}/${LAN_PREFIX}"
uci -q delete network.lan.ip6class || true
uci set network.lan.ip6assign=64
uci set network.lan.delegate=1

uci -q delete dhcp.lan || true
uci set dhcp.lan=dhcp
uci set dhcp.lan.interface=lan
uci set dhcp.lan.start=2
uci set dhcp.lan.limit=50
uci set dhcp.lan.leasetime=12h
uci set dhcp.lan.dhcpv4=server
uci set dhcp.lan.dhcpv6=disabled
uci set dhcp.lan.ra=server
uci set dhcp.lan.ra_default=1
uci set dhcp.lan.ra_preference=medium
uci set dhcp.lan.ra_slaac=1
uci set dhcp.lan.ra_dns=1

# Initialize 2.4 GHz WPA2 and 5 GHz WPA3 access points; no STA relay is created.
found_2g=0
found_5g=0
for device in $(uci -q show wireless | sed -n 's/^wireless\.\([^.=]*\)=wifi-device$/\1/p'); do
    band=$(uci -q get "wireless.$device.band" 2>/dev/null || true)
    case "$band" in
        2g)
            ap=$(find_ap_iface "$device")
            [ -n "$ap" ] || { echo "missing 2.4 GHz AP section for $device" >&2; exit 1; }
            uci set "wireless.$ap.network=lan"
            uci set "wireless.$ap.ssid=$AP2_SSID"
            uci set "wireless.$ap.encryption=psk2"
            uci set "wireless.$ap.key=$AP2_PASSWORD"
            uci set "wireless.$ap.disabled=0"
            found_2g=1
            ;;
        5g)
            ap=$(find_ap_iface "$device")
            [ -n "$ap" ] || { echo "missing 5 GHz AP section for $device" >&2; exit 1; }
            uci set "wireless.$ap.network=lan"
            uci set "wireless.$ap.ssid=$AP5_SSID"
            uci set "wireless.$ap.encryption=sae"
            uci set "wireless.$ap.key=$AP5_PASSWORD"
            uci set "wireless.$ap.disabled=0"
            found_5g=1
            ;;
    esac
done
[ "$found_2g" -eq 1 ] || { echo 'missing 2.4 GHz Wi-Fi device' >&2; exit 1; }
[ "$found_5g" -eq 1 ] || { echo 'missing 5 GHz Wi-Fi device' >&2; exit 1; }

# Set 7dollar as default LuCI theme
uci set luci.main.mediaurlbase='/luci-static/7dollar'

# Set default language to Chinese (Simplified)
uci set luci.main.lang='zh_cn'

# Set timezone to Asia/Shanghai (CST-8) and enable 24-hour time format
uci set system.@system[0].zonename='Asia/Shanghai'
uci set system.@system[0].timezone='CST-8'

uci commit luci

# Mark defaults as applied so sysupgrade does not overwrite user settings.
uci set system.@system[0].ax3000t_defaults='1'

# Commit the defaults before OpenWrt removes this first-boot script.
uci commit system
uci commit network
uci commit dhcp
uci commit wireless

exit 0
