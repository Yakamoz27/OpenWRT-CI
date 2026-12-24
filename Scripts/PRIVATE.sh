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
