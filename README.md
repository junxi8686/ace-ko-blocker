# ACE KO Blocker

**一个只干一件事的模块：帮你执行 `rmmod inte`。**

`inte` 是腾讯 ACE 在 ColorOS 上的内核反作弊驱动（`/sys/module/inte`、`/proc/inte_ko`、`/proc/inte_status`、`/proc/inte_systbl` 都是它）。

模块不删任何文件、不改系统分区、不重启手机。驱动被卸掉后重启就会自己回来，等于每次开机重新生效。

作者：Vxcore

---

## 什么时候执行命令

| 时机 | 做什么 |
|---|---|
| **刷入模块时** | 立刻执行一次 `rmmod inte`，不用重启 |
| **手机运行期间** | 每 2 秒检查一次 `/proc/modules`，发现 `inte` 又出现就再卸一次 |
| **每次开机** | 开机完成后自动拉起守护，继续每 2 秒检查 |

命令就是：

```sh
rmmod inte
```

被占用时（引用计数不为 0）用 `rmmod -f inte`，把 `force` 文件改成 `1` 就行。

---

## 装

1. 在 KernelSU / Magisk / APatch 里刷 `ace-ko-blocker-v1.0.zip`
2. 安装界面看到 `install complete` 就成功了
3. **不用重启**

刷进去之后模块列表会显示 `ACE KO Blocker 1.0`。

---

## 确认是否生效

安装界面会直接打印：

```
- checking targets:
    inte  loaded, ref=0
- guard started
    rmmod inte ok (ref=0)
- checking ACE /proc nodes:
    /proc/inte_ko  gone
    /proc/inte_status  gone
    /proc/inte_systbl  gone
```

三个 `gone` = 已经卸掉了。

随时再看：

```bash
adb shell su -c 'cat /data/local/tmp/ace_ko.log'
adb shell su -c 'cat /proc/modules | grep inte'     # 没输出就是干净的
```

---

## 三个开关

在 `/data/adb/modules/ace_ko_blocker/` 里：

| 文件 | 默认 | 作用 |
|---|---|---|
| `modules.list` | `inte` | 要卸的模块名，一行一个 |
| `dryrun` | `0` | 改成 `1` 就只记日志不动手 |
| `force` | `0` | 改成 `1` 用 `rmmod -f`，强卸被占用的 |

改完不用重启，重启守护即可：

```bash
adb shell su -c 'kill -9 $(cat /data/local/tmp/ace_ko.pid); sh /data/adb/modules/ace_ko_blocker/apply_now.sh'
```

---

## 风险

- `rmmod` 是热卸载，**不会重启**，也不删文件
- 引用计数为 0 才会卸，`force=0` 时被占用的模块会直接跳过，什么都不发生
- 如果驱动是 builtin（编进内核，`/proc/modules` 里没有），`rmmod` 够不着，得靠 SUSFS 屏蔽 `/proc/inte_*`
