#!/system/bin/sh
SKIPUNZIP=1
MODPATH=${0%/*}

ui_print "- ACE KO Blocker v1.0"
unzip -o "$ZIPFILE" 'module.prop' 'post-fs-data.sh' 'service.sh' 'guard.sh' 'modules.list' 'force' 'dryrun' 'uninstall.sh' -d "$MODPATH" >&2

set_perm_recursive "$MODPATH" 0 0 0755 0644
set_perm "$MODPATH/post-fs-data.sh" 0 0 0755
set_perm "$MODPATH/service.sh" 0 0 0755
set_perm "$MODPATH/guard.sh" 0 0 0755
set_perm "$MODPATH/uninstall.sh" 0 0 0755

ui_print "- 当前 dryrun=$(cat "$MODPATH/dryrun" 2>/dev/null)，force=$(cat "$MODPATH/force" 2>/dev/null)"
ui_print "- dryrun=1 时只写日志不动手。确认模块名后把 dryrun 改成 0 再重启。"
