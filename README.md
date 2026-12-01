# crDroid 13.1 salami 内核：SukiSU Nova / KernelSU Next + SUSFS

给一加 11（salami）、crDroid 13.1 / Android 17 编译的两套内核，**并行维护，二选一刷**：

| | **SukiSU Nova 版（默认推荐）** | **KernelSU Next 版** |
|---|---|---|
| 管理器 | SukiSU Nova `v3.0.0` | KernelSU Next |
| workflow | `build-sukisu.yml` | `build.yml` |
| SUSFS | v2.4.0 | v2.3.0（跟随 WildKernels fix patches） |
| Root 形态 | 内建内核（无 LKM 产物） | 内建内核 + 可选 LKM |
| 产物 | `boot.img`、`AK3_*.zip`、`info.txt` | `boot.img`、`init_boot.img`、`AK3_*.zip`、`info.txt` |
| Release tag | `crdroid13-<date>-sukisu-susfs<ver>-<run>` | `crdroid13-<date>-ksun<ver>-susfs<ver>-<run>` |
| 触发 | 仅手动 | 手动 + 改 workflow 自动 + 每 6 小时定时 |

两套的 `boot.img` **互相覆盖**（boot 分区只有一个），所以叫并行，不是共存。

改造自 [fishing-agents/LineageOS_KSUN_SUSFS](https://github.com/fishing-agents/LineageOS_KSUN_SUSFS)。内核源码换成 crDroid，stock `boot.img` / `init_boot.img` 从 crDroid 官方 SourceForge recovery 目录直接拉。

## 为什么有两套

KernelSU Next 在 crDroid 上有个实际问题：模块安装有 5–10 秒风险检测等待，部分模块（例如 PUIInstaller 这类自带 installer 的包安装器）在 KSUN + Hybrid Mount 下会 `ClassNotFoundException` 起不来。

SukiSU Nova 的 `builtin-new` 分支把 SUSFS、内置 Zygisk 都做进内核扩展，模块安装无风险检测等待，管理器也更轻。所以默认走 SukiSU Nova，KSUN 保留作为备选和对照。

## 为什么不用 LOS24 那个包

`boot.img` 里打包的是特定 ROM 的内核 + ramdisk + 版本字符串。LOS24 的内核 release 是 `5.15.223-ga3039b28d0a9`，crDroid 13.1 是 `5.15.223-g68fc396ad5e5`。vermagic 不同，`vendor_dlkm` 模块加载失败，刷进去起不来。所以必须针对 crDroid 单独编译。

## 数据源

| 项目 | 来源 |
|---|---|
| stock boot.img / init_boot.img | `https://sourceforge.net/projects/crdroid/files/salami/13.x/recovery/YYYYMMDD-boot.img` |
| 最新构建日期 | `crdroidandroid/android_vendor_crDroidOTA` 的 `17.0/salami.json` |
| 内核源码 | `crdroidandroid/android_kernel_oneplus_sm8550` 分支 `17.0` |
| modules 树 | `crdroidandroid/android_kernel_oneplus_sm8550-modules` 分支 `17.0` |
| KernelSU Next | 33388 (`4cb8ee68`)，对应 WildKernels fix patches |
| SukiSU Nova | `builtin-new` 分支（内置 SUSFS 扩展） |
| SUSFS | KSUN 版 pin v2.3.0 (`2ad2973`)；SukiSU 版用 `gki-android13-5.15` HEAD (v2.4.0) |

## 刷入

刷之前先看 `info.txt` 里的 `crdroid stock boot.img date`，必须和手机 **设置 → 关于手机** 的构建日期一致。

### SukiSU Nova 版

```bash
adb reboot bootloader
fastboot flash boot_a boot.img
fastboot flash boot_b boot.img
fastboot reboot
```

重启后从 [SukiSU Nova Releases](https://github.com/SukiSU-Nova/SukiSU-Nova/releases) 自行下载管理器 APK 安装（arm64-v8a）。

也可以用 `AK3_salami_crDroid13_SukiSU_SUSFS*.zip` 在 recovery 卡刷，效果和 fastboot 刷 `boot.img` 一样。**保留 stock `init_boot.img` 不动**。

### KernelSU Next 版

两个互斥选项，**二选一，不要都刷**。

**选项 A —— 内核内置 KSUN + SUSFS（推荐）**

刷 `boot.img` 或 `AK3_*.zip`，保留 stock `init_boot.img`。

```bash
adb reboot bootloader
fastboot boot boot.img          # 先临时启动测试
# 进系统后 KernelSU Next 管理器应显示 supported + SUSFS
fastboot flash boot_a boot.img
fastboot flash boot_b boot.img
```

**选项 B —— LKM 模式（无 SUSFS）**

刷 `init_boot.img`，保留 stock `boot.img`。用的是 crDroid 原版内核 + 匹配 KMI 的 `kernelsu.ko`。

```bash
adb reboot bootloader
fastboot flash init_boot init_boot.img
```

## 在两套之间切换

1. 进旧管理器，把已装模块全部停用（两套共用 `/data/adb/modules`，残留模块可能让新内核起不来）
2. 卸载旧管理器 APK
3. `adb reboot bootloader`，刷目标那套的 `boot.img`（A/B 两个槽都刷）
4. 重启，装目标那套的管理器

不需要刷回 stock 再刷，直接覆盖即可；`init_boot` 只有 KSUN 的选项 B 会动。

## 版本匹配

crDroid 更新会覆盖 `boot`（和/或 `init_boot`），更新后 root 会丢。等本仓库发布对应新版本再刷，或者 fork 后 Run workflow 指定 `crdroid_date`。

SukiSU 版没有定时任务，crDroid 出新版本后需要手动跑一次；KSUN 版每 6 小时会检查一次 OTA JSON。

## 回滚

刷回同日期 stock 镜像（SourceForge recovery 目录）：

```bash
fastboot flash boot_a 20261130-boot.img
fastboot flash boot_b 20261130-boot.img
fastboot flash init_boot 20261130-init_boot.img   # 只有用过 LKM 才需要
```

## 已知限制：getpriority UID 可见性

Duck Detector 的 `getpriority UID visibility` 警告是 **HMA 隐藏包的固有痕迹**，不是 root 暴露：它一半来自内核能探到那些 UID 在跑，一半来自 PackageManager 查不到对应包名。内核只能影响前者，永远改不掉后者。

因此本仓库的两套默认构建都**不再注入 getpriority 干预**：

- KSUN 版已移除内建的 `fgetpriority`（反枚举加扰，需 `TIF_SECCOMP` 才触发，实测空转）
- SukiSU 版已移除 `CONFIG_KSU_SUSFS_PRIORITY_UID_FILTER=y`（黑名单制，UID 会随安装/卸载漂移，维护成本高）

SUSFS v2.4.0 的过滤钩子仍在源码里，需要时可通过 workflow 输入或手动加回 `CONFIG_KSU_SUSFS_PRIORITY_UID_FILTER=y` 并 `ksud susfs set-priority-uid-filter` 配置，但别指望它消掉这条警告。

## 手动构建

Fork 本仓库 → Actions：

- SukiSU Nova：`Build crDroid 13.1 salami SukiSU Nova + SUSFS kernel`
- KernelSU Next：`Build crDroid 13.1 salami KSUN + SUSFS kernel`

输入项：

| 输入 | 说明 |
|---|---|
| `kernel_ref` | crDroid 内核分支/commit，默认 `17.0` |
| `sukisu_ref` / `ksun_ref` | 管理器侧分支/commit |
| `susfs_ref` | susfs4ksu 引用；KSUN 版默认 pin 到匹配 fix patches 的 v2.3.0 |
| `crdroid_date` | 强制构建某一期（YYYYMMDD），留空取 OTA JSON 最新 |
| `release` | 是否发布 Release |
| `force` | 即使已有同期 Release 也重建 |

产物在 Artifacts 和 Releases。改 workflow 文件本身也会触发一次 KSUN 构建（`push` 里只监听 `build.yml`）。

## 免责声明

非官方构建，与 LineageOS / crDroid / OnePlus / KernelSU / SukiSU 项目无关。需要已解锁 bootloader。刷机前留好 stock 镜像以便回滚。
