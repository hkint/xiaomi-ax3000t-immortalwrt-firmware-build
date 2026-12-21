#!/bin/sh
# AX3000T first-boot defaults. Values are populated during image build.
set -eu

LAN_IP='192.168.31.1'
LAN_PREFIX='24'
AP2_SSID='Wi-Fi'
AP2_PASSWORD='qwerasdf'
AP5_SSID='ImmortalWrt'
AP5_PASSWORD='qwerasdf'
STA5_SSID='ok'
STA5_PASSWORD='66666666'

# Set the router's default system hostname.
uci set system.@system[0].hostname='Mi'

# LAN: IPv4 DHCP server and IPv6 RA/SLAAC delegation.
uci set network.lan=interface
uci set network.lan.proto='static'
uci set network.lan.device='br-lan'
uci -q delete network.lan.ipaddr
uci add_list network.lan.ipaddr="${LAN_IP}/${LAN_PREFIX}"
uci -q delete network.lan.ip6class
uci add_list network.lan.ip6class='wwan6'
uci set network.lan.ip6assign='64'

uci -q delete dhcp.lan
uci set dhcp.lan=dhcp
uci set dhcp.lan.interface='lan'
uci set dhcp.lan.start='2'
uci set dhcp.lan.limit='50'
uci set dhcp.lan.leasetime='12h'
uci set dhcp.lan.dhcpv4='server'
uci set dhcp.lan.dhcpv6='disabled'
uci set dhcp.lan.ra='server'
uci set dhcp.lan.ra_default='1'
uci set dhcp.lan.ra_slaac='1'
uci set dhcp.lan.ra_dns='1'

# IPv4/IPv6 wireless relay uplinks.
uci set network.wwan=interface
uci set network.wwan.proto='dhcp'
uci set network.wwan6=interface
uci set network.wwan6.proto='dhcpv6'
uci set network.wwan6.device='@wwan'
uci set network.wwan6.reqaddress='try'
uci set network.wwan6.reqprefix='auto'
uci set network.wwan6.peerdns='0'

# Apply AP and STA credentials to existing MTK sections.
for section in $(uci -q show wireless | sed -n 's/^wireless\.\([^.=]*\)=wifi-device$/\1/p'); do
    band=$(uci -q get "wireless.$section.band")
    case "$band" in
        2g)
            iface=$(uci -q show wireless | sed -n "s/^wireless\.\([^.=]*\)=wifi-iface$/\1/p" | while read -r candidate; do
                [ "$(uci -q get "wireless.$candidate.device")" = "$section" ] && [ "$(uci -q get "wireless.$candidate.mode")" = 'ap' ] && { echo "$candidate"; break; }
            done)
            [ -n "$iface" ] && {
                uci set "wireless.$iface.ssid=$AP2_SSID"
                uci set "wireless.$iface.encryption='psk2'"
                uci set "wireless.$iface.key=$AP2_PASSWORD"
            }
            ;;
        5g)
            iface=$(uci -q show wireless | sed -n "s/^wireless\.\([^.=]*\)=wifi-iface$/\1/p" | while read -r candidate; do
                [ "$(uci -q get "wireless.$candidate.device")" = "$section" ] && [ "$(uci -q get "wireless.$candidate.mode")" = 'ap' ] && { echo "$candidate"; break; }
            done)
            [ -n "$iface" ] && {
                uci set "wireless.$iface.ssid=$AP5_SSID"
                uci set "wireless.$iface.encryption='sae'"
                uci set "wireless.$iface.key=$AP5_PASSWORD"
            }

            sta=$(uci -q show wireless | sed -n "s/^wireless\.\([^.=]*\)=wifi-iface$/\1/p" | while read -r candidate; do
                [ "$(uci -q get "wireless.$candidate.device")" = "$section" ] && [ "$(uci -q get "wireless.$candidate.mode")" = 'sta' ] && { echo "$candidate"; break; }
            done)
            if [ -n "$sta" ]; then
                uci set "wireless.$sta.network='wwan wwan6'"
                uci set "wireless.$sta.ssid=$STA5_SSID"
                uci set "wireless.$sta.encryption='psk2'"
                uci set "wireless.$sta.key=$STA5_PASSWORD"
                uci set "wireless.$sta.disabled='0'"
            else
                sta=$(uci add wireless wifi-iface)
                uci set "wireless.$sta.device=$section"
                uci set "wireless.$sta.mode='sta'"
                uci set "wireless.$sta.network='wwan wwan6'"
                uci set "wireless.$sta.ssid=$STA5_SSID"
                uci set "wireless.$sta.encryption='psk2'"
                uci set "wireless.$sta.key=$STA5_PASSWORD"
                uci set "wireless.$sta.disabled='0'"
            fi
            ;;
    esac
done

# Ensure wireless uplinks are in the WAN firewall zone.
for section in $(uci -q show firewall | sed -n 's/^firewall\.\([^.=]*\)=zone$/\1/p'); do
    [ "$(uci -q get "firewall.$section.name")" = 'wan' ] || continue
    uci -q del_list "firewall.$section.network=wwan"
    uci add_list "firewall.$section.network=wwan"
    uci -q del_list "firewall.$section.network=wwan6"
    uci add_list "firewall.$section.network=wwan6"
    break
done

uci commit system
uci commit network
uci commit dhcp
uci commit wireless
uci commit firewall

exit 0
