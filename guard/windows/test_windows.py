#!/usr/bin/env python3
"""Windows 环境自检 + 模板匹配回归测试。
用法: py guard\windows\test_windows.py
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).parent))

ok = True
for mod in ["cv2", "mss", "numpy", "pynput"]:
    try:
        __import__(mod)
        print(f"PASS import {mod}")
    except ImportError as e:
        print(f"FAIL import {mod}: {e}")
        ok = False

if not ok:
    print("先装依赖: py -m pip install mss opencv-python pynput numpy")
    sys.exit(1)

import cv2
from guard_windows import load_templates, match_score

templates = load_templates()
print(f"templates: {len(templates)}")
if not templates:
    print("FAIL 没找到模板 test/templates/guard_*.png")
    sys.exit(1)

cases = [
    ("guard_mid.png", True),
    ("guard_small.png", True),
    ("guard_right.png", True),
    ("guard_full.png", True),
    ("guard_full2.png", True),
    ("no_guard_cursor.png", False),
]
passed = failed = 0
for name, expect_guard in cases:
    p = ROOT / "test" / "fixtures" / name
    if not p.exists():
        print(f"SKIP {name} 不存在")
        continue
    img = cv2.imread(str(p), cv2.IMREAD_GRAYSCALE)
    score = match_score(img, templates)
    good = (score >= 0.62) == expect_guard
    print(f"{'PASS' if good else 'FAIL'} {name} score={score:.3f} expect={'guard' if expect_guard else 'noguard'}")
    passed += good
    failed += not good

print(f"---\npass={passed} fail={failed}")
sys.exit(0 if failed == 0 else 1)
