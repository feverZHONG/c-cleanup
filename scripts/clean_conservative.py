"""C盘保守清理 - PowerToys Updates + Edge 缓存 + D3DSCache + npm-cache + Steam htmlcache + bililive + Doubao
适用于定期维护，不会破坏核心数据。"""
import os, sys, io
from utils import human, rm_dir, rm_dir_contents, get_c_drive_free, log_cleanup

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

DRY_RUN = "--dry-run" in sys.argv
LOG = "--log" in sys.argv

if DRY_RUN:
    print("=== C盘保守清理 [预览模式 --dry-run] ===")
else:
    print("=== C盘保守清理 ===")
print()

# 清理前基准：账本要的是「动手前还剩多少」，必须在任何删除发生之前取
free_start = get_c_drive_free()

def _dry_rm_dir(path, label):
    """Dry-run: scan dir size, no delete."""
    if os.path.isdir(path):
        sz = 0
        try:
            with os.scandir(path) as it:
                for e in it:
                    try: sz += e.stat().st_size
                    except: pass
        except: pass
        print(f"  [DRY] {label}: {human(sz)}")
        return sz
    return 0

def _dry_rm_dir_contents(path, label):
    """Dry-run: scan dir contents size, no delete."""
    if not os.path.isdir(path):
        print(f"  --  {label}: not exists")
        return 0
    sz = 0
    for entry in os.scandir(path):
        try:
            if entry.is_file(follow_symlinks=False):
                sz += entry.stat().st_size
            elif entry.is_dir(follow_symlinks=False):
                with os.scandir(entry.path) as it:
                    for e in it:
                        if e.is_file():
                            sz += e.stat().st_size
        except: pass
    if sz > 0:
        print(f"  [DRY] {label}: {human(sz)}")
    return sz

localappdata = os.path.expandvars(r"%LOCALAPPDATA%")
reclaimed = 0

# -- PowerToys Updates --
reclaimed += (_dry_rm_dir if DRY_RUN else rm_dir)(os.path.join(localappdata, "Microsoft", "PowerToys", "Updates"), "PowerToys Updates")

# -- Edge 缓存 (清内容不删目录) --
edge_default = os.path.join(localappdata, "Microsoft", "Edge", "User Data", "Default")
reclaimed += (_dry_rm_dir_contents if DRY_RUN else rm_dir_contents)(os.path.join(edge_default, "Cache"), "Edge Cache")
reclaimed += (_dry_rm_dir_contents if DRY_RUN else rm_dir_contents)(os.path.join(edge_default, "Code Cache"), "Edge Code Cache")

# -- Service Worker 缓存 --
sw_path = os.path.join(edge_default, "Service Worker")
if os.path.isdir(sw_path):
    reclaimed += (_dry_rm_dir_contents if DRY_RUN else rm_dir_contents)(sw_path, "Edge Service Worker")

# -- D3DSCache --
reclaimed += (_dry_rm_dir if DRY_RUN else rm_dir)(os.path.join(localappdata, "D3DSCache"), "D3DSCache")

# -- npm-cache --
reclaimed += (_dry_rm_dir if DRY_RUN else rm_dir)(os.path.join(localappdata, "npm-cache"), "npm-cache")

# -- Steam htmlcache (清内容) --
reclaimed += (_dry_rm_dir_contents if DRY_RUN else rm_dir_contents)(os.path.join(localappdata, "Steam", "htmlcache"), "Steam htmlcache")

# -- bililive --
reclaimed += (_dry_rm_dir if DRY_RUN else rm_dir)(os.path.join(localappdata, "bililive"), "bililive")

# -- Doubao 缓存 --
reclaimed += (_dry_rm_dir if DRY_RUN else rm_dir)(os.path.join(localappdata, "Doubao", "User Data", "update_downloads"), "Doubao update_downloads")
doubao_cc = os.path.join(localappdata, "Doubao", "User Data", "Default", "Code Cache")
reclaimed += (_dry_rm_dir_contents if DRY_RUN else rm_dir_contents)(doubao_cc, "Doubao Code Cache")
# Doubao Default 下其余可重建缓存（IndexedDB 是聊天记录，不碰）
for sub in ("Cache", "GPUCache", "Service Worker", "DawnGraphiteCache"):
    reclaimed += (_dry_rm_dir_contents if DRY_RUN else rm_dir_contents)(
        os.path.join(localappdata, "Doubao", "User Data", "Default", sub), f"Doubao {sub}")

# -- CalabiYau 缓存 (Saved 是用户数据，不碰) --
reclaimed += (_dry_rm_dir if DRY_RUN else rm_dir)(os.path.join(localappdata, "CalabiYau", "cache"), "CalabiYau cache")
reclaimed += (_dry_rm_dir if DRY_RUN else rm_dir)(os.path.join(localappdata, "CalabiYau", "QtWebEngine"), "CalabiYau QtWebEngine")

# -- GenerativeGame 崩溃日志 (Saved 是用户数据，不碰) --
reclaimed += (_dry_rm_dir if DRY_RUN else rm_dir)(os.path.join(localappdata, "GenerativeGame", ".sentry-native"), "GenerativeGame .sentry-native")

# -- 小米互联服务 ContinuityApp 应用缓存/日志 --
# 只清 Cache/GPUCache/logs 这三处小缓存。micloud\gallery（相册同步 ~1 GB 且在涨）
# 和 AIService\search\cache（AI 索引）属 Confirm，走 clean_mi.py --force，不在这儿顺手删。
# miclaw.sqlite / micloud\note\attachments / Partitions\* 是用户数据，不碰。详见 targets.md。
for sub in ("Cache", "GPUCache", "logs"):
    reclaimed += (_dry_rm_dir_contents if DRY_RUN else rm_dir_contents)(
        os.path.join(localappdata, "MI", "ContinuityApp", sub), f"MI ContinuityApp {sub}")

# -- 剪映：只清 Cache / CEF\Cache / Log --
# ComponentStore（ONNX Runtime ~1.7 GB）与 SupplysStore（ASR 模型 ~1.1 GB）是 AI 字幕
# 功能的运行时依赖，不是缓存 —— 清掉剪映 AI 功能就坏，属 NoTouch。
jydata = os.path.join(localappdata, "JianyingPro", "User Data")
for sub in ("Cache", r"CEF\Cache", "Log"):
    reclaimed += (_dry_rm_dir_contents if DRY_RUN else rm_dir_contents)(
        os.path.join(jydata, sub), f"JianyingPro {sub}")

print()
tag = "将释放" if DRY_RUN else "释放"
print(f"=== 总计{tag}: {human(reclaimed)} ===")

free_now = get_c_drive_free()
print(f"C 盘剩余: {free_now/1e9:.1f} GB")

if LOG and not DRY_RUN and reclaimed > 0:
    log_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "cleanup_history.md")
    log_cleanup("保守清理", free_start / 1e9, free_now / 1e9, reclaimed / 1e9, log_path)
