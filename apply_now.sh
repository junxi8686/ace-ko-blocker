#!/system/bin/sh
# 安装完成后立即执行：识别目标模块 -> 写入清单 -> 拉起守护
# 所有输出走 stdout，由 customize.sh 转成 ui_print
MODDIR=${0%/*}
LIST="$MODDIR/modules.list"
LOG=/data/local/tmp/ace_ko.log
TMP=/data/local/tmp

mkdir -p "$TMP" 2>/dev/null

# ---------- 1. 清单为空则自动识别 ----------
NEED_SCAN=0
if [ ! -f "$LIST" ]; then
  NEED_SCAN=1
elif ! grep -qvE '^[[:space:]]*(#|$)' "$LIST" 2>/dev/null; then
  NEED_SCAN=1
fi

if [ "$NEED_SCAN" = "1" ]; then
  echo "- modules.list is empty, scanning /proc/modules"
  {
    echo ""
    echo "# auto-detected $(date '+%F %T')"
  } >> "$LIST" 2>/dev/null

  awk '{print $1}' /proc/modules 2>/dev/null \
    | grep -iE '(^|_)(ace|tace)($|_)|^tencent' \
    | sort -u > "$TMP/ace_cand.txt"

  CNT=$(wc -l < "$TMP/ace_cand.txt" 2>/dev/null)
  [ -n "$CNT" ] || CNT=0

  if [ "$CNT" -gt 0 ]; then
    echo "- found $CNT candidate(s):"
    while IFS= read -r c; do
      [ -n "$c" ] || continue
      echo "    $c"
      echo "$c" >> "$LIST"
    done < "$TMP/ace_cand.txt"
    echo 0 > "$MODDIR/dryrun" 2>/dev/null
    echo "- written to modules.list, dryrun=0"
  else
    echo "- no ACE kernel module found right now"
    cat /proc/modules > "$TMP/ace_lsmod.txt" 2>/dev/null
    echo "- full module list saved to $TMP/ace_lsmod.txt"
    echo "- start a game once, then reinstall this module"
  fi
  rm -f "$TMP/ace_cand.txt"
fi

# ---------- 2. 拉起守护 ----------
if [ -f "$MODDIR/guard.sh" ]; then
  OLD=$(cat "$TMP/ace_ko.pid" 2>/dev/null)
  if [ -n "$OLD" ] && kill -0 "$OLD" 2>/dev/null; then
    kill -9 "$OLD" 2>/dev/null
    sleep 1
  fi
  if command -v setsid >/dev/null 2>&1; then
    setsid sh "$MODDIR/guard.sh" >/dev/null 2>&1 &
  else
    sh "$MODDIR/guard.sh" >/dev/null 2>&1 &
  fi
  echo "- guard started"
  sleep 3
  echo "- log:"
  if [ -f "$LOG" ]; then
    tail -n 8 "$LOG" 2>/dev/null | while IFS= read -r l; do
      echo "    $l"
    done
  fi
  # 立即再确认一次内核表
  echo "- current /proc/modules matching:"
  awk '{print $1, "ref="$3}' /proc/modules 2>/dev/null \
    | grep -iE '(^|_)(ace|tace)($|_)|^tencent' > "$TMP/ace_now.txt"
  if [ -s "$TMP/ace_now.txt" ]; then
    while IFS= read -r l; do echo "    $l"; done < "$TMP/ace_now.txt"
  else
    echo "    (none, clean)"
  fi
  rm -f "$TMP/ace_now.txt"
else
  echo "- guard.sh missing"
fi

exit 0
