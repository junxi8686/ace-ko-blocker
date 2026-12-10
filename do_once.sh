#!/system/bin/sh
# 唯一的核心动作：rmmod 清单里的模块。执行一次就结束，不循环、不常驻。
# 被 apply_now.sh（刷入时）和 service.sh（开机时）共同调用。
MODDIR=${0%/*}
LIST="$MODDIR/modules.list"
LOG=/data/local/tmp/ace_ko.log

mkdir -p /data/local/tmp 2>/dev/null

FORCE=$(cat "$MODDIR/force" 2>/dev/null | tr -d '\r ')
DRY=$(cat "$MODDIR/dryrun" 2>/dev/null | tr -d '\r ')
[ -n "$FORCE" ] || FORCE=0
[ -n "$DRY" ] || DRY=0

[ -f "$LIST" ] || { echo "$(date) | no modules.list" >> "$LOG"; exit 0; }

while IFS= read -r m; do
  case "$m" in ''|\#*) continue ;; esac
  m=$(echo "$m" | tr -d '\r ')
  m=${m%.ko}
  [ -n "$m" ] || continue

  if ! grep -q "^$m " /proc/modules 2>/dev/null; then
    echo "$(date) | $m not loaded" >> "$LOG"
    continue
  fi

  REF=$(awk -v n="$m" '$1==n{print $3}' /proc/modules 2>/dev/null)
  [ -n "$REF" ] || REF=0

  if [ "$DRY" = "1" ]; then
    echo "$(date) | [dryrun] $m loaded ref=$REF, not touching" >> "$LOG"
    continue
  fi

  if [ "$REF" = "0" ]; then
    ERR=$(rmmod "$m" 2>&1)
    if [ -z "$ERR" ]; then
      echo "$(date) | rmmod $m OK" >> "$LOG"
    else
      echo "$(date) | rmmod $m FAILED: $ERR" >> "$LOG"
    fi
  elif [ "$FORCE" = "1" ]; then
    ERR=$(rmmod -f "$m" 2>&1)
    if [ -z "$ERR" ]; then
      echo "$(date) | rmmod -f $m OK (ref=$REF)" >> "$LOG"
    else
      echo "$(date) | rmmod -f $m FAILED: $ERR" >> "$LOG"
    fi
  else
    echo "$(date) | $m busy ref=$REF, skipped" >> "$LOG"
  fi
done < "$LIST"

exit 0
