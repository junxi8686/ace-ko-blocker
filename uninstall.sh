#!/system/bin/sh
# 移除时杀掉守护；内核模块重启后自己回来
# 杀掉守护并清掉 PID 文件
PIDFILE=/data/local/tmp/ace_ko.pid
if [ -f "$PIDFILE" ]; then
  P=$(cat "$PIDFILE" 2>/dev/null)
  [ -n "$P" ] && kill -9 "$P" 2>/dev/null
  rm -f "$PIDFILE"
fi
for p in $(pidof guard.sh 2>/dev/null); do
  kill -9 "$p" 2>/dev/null
done
exit 0
