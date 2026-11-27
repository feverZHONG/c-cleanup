# C盘提权清理 — 需要管理员权限的目标，一次 UAC 全搞定
#
# 用法（在「管理员」PowerShell 里跑）：
#     powershell -NoProfile -ExecutionPolicy Bypass -File clean_admin.ps1
#     powershell -NoProfile -ExecutionPolicy Bypass -File clean_admin.ps1 -DryRun
#     powershell -NoProfile -ExecutionPolicy Bypass -File clean_admin.ps1 -DriverStore
#
# Hermes 会话里无法自动提权（Start-Process -Verb RunAs 会被 UAC 取消，
# 且 -Verb RunAs 与 -RedirectStandardOutput 参数集冲突），所以由用户手动以管理员身份运行。
#
# 本文件必须存为 UTF-8 with BOM，否则 PS 5.1 按 GBK 读会吃掉引号导致解析失败。
#
# 只清理 targets.md 中标注为 Safe 的目标，外加 DriverStore 旧驱动（需 -DriverStore 开关）。

param(
    [switch]$DriverStore,       # 清 DriverStore 旧驱动（pnputil 正规卸载路径）
    [switch]$DriverStoreFiles,  # ⭐ 清 DriverStore 旧驱动（文件级直删，绕过 pnputil 引用计数）
    [switch]$DisableHibernate,  # 关闭休眠，释放 C:\hiberfil.sys（代价：失去休眠 + 快速启动）
    [switch]$DryRun
)

$ErrorActionPreference = 'Continue'
$script:freed = 0
$script:rows  = @()

function Get-FreeBytes { (Get-PSDrive C).Free }

function Remove-Target {
    param([string]$Path, [string]$Label)
    if (-not (Test-Path $Path)) { $script:rows += ("[SKIP] {0} : 不存在" -f $Label); return }

    # ⚠ -Force 必须带：$WinREAgent 等目录内文件带 Hidden/System 属性，
    #   不带 -Force 统计恒为 0 MB（2026-11-14 实测：0 MB vs 实际 1972 MB）。
    if ($DryRun) {
        $size = (Get-ChildItem $Path -Recurse -File -Force -EA SilentlyContinue |
                 Measure-Object Length -Sum).Sum
        if (-not $size) { $size = 0 }
        $script:rows += ("[DRY]  {0} : {1:N0} MB" -f $Label, ($size/1MB))
        return
    }

    # ⚠ 实跑的大小只能用「C 盘剩余空间前后差值」——这是唯一不会撒谎的度量。
    #   2026-11-28 实测：WinSxS\Temp 明明 598 MB / 509 个文件一点没删掉，
    #   递归枚举却在实跑时静默返回空（-EA SilentlyContinue 把异常吞了），
    #   于是 $size/$after 双双为 $null → $got = 0 → 输出「[PART] : 0 MB（目录保留）」，
    #   看着像"清过但被占用"，实际是假账。Disk 差值直接反映真删了多少。
    $before = Get-FreeBytes
    try {
        Remove-Item $Path -Recurse -Force -EA Stop
    } catch {
        # 被占用时退化为「清内容保留目录」
        Get-ChildItem $Path -Force -EA SilentlyContinue | Remove-Item -Recurse -Force -EA SilentlyContinue
    }
    $got = [math]::Max((Get-FreeBytes) - $before, 0)
    $script:freed += $got
    if ($got -le 0) {
        $script:rows += ("[FAIL] {0} : 没删掉（TrustedInstaller / 进程持有）→ 用磁盘清理或重启后再清" -f $Label)
    } else {
        $script:rows += ("[OK]   {0} : {1:N0} MB" -f $Label, ($got/1MB))
    }
}

# 管理员自检
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "[ERROR] 需要管理员权限。请以管理员身份重开 PowerShell 再运行。" -ForegroundColor Red
    exit 1
}

$nv = 'C:\Program Files\NVIDIA Corporation'

# --- Safe: CUDA 开发调试工具（剪辑/游戏用户用不到，几百 MB ~ 1 GB 每个）---
# ⚠ 不能硬编码版本号。NVIDIA 每次更新都换版本目录名，2026-11-28 实测本机
#    `Program Files\NVIDIA Corporation` 下已经一个 Nsight 都没有（只剩 NVIDIA app /
#    NvContainer 等运行时），原来的 'Nsight Systems 2022.4.2' 每次都是 SKIP —— 
#    真正残留的是 `ProgramData\NVIDIA Corporation\Nsight`（526 MB，整个目录就是一个
#    nsight_visual_studio_edition-*.msi 安装包）。改成两处根通配扫描。
foreach ($nsRoot in @($nv, 'C:\ProgramData\NVIDIA Corporation')) {
    Get-ChildItem $nsRoot -Directory -Filter 'Nsight*' -Force -EA SilentlyContinue | ForEach-Object {
        Remove-Target $_.FullName ("Nsight 残留 [{0}]" -f $_.FullName)
    }
}

# --- Safe: NVIDIA 安装器残留 ---
Remove-Target (Join-Path $nv 'Installer2') 'NVIDIA Installer2 残留'

# --- Safe: Windows Update 下载缓存（停 wuauserv 再清，不动 TrustedInstaller）---
$wu = 'C:\Windows\SoftwareDistribution\Download'
if (Test-Path $wu) {
    if ($DryRun) {
        $s = (Get-ChildItem $wu -Recurse -File -Force -EA SilentlyContinue | Measure-Object Length -Sum).Sum
        $script:rows += ("[DRY]  Windows Update 下载缓存 : {0:N0} MB" -f ($s/1MB))
    } else {
        $s = (Get-ChildItem $wu -Recurse -File -Force -EA SilentlyContinue | Measure-Object Length -Sum).Sum
        net stop wuauserv /y 2>&1 | Out-Null
        Get-ChildItem $wu -Force -EA SilentlyContinue | Remove-Item -Recurse -Force -EA SilentlyContinue
        net start wuauserv 2>&1 | Out-Null
        $a = (Get-ChildItem $wu -Recurse -File -Force -EA SilentlyContinue | Measure-Object Length -Sum).Sum
        $script:freed += ($s - $a)
        $script:rows += ("[PART] Windows Update 下载缓存 : {0:N0} MB (目录保留)" -f (($s-$a)/1MB))
    }
}

# --- Safe: Windows 恢复环境更新残留（C:\$WinREAgent）---
# Backup=winre.wim 备份 / Scratch=update.wim 临时解压区 / Rollback=回滚点。更新完即无用。
Remove-Target 'C:\$WinREAgent' 'WinREAgent 更新残留'

# --- Safe: WinSxS 临时区（DISM 工作目录，不是组件库本体）---
Remove-Target 'C:\Windows\WinSxS\Temp' 'WinSxS\Temp 临时区'

# --- Confirm: 关闭休眠，释放 C:\hiberfil.sys（需 -DisableHibernate）---
if ($DisableHibernate) {
    $hf = 'C:\hiberfil.sys'
    # ⚠ 两个坑叠在一起，2026-11-28 实测：
    #   (1) Test-Path 'C:\hiberfil.sys' 返回 **False** —— 它带 System 属性，权限判定为「不存在」；
    #   (2) Get-Item -Force 也返回 Length = 0。
    #   两者任一都会让预览显示「将释放 0 MB」，看着像开关没生效。
    #   唯一可靠的是 Get-ChildItem C:\ -Force -Filter 拿 Length（实测 6715408384 = 6.25 GiB）。
    function Get-HiberSize {
        $x = Get-ChildItem 'C:\' -Force -Filter 'hiberfil.sys' -EA SilentlyContinue | Select-Object -First 1
        if ($x) { [int64]$x.Length } else { 0 }
    }
    $s = Get-HiberSize
    if ($DryRun) {
        $script:rows += ("[DRY]  关闭休眠将释放 hiberfil.sys : {0:N0} MB（代价：失去休眠 + 快速启动）" -f ($s/1MB))
    } else {
        powercfg /h off 2>&1 | Out-Null
        Start-Sleep -Seconds 2
        $a = Get-HiberSize
        $script:freed += ($s - $a)
        $script:rows += ("[OK]   关闭休眠 : {0:N0} MB（休眠/快速启动已关闭，powercfg /h on 可恢复）" -f (($s-$a)/1MB))
    }
} else {
    $script:rows += "[SKIP] 休眠文件 hiberfil.sys : 未加 -DisableHibernate 开关"
}

# --- Confirm: DriverStore 旧 NVIDIA 驱动 ---
# 两条路：
#   -DriverStore      → pnputil /delete-driver（正规卸载）。⚠ 实测走不通：
#                        nvami.inf 多版本共存时永远报 "One or more devices are presently installed"，
#                        重启无效（2026-09-22 重启后仍失败）。保留此开关仅为兼容/留证。
#   -DriverStoreFiles → ⭐ 文件级直删 DriverStore 目录，绕过 pnputil 的引用计数。
#                        自动读每个 nvami.inf 的 DriverVer，与当前驱动版本比对，
#                        只删版本低于当前的目录，保留当前版本。删前打印清单。
$dsRepo = 'C:\Windows\System32\DriverStore\FileRepository'

if ($DriverStore) {
    $dsScript = Join-Path $PSScriptRoot 'clean_driverstore.py'
    if (Test-Path $dsScript) {
        $flag = if ($DryRun) { '' } else { '--force' }
        python $dsScript $flag 2>&1 | ForEach-Object { $script:rows += ("       {0}" -f $_) }
    } else {
        $script:rows += "[WARN] 找不到 clean_driverstore.py"
    }
} else {
    $script:rows += "[SKIP] DriverStore 旧驱动 (pnputil 路径) : 未加 -DriverStore 开关"
}

if ($DriverStoreFiles) {
    # 1. 当前驱动版本（registry 权威，比 nvidia-smi 的 616.92 格式更直接可比）
    $curVer = $null
    $cls = 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}'
    Get-ChildItem $cls -EA SilentlyContinue | ForEach-Object {
        $p = Get-ItemProperty $_.PSPath -EA SilentlyContinue
        # 按显卡描述匹配，不硬编码 oem 编号（oem 编号每装一次驱动就变，硬编码必然过期）
        if ($p.DriverDesc -match 'NVIDIA' -and $p.DriverVersion) { $curVer = $p.DriverVersion }
    }
    if (-not $curVer) {
        $script:rows += "[WARN] 无法确定当前驱动版本，跳过 DriverStore 文件级清理（保险起见不删）"
    } else {
        $script:rows += ("       当前驱动版本: {0}" -f $curVer)

        # 2. 枚举 nvami 目录 + 读各自的 DriverVer
        $cands = @()
        Get-ChildItem $dsRepo -Directory -Filter 'nvami.inf_amd64_*' -EA SilentlyContinue | ForEach-Object {
            $infFile = Join-Path $_.FullName 'nvami.inf'
            if (Test-Path $infFile) {
                $line = (Select-String -Path $infFile -Pattern '^\s*DriverVer' | Select-Object -First 1).Line
                if ($line -match ',\s*([\d.]+)\s*$') {
                    $ver = $Matches[1]
                    $sz = (Get-ChildItem $_.FullName -Recurse -File -Force -EA SilentlyContinue | Measure-Object Length -Sum).Sum
                    $cands += [pscustomobject]@{ Name = $_.Name; Full = $_.FullName; Ver = $ver; Size = $sz }
                }
            }
        }

        if (-not $cands) {
            $script:rows += "       未找到任何 nvami.inf_amd64_* 目录"
        } else {
            # 3. 版本比对：低于当前的删，等于当前的留
            $toDel = $cands | Where-Object { $_.Ver -ne $curVer }
            $keep  = $cands | Where-Object { $_.Ver -eq $curVer }

            foreach ($k in $keep)  { $script:rows += ("       [KEEP] {0} : ver={1} {2:N0} MB (当前驱动)" -f $k.Name, $k.Ver, ($k.Size/1MB)) }
            foreach ($d in $toDel) { $script:rows += ("       [DEL]  {0} : ver={1} {2:N0} MB" -f $d.Name, $d.Ver, ($d.Size/1MB)) }

            if (-not $toDel) {
                $script:rows += "       没有旧版本可删 ✓"
            } elseif ($DryRun) {
                $sum = ($toDel | Measure-Object Size -Sum).Sum
                $script:rows += ("       [DRY]  将释放 {0:N0} MB" -f ($sum/1MB))
            } else {
                foreach ($d in $toDel) {
                    try {
                        Remove-Item $d.Full -Recurse -Force -EA Stop
                        $script:freed += $d.Size
                        $script:rows += ("       [OK]   已删 {0} : {1:N0} MB" -f $d.Name, ($d.Size/1MB))
                    } catch {
                        $script:rows += ("       [FAIL] {0} : {1}" -f $d.Name, $_.Exception.Message)
                    }
                }
                $script:rows += "       ⚠ 已失去回滚到上述旧版驱动的能力（当前驱动不受影响）"
            }
        }
    }
    $script:rows += "       ⚠ 下次驱动更新后重跑本开关，才能清掉本次保留下来的上一版"
} else {
    $script:rows += "[SKIP] DriverStore 旧驱动 (文件级直删) : 未加 -DriverStoreFiles 开关"
}

$script:rows | ForEach-Object { Write-Host $_ }
Write-Host "=============================="
if ($DryRun) {
    Write-Host "预览模式，未删除任何文件。"
} else {
    Write-Host ("释放合计: {0:N2} GB" -f ($script:freed/1GB))
}
Write-Host ("C盘剩余: {0:N2} GiB" -f ((Get-PSDrive C).Free/1GB))
Write-Host "=============================="
