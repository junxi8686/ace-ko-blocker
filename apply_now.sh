#!/system/bin/sh
# 安装完成后立即执行：清理旧残留 -> 识别目标模块 -> 拉起守护
# 所有输出走 stdout，由 customize.sh 转成 ui_print
MODDIR=${0%/*}
LIST="$MODDIR/modules.list"
LOG=/data/local/tmp/ace_ko.log
TMP=/data/local/tmp

mkdir -p "$TMP" 2>/dev/null
[ -w "$TMP" ] || TMP="$MODDIR"

# ---------- 0. 清理上一次留下的运行时文件 ----------
rm -f "$TMP/ace_cand.txt" "$TMP/ace_now.txt" "$TMP/ace_lsmod.txt" "$TMP/ace_ko.pid" 2>/dev/null
echo "- old runtime files cleaned"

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
    | grep -iE '(^|_)(ace|tace|inte)(_|$)|^tencent' \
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
    echo "- no ACE kernel module found in /proc/modules right now"
    cat /proc/modules > "$TMP/ace_lsmod.txt" 2>/dev/null
    echo "- full module list saved to $TMP/ace_lsmod.txt"
  fi
  rm -f "$TMP/ace_cand.txt"
fi

# ---------- 2. 逐条核对清单里的模块当前状态 ----------
echo "- checking targets:"
while IFS= read -r m; do
  case "$m" in ''|\#*) continue ;; esac
  m=$(echo "$m" | tr -d '\r ')
  m=${m%.ko}
  [ -n "$m" ] || continue
  LINE=$(grep -E "^$m " /proc/modules 2>/dev/null)
  if [ -n "$LINE" ]; then
    REF=$(echo "$LINE" | awk '{print $3}')
    echo "    $m  loaded, ref=${REF:-0}"
  else
    echo "    $m  not loaded (builtin, or already removed)"
  fi
done < "$LIST"

# ---------- 3. 拉起守护 ----------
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
    tail -n 10 "$LOG" 2>/dev/null | while IFS= read -r l; do
      echo "    $l"
    done
  fi
  # 立即再确认一次
  echo "- after rmmod, /proc/modules matching:"
  awk '{print $1, "ref="$3}' /proc/modules 2>/dev/null \
    | grep -iE '(^|_)(ace|tace|inte)(_|$)|^tencent' > "$TMP/ace_now.txt"
  if [ -s "$TMP/ace_now.txt" ]; then
    while IFS= read -r l; do echo "    STILL: $l"; done < "$TMP/ace_now.txt"
  else
    echo "    (none, clean)"
  fi
  rm -f "$TMP/ace_now.txt"
else
  echo "- guard.sh missing"
fi

# ---------- 4. 核对 ACE 的 /proc 保护节点 ----------
echo "- checking ACE /proc nodes:"
for n in inte_ko inte_status inte_systbl; do
  if [ -e "/proc/$n" ]; then
    echo "    /proc/$n  STILL EXISTS"
  else
    echo "    /proc/$n  gone"
  fi
done

exit 0
