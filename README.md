# ACE KO Blocker

Magisk / KernelSU / APatch 模块。**刷入即生效，不用重启手机。**

开机自动 `rmmod` 腾讯 ACE 的内核模块，并常驻守护防止被重新 `insmod`。

**不删任何文件、不改系统分区、不重启。** 内核模块重启后自然回来，等于每次开机重新生效。

作者：**Vxcore**

---

## v1.2 更新（修掉真正的原因）

**v1.1 刷入报 `missing module.prop / missing service.sh ...` 的根因：**

```sh
MODPATH=${0%/*}      # ← 这一行把安装器传进来的 $MODPATH 覆盖掉了
```

KernelSU / Magisk 是 **export MODPATH 之后 `source` customize.sh**，这个上下文里 `$0` 不是 customize.sh 的路径（是 ksud 的路径），`${0%/*}` 会算出 `/data/adb` 之类的错误值，于是自检全部 missing、安装 abort。

改成：

```sh
if [ -z "$MODPATH" ]; then
  MODPATH=${0%/*}
fi
```

另外加了 `ui_print` 兜底、安装时打印 `MODPATH` 便于诊断。

### v1.1 已有的改动（保留）

- 去掉 `SKIPUNZIP=1` 和手动 `unzip`，改由安装器解压全部文件
- 不再调用 `set_perm` 系列，改用原始 `chmod`
- `customize.sh` 末尾直接执行 `apply_now.sh`，**刷入即生效，不用重启**
- `modules.list` 为空时自动扫 `/proc/modules` 识别 `ace` / `tace` / `tencent`
- 去掉 `META-INF`，减少安装器兼容问题

---

## 刷入后会发生什么

```
- 检测 $MODPATH 里文件是否齐全
- 清单为空 -> 扫 /proc/modules，识别候选并写入 modules.list，dryrun 自动置 0
- 立即拉起守护（setsid 脱离）
- 3 秒后把日志和当前内核表打在安装界面上
```

安装界面里直接能看到：

```
- found 1 candidate(s):
    tencent_ace
- written to modules.list, dryrun=0
- guard started
- log:
    rmmod tencent_ace (ref=0)
- current /proc/modules matching:
    (none, clean)
```

看到 `(none, clean)` 就是已经卸掉了。

---

## 如果安装时没识别到

ACE 的 ko 有的要等游戏启动才 `insmod`。这时：

```bash
# 开一局游戏，然后看完整内核模块表
adb shell su -c 'cat /data/local/tmp/ace_lsmod.txt'
```

或者开游戏前后 diff：

```bash
adb shell su -c 'lsmod' > before.txt
# 开游戏进一局
adb shell su -c 'lsmod' > after.txt
diff before.txt after.txt
```

把名字填进 `modules.list`（一行一个），重启或重新刷一次。

---

## 三个开关

模块目录 `/data/adb/modules/ace_ko_blocker/`（安装时在 `modules_update/`）：

| 文件 | 默认 | 作用 |
|---|---|---|
| `modules.list` | 空 | 每行一个内核模块名。空着 = 模块什么都不做 |
| `dryrun` | `1` | `1` 只记日志不卸；自动识别成功时会自动改 `0` |
| `force` | `0` | `0` 只卸引用计数为 0 的；`1` 才 `rmmod -f` |

改完不用重启，杀一下守护再重来：

```bash
adb shell su -c 'kill -9 $(cat /data/local/tmp/ace_ko.pid); sh /data/adb/modules/ace_ko_blocker/apply_now.sh'
```

---

## 日志

```bash
adb shell su -c 'tail -f /data/local/tmp/ace_ko.log'
```

日志封顶 256KB，只在状态变化时写，不会刷屏也不会撑爆 `/data`。

---

## 功耗（v2 守护实测）

| 实现 | 单轮耗时（246 行 /proc/modules） |
|---|---|
| shell 逐行 `while read` | 9.3 ms |
| 单条 `grep -qE "^(a|b) "` | **1.5 ms** |

- 开机 10 分钟内 2 秒一轮，之后 30 秒一轮
- 合计约 3160 轮 / 天 × 4.5 ms ≈ **14 秒 CPU / 天**，单核 0.016%
- `sleep` 不持 wakelock，系统 deep sleep 时循环跟着停，待机不耗电

---

## 关于「会不会自动重启」

不会。`rmmod` 是热卸载，不触发 reboot。

- 模块没被引用（ref=0）→ 卸载成功，系统无感
- 模块被占用且没开 `force` → 直接失败返回 `Resource temporarily unavailable`，什么都不发生
- `rmmod -f` 强卸被占用的模块才是唯一有风险的路径，所以 `force` 默认 `0`

## 如果 rmmod 报 `Operation not permitted`

内核开了 `CONFIG_MODULE_FORCE_UNLOAD=n`，或者模块是 builtin（编进内核，`/proc/modules` 根本不列）。这时得靠 SUSFS 屏蔽 `/proc/modules` / `/proc/kallsyms` 读取，或者 patch 内核。
