#!/system/bin/sh
# 卸载模块：没有常驻进程要杀，只需要清运行时日志
rm -f /data/local/tmp/ace_ko.pid 2>/dev/null
exit 0
