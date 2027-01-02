#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY

# AX6600 独立支线：只预装插件/主题并设默认主题；套用默认 IP 与 Wi-Fi 密码，主机名/SSID 保持上游初始化默认，不带入 S20P 的配置补丁
if [[ "${WRT_CONFIG^^}" == *AX6600* ]]; then
	IS_AX6600=1
else
	IS_AX6600=0
fi

#移除luci-app-attendedsysupgrade
find ./feeds/luci/collections/ -type f -name "Makefile" -exec sed -i "/attendedsysupgrade/d" {} +
#修改默认主题
find ./feeds/luci/collections/ -type f -name "Makefile" -exec sed -i "s/luci-theme-bootstrap/luci-theme-$WRT_THEME/g" {} +
#修改immortalwrt.lan关联IP
find ./feeds/luci/modules/luci-mod-system/ -type f -name "flash.js" -exec sed -i "s/192\.168\.[0-9]*\.[0-9]*/$WRT_IP/g" {} +
#添加编译日期标识
find ./feeds/luci/modules/luci-mod-status/ -type f -name "10_system.js" -exec sed -i "s/(\(luciversion || ''\))/(\1) + (' \/ $WRT_MARK-$WRT_DATE')/g" {} +

#修改默认WIFI账号密码（AX6600 支线只改 Wi-Fi 密码，SSID 保持上游初始化默认）
WIFI_UC="./package/network/config/wifi-scripts/files/lib/wifi/mac80211.uc"
ROUTER_TOOL="./package/viking/luci-app-router-tool/root/etc/config/router-tool"
if [ "$IS_AX6600" = 1 ]; then
	for file in "$ROUTER_TOOL" "$WIFI_UC"; do
		[ -f "$file" ] && sed -i "s/key '.*'/key '$WRT_WORD'/g" "$file"
	done
else
	for file in "$ROUTER_TOOL" "$WIFI_UC"; do
		[ -f "$file" ] && sed -i "s/ssid '.*'/ssid '$WRT_SSID'/g; s/key '.*'/key '$WRT_WORD'/g" "$file"
	done
fi

CFG_FILE="./package/base-files/files/bin/config_generate"
#修改默认IP地址
sed -i "s/192\.168\.[0-9]*\.[0-9]*/$WRT_IP/g" $CFG_FILE
#修改默认主机名（AX6600 支线保持上游初始化默认）
if [ "$IS_AX6600" != 1 ]; then
	sed -i "s/hostname='.*'/hostname='$WRT_NAME'/g" $CFG_FILE
fi

#配置文件修改
echo "CONFIG_PACKAGE_luci=y" >> ./.config
echo "CONFIG_LUCI_LANG_zh_Hans=y" >> ./.config
echo "CONFIG_PACKAGE_luci-theme-$WRT_THEME=y" >> ./.config
if [ "$IS_AX6600" != 1 ]; then
	echo "CONFIG_PACKAGE_luci-app-$WRT_THEME=y" >> ./.config
	echo "CONFIG_PACKAGE_luci-app-$WRT_THEME-config=y" >> ./.config
fi

#引入私有扩展配置（AX6600 只用独立包清单；Honk 版本过滤 Nikki 并追加 PRIVATE-HONK.txt）
if [ "$IS_AX6600" = 1 ]; then
	echo "AX6600 build: applying PRIVATE-AX6600.txt only..."
	cat "$GITHUB_WORKSPACE/Config/PRIVATE-AX6600.txt" >> ./.config
elif [ -f "$GITHUB_WORKSPACE/Config/PRIVATE.txt" ]; then
	echo "Applying private configurations from PRIVATE.txt..."
	if [[ "${WRT_CONFIG^^}" == *HONK* ]]; then
		echo "Honk build: dropping Nikki packages from PRIVATE.txt..."
		grep -v -E '^CONFIG_PACKAGE_luci-(app|i18n)-nikki' "$GITHUB_WORKSPACE/Config/PRIVATE.txt" >> ./.config || true
		if [ -f "$GITHUB_WORKSPACE/Config/PRIVATE-HONK.txt" ]; then
			echo "Applying Honk configurations from PRIVATE-HONK.txt..."
			cat "$GITHUB_WORKSPACE/Config/PRIVATE-HONK.txt" >> ./.config
		fi
	else
		cat $GITHUB_WORKSPACE/Config/PRIVATE.txt >> ./.config
	fi
fi

#手动调整的插件
if [ -n "$WRT_PACKAGE" ]; then
	echo -e "$WRT_PACKAGE" >> ./.config
fi

#高通平台调整
DTS_PATH="./target/linux/qualcommax/dts/"
if [[ "${WRT_TARGET^^}" == *"QUALCOMMAX"* ]]; then
	#无WIFI配置调整Q6大小
	if [[ "$WRT_WIFI" == "WIFI-NO" ]]; then
		find $DTS_PATH -type f ! -iname '*nowifi*' -exec sed -i 's/ipq\(6018\|8074\).dtsi/ipq\1-nowifi.dtsi/g' {} +
		echo "qualcommax set up nowifi successfully!"
	fi
fi
