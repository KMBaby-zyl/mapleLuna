#!/usr/bin/env python3
"""Match GUARD template in one screenshot file; print best score. Used by Hammerspoon."""
import sys
from pathlib import Path

import cv2

BASE = Path(__file__).resolve().parents[1] / "test"
templates = []
for name in ["guard_big.png", "guard_small.png", "guard_right.png", "guard_mid.png", "guard_full2.png"]:
    t = cv2.imread(str(BASE / "templates" / name), cv2.IMREAD_GRAYSCALE)
    if t is not None:
        templates.append(t)
img = cv2.imread(sys.argv[1], cv2.IMREAD_GRAYSCALE)
if img is None or not templates:
    print("0")
    sys.exit(0)

# Downscale screenshot first: full Retina + 15 scales is too slow (~3s).
TARGET_W = 1280
if img.shape[1] > TARGET_W:
    ratio = TARGET_W / img.shape[1]
    img = cv2.resize(img, (TARGET_W, int(img.shape[0] * ratio)), interpolation=cv2.INTER_LINEAR)

best = 0.0
for tpl in templates:
    for scale in [0.2, 0.3, 0.4, 0.5, 0.65, 0.8, 1.0]:
        w, h = int(tpl.shape[1] * scale), int(tpl.shape[0] * scale)
        if w < 20 or w > img.shape[1] or h > img.shape[0]:
            continue
        t = cv2.resize(tpl, (w, h), interpolation=cv2.INTER_LINEAR)
        res = cv2.matchTemplate(img, t, cv2.TM_CCOEFF_NORMED)
        best = max(best, float(res.max()))
print(f"{best:.3f}")
