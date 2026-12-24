# AX3000T ImmortalWrt 25.12 （mtwifi） 固件

面向 **小米路由器 AX3000T（MTK U-Boot 分区布局）** 的 ImmortalWrt 固件构建配置。通过 GitHub Actions 从[源码](https://github.com/chasey-dev/immortalwrt-mt798x-rebase)构建，集成 [**OpenWrt-momo**](https://github.com/nikkinikki-org/OpenWrt-momo)，并预置 [**sing-box**](https://github.com/SagerNet/sing-box/releases) 最新稳定版 ARM64 musl 二进制文件。

> 仅适用于对应的 AX3000T MTK U-Boot 设备配置。刷机前确认硬件版本与分区布局，并备份现有配置；错误固件可能导致设备无法启动。

## 固件默认设置

- LAN 地址：`192.168.31.1`，初始管理密码为空，LuCI 默认使用 [**7dollar** 主题](https://github.com/itsmaiGe/luci-theme-7dollar)
- 2.4 GHz SSID：`Wi-Fi`（WPA2）；5 GHz SSID：`ImmortalWrt`（WPA3），两个频段使用相同的初始 Wi-Fi 密码；密码值以 [初始化脚本](scripts/99-ax3000t-defaults.sh) 中的配置为准
- 首次接入后请立即修改 Wi-Fi 密码
