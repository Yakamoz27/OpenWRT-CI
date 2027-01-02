#!/bin/bash
# SPDX-License-Identifier: MIT
# S20P 私有编译期定制（由 Scripts/Packages.sh 末尾 source，工作目录 ./wrt）

# dnsmasq：UDP/TCP 53 全局劫持（dns_redirect）里给 OES(NAS) 放行，
# 避免它的 DNS 请求被重定向到本机 dnsmasq -> AdGuardHome(127.0.0.1:5335)
# （S20P 专属；AX6600 独立支线不带入任何 S20P 配置补丁）
if [[ "${WRT_CONFIG^^}" != *AX6600* ]]; then
DNSMASQ_INIT="./package/network/services/dnsmasq/files/dnsmasq.init"
if [ -f "$DNSMASQ_INIT" ] && grep -q 'DNSMASQ HIJACK' "$DNSMASQ_INIT"; then
	if ! grep -q 'saddr 192\.168\.2\.27 udp dport 53 return' "$DNSMASQ_INIT"; then
		awk '
			{ print }
			/udp dport 53/ && /DNSMASQ HIJACK/ {
				print "\t\tnft insert rule inet dnsmasq prerouting ip saddr 192.168.2.27 udp dport 53 return"
				print "\t\tnft insert rule inet dnsmasq prerouting ether saddr 02:00:00:17:1e:01 udp dport 53 return"
			}
		' "$DNSMASQ_INIT" > "$DNSMASQ_INIT.tmp" && mv -f "$DNSMASQ_INIT.tmp" "$DNSMASQ_INIT"
		echo "PRIVATE: dnsmasq init patched (OES udp/53 bypass)"
	fi
	if ! grep -q 'saddr 192\.168\.2\.27 tcp dport 53 return' "$DNSMASQ_INIT"; then
		awk '
			{ print }
			/ether saddr 02:00:00:17:1e:01 udp dport 53 return/ && !done {
				print "\t\tnft insert rule inet dnsmasq prerouting ip saddr 192.168.2.27 tcp dport 53 return"
				print "\t\tnft insert rule inet dnsmasq prerouting ether saddr 02:00:00:17:1e:01 tcp dport 53 return"
				done=1
			}
		' "$DNSMASQ_INIT" > "$DNSMASQ_INIT.tmp" && mv -f "$DNSMASQ_INIT.tmp" "$DNSMASQ_INIT"
		echo "PRIVATE: dnsmasq init patched (OES tcp/53 bypass)"
	fi
fi
fi

# CPU 频率：保持上游超频状态 2200MHz（2026-12-26 2.2GHz 满载压测 45 分钟通过，稳定）。
# 不再改写 984-*.patch 里的 ARMPLL 频率。
# 如需回退官方 2000MHz，再启用下面这段：
# CLK_PATCH=$(ls ./target/linux/mediatek/patches-6.18/984-*.patch 2>/dev/null | head -1)
# if [ -n "$CLK_PATCH" ] && grep -q '0x0200, 2200' "$CLK_PATCH"; then
# 	sed -i 's/0x0200, 2200/0x0200, 2000/' "$CLK_PATCH"
# fi

# honk（eBPF 透明代理）：仅 S20P-HONK 版本拉取包定义（kenzok8/openwrt-honk，honk + luci-app-honk）
if [[ "${WRT_CONFIG^^}" == *HONK* ]]; then
	UPDATE_PACKAGE "honk" "kenzok8/openwrt-honk" "main" "pkg"
fi


# S20P WIFI-NO 固件内置清理（首次启动 /etc/uci-defaults，刷机保留旧配置时也生效）：
#   - 删除旧 /etc/config/wireless（无 WiFi 硬件，避免 netifd 报 PHY_NOT_FOUND）
#   - 兜底停用/禁用 wpad 并删除其 rc.d 启动链接（正常已在 Config 中 -wpad-openssl 去掉）
#   - 清理旧 Vantage 主题与引用 phy0/1-ap0 的 WLAN LED 配置（固件已改用 MaoFan）
if [[ "${WRT_CONFIG^^}" == *WIFI-NO* && "${WRT_CONFIG^^}" != *AX6600* ]]; then
	mkdir -p ./package/base-files/files/etc/uci-defaults
	cat > ./package/base-files/files/etc/uci-defaults/96-s20p-wifi-no-cleanup <<'EOF'
#!/bin/sh
rm -f /etc/config/wireless
[ -x /etc/init.d/wpad ] && {
	/etc/init.d/wpad stop >/dev/null 2>&1
	/etc/init.d/wpad disable >/dev/null 2>&1
}
rm -f /etc/rc.d/S*wpad /etc/rc.d/K*wpad /etc/rc.d/S*hostapd /etc/rc.d/K*hostapd
rm -f /etc/config/vantage /etc/config/vantage_theme
uci -q delete luci.themes.Vantage && uci commit luci
uci -q delete system.led_wlan5g
uci -q delete system.led_wlan2g
uci commit system
exit 0
EOF
	chmod 755 ./package/base-files/files/etc/uci-defaults/96-s20p-wifi-no-cleanup
	echo "PRIVATE: added WIFI-NO uci-defaults cleanup (wireless/wpad/vantage/WLAN LED)"
fi
