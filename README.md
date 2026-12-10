# ACE KO Blocker

开机自动 `rmmod` 腾讯 ACE 的内核模块，常驻守护防重新 `insmod`。

**不删任何文件、不改系统分区、不重启。** 内核模块重启后自然回来，等于每次开机重新生效。

## 三个开关（都在模块目录里，改完重启生效）

| 文件 | 值 | 含义 |
|---|---|---|
| `modules.list` | 每行一个模块名 | 空着 = 模块什么都不做 |
| `dryrun` | `1` / `0` | `1` 只往日志写「现在有哪个模块被加载」，不卸 |
| `force` | `0` / `1` | `0` 只卸引用计数为 0 的；`1` 才 `rmmod -f` |

**默认 `dryrun=1`**：刷进去也安全，先看日志确认名字对不对。

## 上线流程

1. 刷入 `ace-ko-blocker-v1.0.zip`
2. 装好 `modules.list`（名字用 `lsmod` 前后 diff 确认）
3. 重启，看 `/data/local/tmp/ace_ko.log` 里 `[dryrun] 检测到: ...` 是否抓准
4. 抓准了把 `dryrun` 改成 `0`，再重启

## 日志

```bash
adb shell su -c 'tail -f /data/local/tmp/ace_ko.log'
```

## 关于「会不会自动重启」

不会。`rmmod` 是热卸载，卸载内核模块不触发 reboot，Android 也不重启。

- 卸的模块没被引用（ref=0）→ 返回成功，系统无感
- 模块被占用 → 不加 `-f` 会直接失败返回 `Resource temporarily unavailable`，什么都不发生
- `-f` 强卸正在被占用的模块才是唯一有风险的路径（可能黑屏/掉盘），所以默认是 `0`，只在确认 ACE 的模块不被别人依赖后再打开

## 如果 rmmod 报 `Operation not permitted`

内核开了 `CONFIG_MODULE_FORCE_UNLOAD=n` 或模块是 builtin（编进内核，`/proc/modules` 根本不列）。这时 rmmod 这条路走不通，得靠 SUSFS 屏蔽 `/proc/modules` / `/proc/kallsyms` 读取，或者 patch 内核。

## 功耗与开机影响（v2 实测）

### 单轮检测成本

在同一台机器上用 246 行的 `/proc/modules` 跑 1000 轮取平均：

| 实现 | 单轮耗时 |
|---|---|
| shell 逐行 `while read` 扫 `/proc/modules` | 9.3 ms |
| 单条 `grep -qE "^(a|b) "` | **1.5 ms** |
| 每个模块一条 grep + 命中再 awk | 1.4 ms |

所以 v2 用的是单条 `grep -E`，比"逐行读"快 6 倍。手机上 ARM 慢一些，按 3 倍算约 4.5 ms/轮。

### 每天总开销

- 开机 10 分钟内：2 秒一轮 → 300 轮
- 之后：30 秒一轮 → 2860 轮
- 合计约 3160 轮 × 4.5 ms ≈ **14 秒 CPU / 天**，折合单核 0.016%

### 待机不耗电

`sleep` 是普通用户态定时器，**不持 wakelock**。系统进入 suspend（deep sleep）时这个循环跟着停住，不会把 CPU 唤醒。它只在你亮屏的时候真正跑。

### 开机路径零风险

- `post-fs-data.sh` **故意什么都不做** —— 这个钩子跑在 zygote 之前，是唯一能拖慢开机（卡开机动画）的位置
- `service.sh` 要等 `sys.boot_completed=1` 之后才动手，不参与开机流程
- 守护是 `setsid` 脱离的后台进程，不挂在 SurfaceFlinger / zygote 上

结论：这模块在原理上不可能让开机卡在第二屏。真卡了，查 Magisk 本体和别的模块：

```bash
adb shell su -c 'cat /data/adb/magisk.log | tail -50'
adb logcat -d | grep -iE "zygisk|lsposed|magisk"
```
