#!/system/bin/sh
# 开机最早阶段：卸一次，一次就好，不循环、不等待，不会拖慢开机
# post-fs-data 在 zygote 之前，这里任何阻塞都会表现为卡开机动画，所以只做一次同步 rmmod
MODDIR=${0%/*}
LIST="$MODDIR/modules.list"
LOG=/data/local/tmp/ace_ko.log

mkdir -p /data/local/tmp 2>/dev/null
echo "$(date) [post-fs-data] enter, MODDIR=$MODDIR" >> "$LOG" 2>/dev/null

[ -f "$LIST" ] || { echo "$(date) [post-fs-data] no modules.list" >> "$LOG"; exit 0; }

while IFS= read -r m; do
  case "$m" in ''|\#*) continue ;; esac
  m=$(echo "$m" | tr -d '\r ')
  m=${m%.ko}
  [ -n "$m" ] || continue
  if grep -q "^$m " /proc/modules 2>/dev/null; then
    REF=$(awk -v n="$m" '$1==n{print $3}' /proc/modules 2>/dev/null)
    if [ "${REF:-1}" = "0" ]; then
      rmmod "$m" 2>/dev/null && echo "$(date) [post-fs-data] rmmod $m ok" >> "$LOG"
    else
      echo "$(date) [post-fs-data] $m busy ref=$REF, skip" >> "$LOG"
    fi
  fi
done < "$LIST"

echo "$(date) [post-fs-data] done" >> "$LOG"
exit 0
