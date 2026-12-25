固件与软件包
- 固件版本/来源：
  - 自编译仓库 https://github.com/Yakamoz27/OpenWRT-CI（fork 自 VIKINGYFY/OpenWRT-CI），源码 VIKINGYFY/immortalwrt 分支 owrt。
  - 构建配置：Config/S20P-WIFI-YES.txt、Config/PRIVATE.txt、Custom: Scripts/PRIVATE.sh、workflow .github/workflows/S20P.yml。
- 自编译固件：nikki / nlbwmon / vnstat2 / wolultra / vantage / ttyd / fullconenat-sonic 已烤入（409 包）；AdGuard Home 三件套目前通过 apk 安装（/etc/custom-restore/apply.sh 会在缺失时自动 apk add，下一轮可把这三项加进 PRIVATE.txt 烤入固件）：
adguardhome luci-app-adguardhome luci-i18n-adguardhome-zh-cn
- 上游原版固件（VIKINGYFY 的 MEDIATEK-WIFI-YES 等）：
  - 需移除/停用：luci-app-samba4（连带 samba4-server/libs/common/admin/client）、kmod-fs-ksmbd/ksmbd-server/ksmbd-utils、wsdd2、avahi-dbus-daemon/avahi-nodbus-daemon/avahi-autoipd、usbmuxd、libimobiledevice、luci-app-homeproxy、luci-app-gecoosac、luci-app-natmapt。
  - 需安装：
apk update
apk add nlbwmon luci-app-nlbwmon luci-i18n-nlbwmon-zh-cn vnstat2 vnstati2 luci-app-vnstat2 luci-i18n-vnstat2-zh-cn luci-app-wolultra luci-i18n-wolultra-zh-cn luci-theme-vantage luci-app-vantage luci-i18n-vantage-zh-cn nikki luci-app-nikki luci-i18n-nikki-zh-cn luci-app-fullconenat-sonic luci-i18n-fullconenat-sonic-zh-cn ttyd luci-app-ttyd luci-i18n-ttyd-zh-cn adguardhome luci-app-adguardhome luci-i18n-adguardhome-zh-cn
