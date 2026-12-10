#!/system/bin/sh
# 开机后拉起守护。不阻塞开机的任何阶段。
MODDIR=${0%/*}
LOG=/data/local/tmp/ace_ko.log
PIDFILE=/data/local/tmp/ace_ko.pid

# 清单空 / 全是注释 -> 什么都不做
grep -qvE '^[[:space:]]*(#|$)' "$MODDIR/modules.list" 2>/dev/null || {
  echo "$(date) modules.list 为空，不动手" >> "$LOG"
  exit 0
}

i=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ "$i" -lt 300 ]; do
  sleep 2
  i=$((i + 1))
done

# 已在跑就不重复拉起
if [ -f "$PIDFILE" ]; then
  OLD=$(cat "$PIDFILE" 2>/dev/null)
  if [ -n "$OLD" ] && kill -0 "$OLD" 2>/dev/null; then
    echo "$(date) 守护已在运行 pid=$OLD" >> "$LOG"
    exit 0
  fi
fi

if command -v setsid >/dev/null 2>&1; then
  setsid sh "$MODDIR/guard.sh" >/dev/null 2>&1 &
else
  sh "$MODDIR/guard.sh" >/dev/null 2>&1 &
fi
echo "$(date) 守护已拉起" >> "$LOG"
