#!/system/bin/sh
# v1.2
# ⚠️ 关键：不要覆盖安装器传进来的 $MODPATH。
# KernelSU / Magisk 都是 export MODPATH 之后 source 本文件，
# 这个上下文里 $0 不是本脚本的路径，${0%/*} 会算到 /data/adb 之类，导致自检全部 missing。

if [ -z "$MODPATH" ]; then
  MODPATH=${0%/*}
fi

# 安装器会提供 ui_print；手动执行时兜个底，避免 "ui_print: not found"
type ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }

ui_print "*******************************"
ui_print " ACE KO Blocker v1.2"
ui_print " by Vxcore"
ui_print "*******************************"
ui_print "- MODPATH: $MODPATH"

# ---- 修权限（原始 chmod，任何环境都有） ----
for f in post-fs-data.sh service.sh guard.sh uninstall.sh apply_now.sh; do
  [ -f "$MODPATH/$f" ] && chmod 0755 "$MODPATH/$f" 2>/dev/null
done
for f in module.prop modules.list dryrun force README.md; do
  [ -f "$MODPATH/$f" ] && chmod 0644 "$MODPATH/$f" 2>/dev/null
done
chmod 0755 "$MODPATH" 2>/dev/null

# ---- 自检 ----
MISS=0
for f in module.prop service.sh guard.sh modules.list dryrun force apply_now.sh; do
  if [ -f "$MODPATH/$f" ]; then
    ui_print "- ok $f"
  else
    ui_print "- missing $f"
    MISS=1
  fi
done

if [ "$MISS" = "1" ]; then
  ui_print "- some files are missing, abort"
  exit 1
fi

# ---- 立即生效，不需要重启 ----
BOOTED=$(getprop sys.boot_completed 2>/dev/null)
if [ "$BOOTED" = "1" ]; then
  ui_print "- system is up, applying now (no reboot)"
  sh "$MODPATH/apply_now.sh" 2>&1 | while IFS= read -r line; do
    ui_print "$line"
  done
  ui_print "- applied"
else
  ui_print "- will apply on next boot"
fi

ui_print "- install complete"
exit 0
