#!/system/bin/sh
# 开机后拉起守护。全程写日志，出问题能一眼看出卡在哪。
MODDIR=${0%/*}
LOG=/data/local/tmp/ace_ko.log
PIDFILE=/data/local/tmp/ace_ko.pid

mkdir -p /data/local/tmp 2>/dev/null
echo "$(date) [service] enter, MODDIR=$MODDIR" >> "$LOG"

# 不再用 grep -qv 判断清单（SukiSU 的 busybox 上行为不一致，会误判成空然后 exit）
if [ ! -f "$MODDIR/modules.list" ]; then
  echo "$(date) [service] modules.list 不存在，退出" >> "$LOG"
  exit 0
fi

# 直接检查有没有有效行：把注释和空行去掉，看还剩几个字符
LINES=$(sed -e 's/#.*//' -e 's/[[:space:]]//g' "$MODDIR/modules.list" 2>/dev/null | grep -c .)
echo "$(date) [service] modules.list 有效行数=$LINES" >> "$LOG"
if [ "${LINES:-0}" -lt 1 ]; then
  echo "$(date) [service] 清单为空，退出" >> "$LOG"
  exit 0
fi

# 等系统起完
i=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ "$i" -lt 300 ]; do
  sleep 2
  i=$((i + 1))
done
echo "$(date) [service] boot_completed=$(getprop sys.boot_completed) 等待轮次=$i" >> "$LOG"

# 已在跑就不重复拉起
if [ -f "$PIDFILE" ]; then
  OLD=$(cat "$PIDFILE" 2>/dev/null)
  if [ -n "$OLD" ] && kill -0 "$OLD" 2>/dev/null; then
    echo "$(date) [service] guard 已在运行 pid=$OLD" >> "$LOG"
    exit 0
  fi
fi

# 三层兜底启动
if command -v setsid >/dev/null 2>&1; then
  setsid sh "$MODDIR/guard.sh" >/dev/null 2>&1 &
  echo "$(date) [service] 用 setsid 启动" >> "$LOG"
else
  nohup sh "$MODDIR/guard.sh" >/dev/null 2>&1 &
  echo "$(date) [service] 用 nohup 启动" >> "$LOG"
fi

sleep 5
NEW=$(cat "$PIDFILE" 2>/dev/null)
if [ -n "$NEW" ] && kill -0 "$NEW" 2>/dev/null; then
  echo "$(date) [service] guard 存活 pid=$NEW" >> "$LOG"
else
  echo "$(date) [service] guard 没起来，改用前台常驻" >> "$LOG"
  sh "$MODDIR/guard.sh" >/dev/null 2>&1
fi

exit 0
