#!/bin/bash
# SPDX-License-Identifier: MIT
# S20P 私有编译期定制（由 Scripts/Packages.sh 末尾 source，工作目录 ./wrt）

# dnsmasq：UDP 53 全局劫持（dns_redirect）里给 OES(NAS) 放行，
# 避免它的 DNS 请求被重定向到本机 dnsmasq -> Nikki(1053)
DNSMASQ_INIT="./package/network/services/dnsmasq/files/dnsmasq.init"
if [ -f "$DNSMASQ_INIT" ] && grep -q 'DNSMASQ HIJACK' "$DNSMASQ_INIT" && ! grep -q 'saddr 192\.168\.2\.27' "$DNSMASQ_INIT"; then
	awk '
		{ print }
		/DNSMASQ HIJACK/ {
			print "\t\tnft insert rule inet dnsmasq prerouting ip saddr 192.168.2.27 udp dport 53 return"
			print "\t\tnft insert rule inet dnsmasq prerouting ether saddr 02:00:00:17:1e:01 udp dport 53 return"
		}
	' "$DNSMASQ_INIT" > "$DNSMASQ_INIT.tmp" && mv -f "$DNSMASQ_INIT.tmp" "$DNSMASQ_INIT"
	echo "PRIVATE: dnsmasq init patched (OES bypass DNS hijack)"
fi

# CPU 频率：当前为 2200MHz 超频测试版。
# 上游 984 补丁在 MT7986 开机时钟初始化时把 ARMPLL 拉到 2200MHz；此处暂不改动。
# 测试结束后如需回到官方标称 2000MHz，恢复以下补丁段即可：
# CLK_PATCH=$(ls ./target/linux/mediatek/patches-6.18/984-*.patch 2>/dev/null | head -1)
# if [ -n "$CLK_PATCH" ] && grep -q '0x0200, 2200' "$CLK_PATCH"; then
# 	sed -i 's/0x0200, 2200/0x0200, 2000/' "$CLK_PATCH"
# 	if grep -q '0x0200, 2000' "$CLK_PATCH"; then
# 		echo "PRIVATE: MT7986 ARMPLL fixed to 2000MHz (official)"
# 	else
# 		echo "PRIVATE: WARN failed to switch ARMPLL to 2000MHz"
# 	fi
# fi
