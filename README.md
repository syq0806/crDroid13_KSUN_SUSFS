# crDroid 13.1 salami KernelSU Next + SUSFS + NoMount 内核

给一加 11（salami）crDroid 13.1 / Android 17 编译的内核，内置 KernelSU Next + SUSFS，并默认内置 NoMount VFS 重定向子系统。
用Workbuddy基于 [fishing-agents/LineageOS_KSUN_SUSFS](https://github.com/fishing-agents/LineageOS_KSUN_SUSFS) 改造，如果
想用请自测：
内核源码从 LineageOS 换成 crDroid，stock boot.img / init_boot.img 从 crDroid 官方 SourceForge recovery 目录直接拉取。

## 为什么不用 LOS24 那个包

`boot.img` 里打包的是特定 ROM 的内核 + ramdisk + 版本字符串。LOS24 的包内核 release 是
`5.15.223-ga3039b28d0a9`，crDroid 13.1 是 `5.15.223-g68fc396ad5e5`。vermagic 不同，
vendor_dlkm 模块加载失败，刷进去起不来。所以必须针对 crDroid 单独编译。

## 数据源

| 项目 | 来源 |
|---|---|
| stock boot.img / init_boot.img | `https://sourceforge.net/projects/crdroid/files/salami/13.x/recovery/YYYYMMDD-boot.img` |
| 最新构建日期 | `crdroidandroid/android_vendor_crDroidOTA` 的 `17.0/salami.json` |
| 内核源码 | `crdroidandroid/android_kernel_oneplus_sm8550` 分支 `17.0` |
| modules 树 | `crdroidandroid/android_kernel_oneplus_sm8550-modules` 分支 `17.0` |
| KernelSU Next | WildKernels fix patches 对应版本 33388 (4cb8ee68) |
| SUSFS | v2.3.0 (2ad2973)，gki-android13-5.15 分支 |
| NoMount 内核源码 | `maxsteeel/nomount` 固定提交 `0824fe86` |
| NoMount 用户态模块 | `maxsteeel/nomount` Release `v2.3.1` |

构建在 GitHub Actions 每周日检查一次，crDroid 出新版本且本地没发布过时自动构建。也可手动触发。

## 两个互斥的刷入选项

下载 release 里的产物，**二选一，不要两个都刷**：

### 选项 A —— 内核内置 KSUN + SUSFS + NoMount（推荐）

刷 `boot.img` 或 `AK3_*.zip`，保留 stock `init_boot.img`。默认构建启用 `CONFIG_NOMOUNT=y`。

```bash
# 先确认手机里的构建日期和 info.txt 一致
adb reboot bootloader
fastboot boot boot.img          # 先临时启动测试
# 进系统后 KernelSU Next 管理器应显示 supported + SUSFS
fastboot flash boot boot.img    # 确认没问题再固化
```

AK3 zip 用于 recovery 卡刷（OrangeFox/TWRP 等），效果和 fastboot 刷 `boot.img` 完全一样。

刷完内核后，在 KernelSU 管理器中刷 Release 里的 `NoMount-*.zip`，再重启。该模块检测到内置驱动后不会加载 `.ko`，只提供 WebUI、`nm` 命令和模块接管功能。

### 选项 B —— LKM 模式（无 SUSFS）

刷 `init_boot.img`，保留 stock `boot.img`。用的是 crDroid 原版内核 + 匹配 KMI 的 `kernelsu.ko`。

```bash
adb reboot bootloader
fastboot flash init_boot init_boot.img
```

这条就是官方 KernelSU 的 LKM 方案。之前在 crDroid 上装不上是因为修补包里的 kernelsu.ko vermagic
对不上厂商内核；这里用 crDroid 自己的 init_boot + 对应 KMI 重新生成，匹配度更高。

此选项没有 SUSFS，也没有内置 NoMount；Release 中的 NoMount 模块会尝试加载自带 LKM，能否使用取决于 `.ko` 与当前内核是否匹配。

## 版本匹配

`info.txt` 里 `crdroid stock boot.img date` 必须和手机 **设置 → 关于手机** 里的构建日期一致。
crDroid 更新会覆盖 `boot`（和/或 `init_boot`），更新后 root 会丢，等本仓库发布对应新版本再刷，
或者自己 fork 后 Run workflow 指定 `crdroid_date`。

## 回滚

刷回对应日期的 stock 镜像即可（同 SourceForge recovery 目录）：

```bash
fastboot flash boot 20261123-boot.img
fastboot flash init_boot 20261123-init_boot.img
```

## 手动构建

Fork 本仓库 → Actions → `Build crDroid 13.1 salami KSUN + SUSFS + NoMount kernel` → Run workflow。
可指定 `crdroid_date` 强制构建某一期；`use_nomount` 默认开启，手动构建可关闭。`nomount_ref` 和 `nomount_module_tag` 分别固定内核源码与配套模块版本。产物在 Artifacts 和 Releases，Release 始终包含 NoMount 模块 ZIP。

## 自建 ROM 专用：build-custom-kernel.yml

`build.yml` 只适用于 crDroid **官方发布版**，因为它把 SourceForge 上的 `${date}-boot.img` 当作模板，并强制 release 等于该 boot.img 的版本字符串。自编译 ROM 的 boot.img 不在 SourceForge 上，所以新增了 `Build custom-ROM kernel (KSUN + SUSFS + NoMount)`（`.github/workflows/build-custom-kernel.yml`），差异只有三点：

| 项目 | build.yml | build-custom-kernel.yml |
|---|---|---|
| boot.img 模板 | SourceForge `${date}-boot.img` | `boot_url` 输入（默认本仓库 `boot-stock` release 的 `boot.img.gz`） |
| 内核源码 | 分支 `17.0` HEAD | `kernel_ref` 钉死 commit，避免漂移 |
| kernel release | 取官方 boot.img banner | 取传入 boot.img 的 banner（自建版是 `5.15.223-g68fc396ad5e5-dirty`） |

其余 KSUN / SUSFS / WildKernels fix / NoMount / AK3 / manager APK 逻辑与原 flow 一致，另外修掉了原 flow 里 `setup.sh` 从未被调用的问题（原 flow 只是把脚本下载下来就 `cd KernelSU-Next` 了）。

用法：

```bash
# 1. 把自建 ROM 的 boot.img 压一下再传（约 96MB → 21MB）
gzip -9 -c boot.img > boot.img.gz
gh release create boot-stock boot.img.gz --prerelease -R syq0806/crDroid13_KSUN_SUSFS

# 2. Actions → Build custom-ROM kernel → Run workflow
#    boot_url 默认已指向上面这个资产；kernel_ref 用自建 ROM 编译时的内核 commit
```

关键约束：**`kernel_ref` 必须与自建 ROM 编译内核时用的是同一个 commit**。不同 commit 的源码会让模块符号/行为漂移，即使 release 字符串被强制对齐，也可能出现 vendor 模块加载异常。ROM 重新编译后如果内核没变，`boot-stock` 资产可以继续复用；内核变了就要重新上传并更新 `kernel_ref`。

## 免责声明

非官方构建，与 LineageOS / crDroid / OnePlus 无关。需要已解锁 bootloader。
刷机前留好 stock 镜像以便回滚。
