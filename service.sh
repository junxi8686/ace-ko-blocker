#!/system/bin/sh
# 开机时执行一次。等系统起完、ACE 把驱动加载出来之后再动手，然后退出。
MODDIR=${0%/*}
LOG=/data/local/tmp/ace_ko.log

mkdir -p /data/local/tmp 2>/dev/null
echo "$(date) | [boot] service.sh start" >> "$LOG"

# 等开机完成
i=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ "$i" -lt 150 ]; do
  sleep 2
  i=$((i + 1))
done

# 再等 15 秒，让 ACE / 游戏服务的驱动加载出来
sleep 15

echo "$(date) | [boot] running rmmod" >> "$LOG"
sh "$MODDIR/do_once.sh" 2>&1

# 5 秒后复查一次，防止驱动晚一步加载
sleep 5
sh "$MODDIR/do_once.sh" 2>&1

echo "$(date) | [boot] done" >> "$LOG"
exit 0
