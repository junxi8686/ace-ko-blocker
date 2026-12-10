#!/system/bin/sh
# post-fs-data 阶段不做事。
# 这个阶段跑在 zygote 之前，ACE 的驱动还没加载，卸也没意义；而且任何阻塞都会拖慢开机。
echo "$(date) | [post-fs-data] skip by design" >> /data/local/tmp/ace_ko.log 2>/dev/null
exit 0
