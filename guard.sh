#!/system/bin/sh
# 常驻守护：每 2 秒扫一次 /proc/modules，目标模块一出现就 rmmod
# 不持 wakelock，系统 deep sleep 时循环跟着停
MODDIR=${0%/*}
LIST="$MODDIR/modules.list"
LOG=/data/local/tmp/ace_ko.log
PIDFILE=/data/local/tmp/ace_ko.pid

mkdir -p /data/local/tmp 2>/dev/null
echo $$ > "$PIDFILE" 2>/dev/null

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

echo "$(date) guard started: targets=$TARGETS dryrun=$DRY force=$FORCE" >> "$LOG"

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
        ERR=$(rmmod "$m" 2>&1)
        if [ -z "$ERR" ]; then
          echo "$(date) rmmod $m ok (ref=0)" >> "$LOG"
        else
          echo "$(date) rmmod $m 失败 (ref=0): $ERR" >> "$LOG"
        fi
      elif [ "$FORCE" = "1" ]; then
        ERR=$(rmmod -f "$m" 2>&1)
        if [ -z "$ERR" ]; then
          echo "$(date) rmmod -f $m ok (ref=$REF)" >> "$LOG"
        else
          echo "$(date) rmmod -f $m 失败 (ref=$REF): $ERR" >> "$LOG"
        fi
      else
        echo "$(date) $m 被系统占用 ref=$REF，跳过（把 force 改成 1 可强卸）" >> "$LOG"
      fi
    done
  fi

  # 只在状态变化时写一条，避免刷屏
  if [ "$CUR" != "$LAST_SEEN" ]; then
    if [ "$DRY" = "1" ]; then
      echo "$(date) [dryrun] loaded:$CUR" >> "$LOG"
    elif [ -n "$CUR" ]; then
      echo "$(date) still loaded:$CUR (ref=0 说明 rmmod 被拒，ref>0 说明被占用)" >> "$LOG"
    else
      echo "$(date) target not loaded" >> "$LOG"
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

  sleep 2
done
