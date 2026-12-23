# AX3000T ImmortalWrt 25.12 （mtwifi） 固件

面向 **小米路由器 AX3000T（MTK U-Boot 分区布局）** 的 ImmortalWrt 固件构建配置。通过 GitHub Actions 从[上游源码](https://github.com/chasey-dev/immortalwrt-mt798x-rebase)构建，并集成 [OpenWrt-momo](https://github.com/nikkinikki-org/OpenWrt-momo) 与 [sing-box-extended-lite](https://github.com/MANCrimSon/sing-box-extended-lite)。

> 仅适用于对应的 AX3000T MTK U-Boot 设备配置。刷机前确认硬件版本与分区布局，并备份现有配置；错误固件可能导致设备无法启动。

## 固件默认设置

- LAN 地址：`192.168.31.1`
- 首次启动脚本设置无线网络、简体中文 LuCI 和上海时区，并启用 BBR
- 2.4 GHz SSID：`Wi-Fi`（WPA2）；5 GHz SSID：`ImmortalWrt`（WPA3）
- 两个频段使用相同的初始 Wi-Fi 密码；密码值以 `scripts/99-ax3000t-defaults.sh` 中的配置为准
- 首次接入后请立即修改 Wi-Fi 密码及管理密码
