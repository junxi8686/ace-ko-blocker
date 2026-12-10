#!/system/bin/sh
# 刷入时执行一次：清旧的运行时文件 -> 跑一次 rmmod -> 报告结果
MODDIR=${0%/*}
LOG=/data/local/tmp/ace_ko.log
TMP=/data/local/tmp

mkdir -p "$TMP" 2>/dev/null
[ -w "$TMP" ] || TMP="$MODDIR"

rm -f "$TMP/ace_ko.pid" "$TMP/ace_cand.txt" "$TMP/ace_now.txt" "$TMP/ace_lsmod.txt" 2>/dev/null
echo "- old runtime files cleaned"

# 清单为空则自动识别
if [ ! -f "$MODDIR/modules.list" ] || [ "$(sed -e 's/#.*//' -e 's/[[:space:]]//g' "$MODDIR/modules.list" 2>/dev/null | grep -c .)" -lt 1 ]; then
  echo "- modules.list empty, scanning /proc/modules"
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
      echo "$c" >> "$MODDIR/modules.list"
    done < "$TMP/ace_cand.txt"
  else
    echo "- no ACE module loaded right now"
    cat /proc/modules > "$TMP/ace_lsmod.txt" 2>/dev/null
    echo "- full list saved to $TMP/ace_lsmod.txt"
  fi
  rm -f "$TMP/ace_cand.txt"
fi

# 打印执行前的状态
echo "- before:"
while IFS= read -r m; do
  case "$m" in ''|\#*) continue ;; esac
  m=$(echo "$m" | tr -d '\r ')
  m=${m%.ko}
  [ -n "$m" ] || continue
  LINE=$(grep -E "^$m " /proc/modules 2>/dev/null)
  if [ -n "$LINE" ]; then
    echo "    $m  loaded, ref=$(echo "$LINE" | awk '{print $3}')"
  else
    echo "    $m  not loaded"
  fi
done < "$MODDIR/modules.list"

# 执行一次
echo "- running rmmod now"
sh "$MODDIR/do_once.sh" 2>&1
sleep 1

# 报告执行后的状态
echo "- after:"
FOUND=0
while IFS= read -r m; do
  case "$m" in ''|\#*) continue ;; esac
  m=$(echo "$m" | tr -d '\r ')
  m=${m%.ko}
  [ -n "$m" ] || continue
  if grep -q "^$m " /proc/modules 2>/dev/null; then
    echo "    $m  STILL LOADED"
    FOUND=1
  else
    echo "    $m  removed"
  fi
done < "$MODDIR/modules.list"

echo "- ACE /proc nodes:"
for n in inte_ko inte_status inte_systbl; do
  if [ -e "/proc/$n" ]; then
    echo "    /proc/$n  exists"
  else
    echo "    /proc/$n  gone"
  fi
done

if [ "$FOUND" = "0" ]; then
  echo "- result: module removed, reboot will bring it back only if system reloads it"
else
  echo "- result: module still present, check /data/local/tmp/ace_ko.log"
fi

exit 0
