# 清理目标分级表

## Safe Targets（可直接清理，无需确认）

| 目标 | 路径 | 典型大小 | 说明 |
|------|------|----------|------|
| **Updater 缓存** | `AppData\Local\` 下以 `*-updater` 或 `@*` 的文件夹 | 0.1~3 GB | 各类软件的更新缓存，删除自动重建。⚠ 脚本内为硬编码列表（见 clean_safe.py），新出现的 updater 需手动加入，如 `com.ugreen.desktop-updater`（UGREEN NAS 客户端，~425 MB）、`@deepseek-aidsh-desktop-updater`（~158 MB）、`chatglm-updater`（~63 MB）、`qclaw-updater`（~518 MB）、`starlit-desktop-updater`（~877 MB，单文件 installer.exe）、`xiaomi-mimo-desktop-updater`（~339 MB，单文件 installer.exe） |
| **C 盘根目录临时文件** | `C:\temp_ts_merge` | 0.1~1 GB | TS 下载临时碎片，视频下完即可删除 |
| **旧 NVIDIA 驱动缓存** | `NVIDIA\DXCache\` 中非当前驱动前缀的文件 | 几十 MB~数 GB | 不同前缀=不同驱动版本。非当前前缀可直接删除。当前前缀通过 `clean_deep.py` 扫描确定 |
| **用户 Temp** | `%TEMP%` | 几十~几百 MB | 临时文件，无实际用途 |
| **npm/pip 缓存** | `%LOCALAPPDATA%\pip\cache`、`%LOCALAPPDATA%\npm-cache`、`%LOCALAPPDATA%\pnpm-cache` | 几十~几百 MB | 删除下次安装重新下载 |
| **WinGet 安装包缓存** | `%LOCALAPPDATA%\Microsoft\WinGet\Packages` | 0.1~0.7 GB | winget 下载的安装包（msix/zip），装完即无用，下次安装重下。（2026-11-28 实测 706 MB） |
| **uv / pnpm 包缓存** | `%LOCALAPPDATA%\uv\cache`、`%LOCALAPPDATA%\pnpm\store` | 0.3~0.9 GB | Python uv 与 pnpm 的包存储，删了重装时重下。（2026-11-28：uv 501 MB + pnpm store 356 MB） |
| **百度网盘客户端缓存** | `%APPDATA%\baidunetdisk\{Cache, Code Cache, GPUCache, Service Worker, DawnGraphiteCache}` | 0.2~0.5 GB | Chromium 内核缓存，不含下载文件。（2026-11-28：407 MB） |
| **酷狗缓存/日志** | `%APPDATA%\KuGou8\{ImagesCache, log}` | 0.1~0.3 GB | 图片缓存与日志。`AppStore`/`OfflinePackage` 可能含已下载资源，不清。（2026-11-28：234 MB） |
| **KOOK 缓存/日志** | `%APPDATA%\KOOK\{Cache, Code Cache, GPUCache, logs}` | 0.2~0.4 GB | Chromium 缓存 + 日志。（2026-11-28：294 MB） |
| **Trae CN 日志/缓存** | `%APPDATA%\Trae CN\{logs, CachedData, Crashpad}` | 0.1~0.4 GB | ⚠ `ModularData\ai-agent\database.db` 是 AI 会话历史，绝对不碰。（2026-11-28：243 MB） |
| **360 下载缓存** | `%APPDATA%\360Safe\360Down` | 几十~百 MB | 软件管家下载残留。（2026-11-28：69 MB） |
| **腾讯系日志** | `%APPDATA%\Tencent\Logs` | 几十~几百 MB | 微信/QQ 日志，不含聊天数据。（2026-11-28：174 MB） |
| **Steam htmlcache** | `%LOCALAPPDATA%\Steam\htmlcache` | 200~300 MB | Steam 内置浏览器缓存，无害 |
| **bililive** | `%LOCALAPPDATA%\bililive` | 100~200 MB | B站直播缓存 |
| **ima.copilot 缓存** | `%LOCALAPPDATA%\ima.copilot` | 600~700 MB | IMA 知识库客户端缓存，删除自动重建 |
| **NEO 着色器缓存** | `%LOCALAPPDATA%\NEO\neo_compiler_cache` | ~200 MB | OpenCL 着色器编译缓存（.cl_cache），删除下次运行自动重建 |
| **GameViewer webviewcache** | `%LOCALAPPDATA%\GameViewer\webviewcache` | ~125 MB | 网页视图缓存，可安全删除 |
| **OfficePLUS WebView2** | `%LOCALAPPDATA%\OfficePLUS\webview2` | ~130 MB | OfficePLUS 的 WebView2 缓存，可安全删除 |
| **CrashDumps 崩溃转储** | `%LOCALAPPDATA%\CrashDumps` | 几十~几百 MB | 程序崩溃转储文件，无实际用途。清内容不删目录（2026-09-12 清出 204 MB） |
| **SquirrelTemp 更新残留** | `%LOCALAPPDATA%\SquirrelTemp` | 0~600 MB | .NET Squirrel 安装器（KOOK 等）的更新包残留，含 `*.nupkg` + `app-*.7z`。清内容不删目录 |
| **Nsight**（⚠需管理员） | `C:\ProgramData\NVIDIA Corporation\Nsight`（msi 安装包残留）+ 任意 `Nsight*` 目录 | 0.5~1.6 GB | CUDA 开发者调试工具，纯剪辑/游戏用户用不到，可直接删。**⚠ 2026-11-28 实测：`Program Files\NVIDIA Corporation` 下已经没有任何 `Nsight*`**（只剩 `NVIDIA app` / `NvContainer` / `FrameViewSDK` 等运行时），原来硬编码的 `Nsight Systems 2022.4.2` / `Nsight Compute 2022.3.0` 每次都 SKIP。真正残留是 `ProgramData\NVIDIA Corporation\Nsight` = 526 MB，整个目录就是一个 `nsight_visual_studio_edition-*.msi`。脚本已改成两处根通配扫描 |
| **NVIDIA Installer2**（⚠需管理员） | `C:\Program Files\NVIDIA Corporation\Installer2` | ~300 MB | NVIDIA 安装器残留缓存，可直接删除。**需管理员** → 用 `scripts/clean_admin.ps1` |
| **华硕出厂驱动包** | `C:\eSupport\eDriver` | 4.9 GB | ASUS 机（TUF FX507VU）出厂驱动安装包。删了不影响系统，驱动可从华硕官网按型号重下。**2026-11-06 实测可删，清出 4.91 GB** |
| **Windows 更新残留**（⚠需管理员） | `C:\$WinREAgent` | 1~2 GB | `Backup`(winre.wim) + `Scratch`(update.wim) + `Rollback`。更新完就不用了。**实测普通会话删不掉（TrustedInstaller 持有）**，需管理员或磁盘清理 |
| **WinSxS 临时区**（⚠需管理员） | `C:\Windows\WinSxS\Temp` | 几百 MB~1 GB | DISM 工作目录，**不是组件库本体**（组件库是 `WinSxS` 本身，绝不动）。更新/CBS 跑完即残留 |
| **休眠文件**（⚠需管理员） | `C:\hiberfil.sys` | ≈ 物理内存 × 40%（16G 机器约 6.3 GB） | `powercfg /h off` 关闭休眠后自动删除。**代价：失去休眠 + 快速启动**（合盖变睡眠，电池缓耗）。`powercfg /h on` 可恢复。脚本开关 `-DisableHibernate`。**⚠ 2026-11-28 实测：`Test-Path 'C:\hiberfil.sys'` 返回 False、`Get-Item -Force` 返回 Length=0** —— 只有 `Get-ChildItem 'C:\' -Force -Filter` 拿得到真实值，脚本已按此修 |

> **⚠ 需要管理员权限的目标**：`C:\Program Files\*` 和 `C:\Windows\*` 下的所有目标，普通会话删不掉（访问被拒绝）。
> Hermes 会话里也**无法自动提权**：`Start-Process -Verb RunAs` 会被 UAC 取消，且 `-Verb RunAs` 与 `-RedirectStandardOutput` 参数集冲突。
> 统一走 `scripts/clean_admin.ps1`，由用户在管理员 PowerShell 里手动运行（一次搞定 Nsight ×2 + Installer2 + WinUpdate 缓存，`-DriverStoreFiles` 可带上旧驱动）。

## Confirm Targets（需用户确认）—— Trae AI IDE 数据

| 目标 | 路径 | 典型大小 | 说明 |
|------|------|------|------|
| **Trae CN 数据** | `%APPDATA%\Trae CN` + `~\.trae-cn` | 4.4 + 0.7 GB | 字节 AI IDE。`ModularData\ai-agent\database.db` 是 AI 会话历史（1.6 GB，删了对话全丢），`logs`/`CachedData`/`Crashpad` 是纯垃圾可随手清（~0.9 GB）。**用户态度（2026-08-25 澄清）：本体留在 D 盘不删，只清 C 盘数据目录**。整个数据目录可删 ~5 GB |
| **TRAE SOLO CN 数据** | `%APPDATA%\TRAE SOLO CN` | 3.5 GB | 同上。`ModularData\ai-agent\vm\tools` 是 AI agent 运行时（3.4 GB），删了重下。整体可删 |
| **Trae 安装本体** | `D:\Trae CN`（D 盘） | 1.2 GB | 官方卸载器 `unins000.exe`。**用户明确保留，不删** |

## Confirm Targets（需用户确认）

| 目标 | 路径 | 典型大小 | 说明 |
|------|------|------|------|
| **当前 NVIDIA DXCache** | `NVIDIA\DXCache\` 中当前驱动前缀的文件 | 几百 MB~数 GB | 着色器编译缓存，删除后游戏需要重新编译 shader，用 `clean_deep.py` 扫描确定 |
| **剪映缓存** | `%LOCALAPPDATA%\JianyingPro\User Data\{Cache, CEF\Cache, Log}` | 0.2~0.3 GB | 视频编辑缓存。**仅可清 `Cache/`、`CEF/Cache/`、`Log/`**（已由 `clean_conservative.py` 收口）。`ComponentStore/`（ONNX Runtime, ~1.7GB）、`SupplysStore/`（ASR 模型, ~1.1GB）是运行时依赖，不是缓存，清了剪映 AI 字幕就坏 |
| **Steam 下载缓存** | `%LOCALAPPDATA%\Steam` | 0.5~10+ GB | 游戏下载缓存，删除 Steam 需重新验证 |
| **Edge 数据** | `%LOCALAPPDATA%\Microsoft\Edge\User Data\Default` | 0.5~2 GB | 浏览器数据。通过 Edge 内置清理更安全（保留 Login Data/Profile） |
| **EBWebView 残留** | `%LOCALAPPDATA%\EBWebView` | ~100~150 MB | Electron 嵌入式浏览器残留文件，是缓存不是数据 |
| **CalabiYau 缓存** | `%LOCALAPPDATA%\CalabiYau\cache` + `QtWebEngine` | ~44 MB | 应用缓存 + 内嵌浏览器缓存。`Saved/` 是用户数据不碰 |
| **GenerativeGame 崩溃日志** | `%LOCALAPPDATA%\GenerativeGame\.sentry-native` | ~0.5 MB | 崩溃日志，可删。`Saved/` 是用户数据不碰 |
| **Doubao 缓存系列** | `%LOCALAPPDATA%\Doubao\User Data\Default\` 下 `Cache`/`Code Cache`/`GPUCache`/`Service Worker`/`DawnGraphiteCache` | ~100 MB | Chromium 缓存可重建。⚠ `IndexedDB` 是聊天记录（~1.1 GB）NoTouch |
| **DriverStore 旧 NVIDIA 驱动** | `C:\Windows\System32\DriverStore\FileRepository\nvami.inf_amd64_*` | 2.6~3 GB/份 | 新旧驱动镜像各一份。`pnputil /delete-driver` **实测走不通**（`nvami.inf` 多版本共存 → 恒报 "presently installed"，重启无效，见 reference.md 2026-09-25 纠正）。可行路径是**文件级直删目录**：`clean_admin.ps1 -DriverStoreFiles` / `clean_driverstore.py --force`。**⚠ 当前驱动只能以「设备实际绑定的注册表 DriverVersion」为准，不能取版本号最大**——NVIDIA App 可能已把新版包装进 DriverStore 却没绑到设备（2026-11-14 实测：库里有 32.0.16.2101，设备仍绑 32.0.16.1742，按版本号排序会把正在用的驱动当旧版删掉）。**⚠ 代价：失去回滚到被删版本的能力**。**判据（2026-11-14 核实）**：`pnputil /enum-devices /drivers` 里设备块内的「**驱动程序名称**」才是正在用的，「**兼容的驱动**」只是兼容备用、没被选用。当晚实测 RTX 4060 的「驱动程序名称」=`oem145.inf`(32.0.16.1742)、「兼容的驱动」=`oem59.inf`(32.0.16.2101) → oem59 可删。注册表 `Class\{4d36e968-...}\<0000>\DriverVersion` 与之一致，两条互为佐证 |
| **NVIDIA App OTA缓存（旧版）** | `C:\ProgramData\NVIDIA Corporation\NVIDIA app\UpdateFramework\ota-artifacts\grd\post-processing\` 中**低于当前版本的 GUID 子目录** | 2~4 GB/个 | 通过 inf 内 `DriverVer` 判断版本（如 `32.0.16.1074`），低于当前驱动版本的可删。**⚠ 先杀 NVIDIA 进程再删** |
| **NVIDIA App OTA缓存（当前版）** | 同上，但版本匹配当前驱动 | 2~4 GB | 可留作修复/回滚缓存，也可删（删了 App 下次更新会重新下载）。**⚠ 先杀进程** |
| **华硕出厂恢复映像** | `C:\Recovery\Customizations\usmt.ppkg` | 6.4 GB | ASUS OEM 定制恢复包，供「设置→恢复→重置此电脑」用。**⚠ 删了失去一键恢复出厂能力**（本地重装系统仍可用 U 盘/媒体创建工具）。普通会话**可删**（2026-11-06 实测，清出 6.43 GB）。留空目录别删 `C:\Recovery` 本身 |

## 小米互联服务（MI）—— 2026-11-14 首次摸底

> 阁下当天新装（`Program Files\MI` 建于 22:40）。**整套 2.97 GB 起步，且安装/使用过程中仍在增长。**
> 同一时间它往 C 盘系统 Python 装了约 760 MB 语音栈（torch/sympy/vosk/transformers/speech_recognition，22:41–22:43），
> 疑似 AIService 的 Python 依赖 —— **别当垃圾清**。
> 除下表标注可清的缓存外，其余全属「正在使用的功能」，一律不碰。
>
> ⚠ **gallery 是活体增长项**：2026-11-14 一小时内 931 MB → 1.14 GB，正在从手机同步相册。
> 它在同步完成前会一直吃盘，这是 C 盘「清完又掉」的元凶之一。

| 档位 | 路径 | 大小 | 说明 |
|------|------|------|------|
| Safe | `%LOCALAPPDATA%\MI\ContinuityApp\Cache` + `GPUCache` + `logs` | ~22 MB | 应用缓存与日志，可重建。体积小，`clean_conservative` 顺带带走即可 |
| Confirm | `%LOCALAPPDATA%\MI\ContinuityApp\micloud\gallery` | 0.9~1.2 GB 且**在涨** | **相册同步缓存**。手机端保留原件，删了下次打开相册重新拉。→ `clean_mi.py --force` |
| Confirm | `%PROGRAMDATA%\MI\AIService\search\cache` | ~450 MB 且**在涨** | **AI 搜索索引库** `ai_database1.db`。删了会重建、也会随使用继续增长。**治本是设置里关掉「AI 搜索 / 本地索引」**，别在清理上跟它拉锯 |
| NoTouch | `C:\Program Files\MI\*` | 1.4~1.5 GB | 程序本体：HyperConnect ~1.03 GB（互联/互传核心）+ AIService ~0.42 GB |
| NoTouch | `%LOCALAPPDATA%\MI\ContinuityApp\miclaw.sqlite` | ~90 MB | 对话/状态库 |
| NoTouch | `%LOCALAPPDATA%\MI\ContinuityApp\micloud\note\attachments` | ~55 MB | 笔记附件同步 |
| NoTouch | `%LOCALAPPDATA%\MI\ContinuityApp\runtimes` | ~26 MB | 运行时 |
| NoTouch | `%LOCALAPPDATA%\MI\ContinuityApp\Partitions\*\Preferences`、`SharedStorage`、`DIPS` | 小 | WebView 分区状态，删了要重新登录/配置（同目录下的 `GPUCache`/`DawnGraphiteCache` 才是缓存） |
| NoTouch | `%LOCALAPPDATA%\Programs\Python\Python311\Lib\site-packages\{torch,sympy,vosk,transformers,speech_recognition,whisper}` | ~760 MB | 随小米互联服务装入的语音栈（22:41–22:43 时间戳），**不是垃圾** |

## NoTouch（绝对不碰）

这些是运行时组件或用户数据，不是缓存，不能清理。

| 路径 | 说明 | 典型大小 |
|------|------|----------|
| `%LOCALAPPDATA%\JianyingPro\User Data\ComponentStore\onnxruntime_gpu` | 剪映 AI 推理引擎（ONNX Runtime GPU），清掉剪映 AI 功能不可用 | ~1.7 GB |
| `%LOCALAPPDATA%\JianyingPro\User Data\SupplysStore\local-asr-supplies` | 剪映本地语音识别模型，清掉字幕功能需重新下载 | ~1.1 GB |
| `%LOCALAPPDATA%\Doubao\User Data\Default\IndexedDB` | 豆包聊天记录存储 | ~1.1 GB |
| `%LOCALAPPDATA%\Programs\Python` | Python/ML 运行环境 | |
| `%LOCALAPPDATA%\RimSort\instances` | RimWorld 模组实例数据 | |
| `%LOCALAPPDATA%\Tencent\QQGuild` | QQ 频道客户端数据 | |
| `%LOCALAPPDATA%\Packages` | Windows Store UWP 系统目录 | |
| `%LOCALAPPDATA%\NVIDIA Corporation\NVIDIA app` | NVIDIA 控制面板数据 | |
| `C:\Program Files\Adobe\*` | Adobe 全套（AE/PR/AU/PS），视频剪辑吃饭工具 | ~11 GB |
| `C:\Program Files\Microsoft Office*` | Office，工作必需 | ~5 GB |
| `~/.qclaw/memory/lossless/` | QClaw 工作区上下文记忆，删了对话历史丢失 | ~600 MB |
| `~/.qclaw/workspace-agent-*` | 各 agent 工作区文件 | 各 ~10-50 MB |

## C 盘警戒值

- C 盘 < 5 GB → 建议用户清理，但可继续工作
- C 盘 < 2 GB → 停止写入，优先报告

## 清理历史记录格式

每次清理用 `--log` 自动追加到 **`scripts/cleanup_history.md`**（历史表不维护在 reference.md，reference.md 仅保留摘要示例）：

```
| YYYY-MM-DD | 类型 | 清理前 (GB) | 清理后 (GB) | 释放 (GB) |
```
