#!/system/bin/sh
# 故意什么都不做。
# post-fs-data 跑在 zygote 之前，任何阻塞都会直接拉长开机（表现为卡开机动画）。
# ACE 的 ko 通常由开机后的服务或游戏自己加载，这里做也没有意义，全部交给 service.sh 的守护。
mkdir -p /data/local/tmp 2>/dev/null
echo "$(date) post-fs-data skipped (by design)" >> /data/local/tmp/ace_ko.log 2>/dev/null
exit 0
