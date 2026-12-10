#!/system/bin/sh
# v1.1 极简安装脚本：不设 SKIPUNZIP、不调 unzip、不依赖 set_perm 系列函数。
# 安装器已经把整个 zip 解压到 $MODPATH，这里只修权限、自检、并立即生效。
MODPATH=${0%/*}

ui_print "*******************************"
ui_print " ACE KO Blocker v1.1"
ui_print " by Vxcore"
ui_print "*******************************"

# ---- 修权限（用最原始的 chmod，任何环境都有） ----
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
