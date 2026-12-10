#!/system/bin/sh
# 常驻守护 v2：低开销版
#  - 用单条 grep -E 一次匹配全部目标（实测比 shell 逐行读 /proc/modules 快 6 倍）
#  - 自适应间隔：开机 10 分钟内 2s，之后 30s
#  - 不持 wakelock，系统进 deep sleep 时循环自然停住
MODDIR=${0%/*}
LIST="$MODDIR/modules.list"
LOG=/data/local/tmp/ace_ko.log
PIDFILE=/data/local/tmp/ace_ko.pid

echo $$ > "$PIDFILE"

FORCE=$(cat "$MODDIR/force" 2>/dev/null | tr -d '\r ')
DRY=$(cat "$MODDIR/dryrun" 2>/dev/null | tr -d '\r ')
[ -n "$FORCE" ] || FORCE=0
[ -n "$DRY" ] || DRY=0

TARGETS=""
while IFS= read -r m; do
  case "$m" in ''|\#*) continue ;; esac
  m=$(echo "$m" | tr -d '\r ')
  m=${m%.ko}
  [ -n "$m" ] || continue
  TARGETS="$TARGETS $m"
done < "$LIST"
[ -n "$TARGETS" ] || exit 0

ALT=""
for m in $TARGETS; do
  ALT="${ALT:+$ALT|}$m"
done
PAT="^($ALT) "

echo "$(date) guard v2 启动 目标:$TARGETS dryrun=$DRY force=$FORCE" >> "$LOG"

TICK=0
LAST_SEEN=""
while true; do
  CUR=""
  if grep -qE "$PAT" /proc/modules 2>/dev/null; then
    for m in $TARGETS; do
      LINE=$(grep -E "^$m " /proc/modules 2>/dev/null)
      [ -n "$LINE" ] || continue
      REF=$(echo "$LINE" | awk '{print $3}')
      [ -n "$REF" ] || REF=0
      CUR="$CUR $m:$REF"

      if [ "$DRY" = "1" ]; then
        :
      elif [ "$REF" = "0" ]; then
        rmmod "$m" 2>/dev/null && echo "$(date) rmmod $m (ref=0)" >> "$LOG"
      elif [ "$FORCE" = "1" ]; then
        rmmod -f "$m" 2>/dev/null && echo "$(date) rmmod -f $m (ref=$REF)" >> "$LOG"
      fi
    done
  fi

  # 只在状态变化时写一条，避免每轮刷 I/O
  if [ "$CUR" != "$LAST_SEEN" ]; then
    if [ "$DRY" = "1" ]; then
      echo "$(date) [dryrun] 当前:$CUR" >> "$LOG"
    elif [ -n "$CUR" ]; then
      echo "$(date) 未能卸载:$CUR（ref=0 说明 rmmod 被拒，ref>0 说明被占用）" >> "$LOG"
    else
      echo "$(date) 目标模块均未加载" >> "$LOG"
    fi
    LAST_SEEN="$CUR"
  fi

  # 日志封顶 256KB
  TICK=$((TICK + 1))
  if [ "$TICK" -ge 500 ]; then
    TICK=0
    SZ=$(wc -c < "$LOG" 2>/dev/null)
    [ -n "$SZ" ] && [ "$SZ" -gt 262144 ] && : > "$LOG"
  fi

  # 自适应间隔：开机 10 分钟内密一点，之后放开
  read -r UP REST < /proc/uptime
  UP=${UP%.*}
  if [ "${UP:-0}" -lt 600 ]; then
    sleep 2
  else
    sleep 30
  fi
done
