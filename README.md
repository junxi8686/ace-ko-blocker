# ACE KO Blocker

**一个只干一件事的模块：执行 `rmmod inte`。**

`inte` 是腾讯 ACE 在 ColorOS 上的内核反作弊驱动（`/sys/module/inte`、`/proc/inte_ko`、`/proc/inte_status`、`/proc/inte_systbl` 都是它）。

没有常驻进程，没有循环检测，不占 CPU。

---

## 只在这两个时机执行

| 时机 | 动作 | 说明 |
|---|---|---|
| **刷入模块时** | 执行一次 `rmmod inte` | 刷完立刻生效，不用重启 |
| **每次开机** | 执行一次 `rmmod inte` | 开机 15 秒后动手，等系统服务把驱动加载出来 |

就这两次。执行完脚本就退出，不在后台留任何东西。

---

## 装

1. SukiSU / Magisk / APatch 里刷 `ace-ko-blocker-v1.0.zip`
2. 安装界面会直接打印执行结果
3. 不用重启 —— 刷的时候就卸了

---

## 装的时候看到什么

```
- modules.list 有效行数=1
- before:
    inte  loaded, ref=0
- running rmmod now
- after:
    inte  removed
- ACE /proc nodes:
    /proc/inte_ko  gone
    /proc/inte_status  gone
    /proc/inte_systbl  gone
- result: module removed
```

三个 `gone` + `result: module removed` 就是成功了。

---

## 开机后确认

```bash
adb shell su -c 'cat /data/local/tmp/ace_ko.log'
adb shell su -c 'cat /proc/modules | grep inte'
```

日志正常长这样：

```
[post-fs-data] skip by design
[boot] service.sh start
[boot] running rmmod
rmmod inte OK
[boot] done
```

第二条没输出 = 内核里已经干净了。

---

## 三个开关

在 `/data/adb/modules/ace_ko_blocker/` 里：

| 文件 | 默认 | 作用 |
|---|---|---|
| `modules.list` | `inte` | 要卸的模块名，一行一个 |
| `dryrun` | `0` | 改成 `1` 只记日志不动手 |
| `force` | `0` | 改成 `1` 用 `rmmod -f`，强卸被占用的 |

改完下次开机生效。

---

## 如果开机后 `inte` 又回来了

说明系统在开机流程里主动加载了它，而且是被占用的状态。把 `force` 改成 `1`：

```bash
adb shell su -c 'echo 1 > /data/adb/modules/ace_ko_blocker/force'
```

然后重启。

`rmmod -f` 会强制卸掉被引用的模块。少数情况下会导致依赖它的服务崩溃重启，如果出现异常就改回 `0`。

---

## 风险

- `rmmod` 是热卸载，**不会重启**，也不删文件
- 引用计数为 0 才会卸，`force=0` 时被占用的模块会跳过，什么都不发生
- 驱动重启后会自己回来，所以每次都靠开机那次执行
- 如果驱动是 builtin（编进内核，`/proc/modules` 里没有），`rmmod` 够不着，得靠 SUSFS 屏蔽 `/proc/inte_*`
