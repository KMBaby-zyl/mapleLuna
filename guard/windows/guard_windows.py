#!/usr/bin/env python3
"""Windows GUARD 监测：截屏 -> 模板匹配 -> 按键暂停 RMT，15 秒后恢复。

用法:
  pip install mss opencv-python pynput numpy
  python guard_windows.py --key -          # RMT 开关按键，默认 -
  python guard_windows.py --key f9 --dry-run

按 F8 开始/停止监测。开始时先按一次开关键启动 RMT 攻击。
"""
import argparse
import time
from pathlib import Path

import cv2
import mss
import numpy as np
from pynput.keyboard import Controller, Key, Listener

ROOT = Path(__file__).resolve().parents[2]
TEMPLATE_DIR = ROOT / "test" / "templates"
TEMP_DIR = ROOT / "temp"
THRESHOLD = 0.62
CHECK_INTERVAL = 0.3
RESUME_AFTER_SEC = 15
SCALES = [0.2, 0.3, 0.4, 0.5, 0.65, 0.8, 1.0]


def load_templates():
    templates = []
    for p in sorted(TEMPLATE_DIR.glob("guard_*.png")):
        t = cv2.imread(str(p), cv2.IMREAD_GRAYSCALE)
        if t is not None:
            templates.append(t)
            print(f"template: {p.name}")
    return templates


def match_score(img_gray, templates):
    if img_gray.shape[1] > 1280:
        r = 1280 / img_gray.shape[1]
        img_gray = cv2.resize(img_gray, (1280, int(img_gray.shape[0] * r)),
                              interpolation=cv2.INTER_LINEAR)
    best = 0.0
    for tpl in templates:
        for scale in SCALES:
            w, h = int(tpl.shape[1] * scale), int(tpl.shape[0] * scale)
            if w < 20 or w > img_gray.shape[1] or h > img_gray.shape[0]:
                continue
            t = cv2.resize(tpl, (w, h), interpolation=cv2.INTER_LINEAR)
            res = cv2.matchTemplate(img_gray, t, cv2.TM_CCOEFF_NORMED)
            best = max(best, float(res.max()))
    return best


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--key", default="-", help="RMT 开关按键，默认 -")
    ap.add_argument("--dry-run", action="store_true", help="只提示不按键")
    args = ap.parse_args()

    templates = load_templates()
    if not templates:
        print(f"没找到模板: {TEMPLATE_DIR}")
        return
    TEMP_DIR.mkdir(exist_ok=True)

    kb = Controller()
    state = {"running": False, "attack_on": False, "resume_at": 0.0}

    def tap():
        if args.dry_run:
            print(f"[dry-run] press {args.key}")
            return
        kb.press(args.key)
        time.sleep(0.03)
        kb.release(args.key)

    def set_attack(on, reason):
        if state["attack_on"] == on:
            return
        state["attack_on"] = on
        tap()
        print(f"attack {'started' if on else 'paused'} ({reason})")

    def on_press(key):
        if key == Key.f8:
            state["running"] = not state["running"]
            if state["running"]:
                print("监测已开启，攻击已启动")
                set_attack(True, "start")
            else:
                print("监测已停止，攻击已停")
                set_attack(False, "stop")

    Listener(on_press=on_press).start()
    print("按 F8 开始/停止监测，Ctrl+C 退出")

    shot_toggle = False
    with mss.mss() as sct:
        monitor = sct.monitors[1]
        while True:
            if not state["running"]:
                time.sleep(0.2)
                continue
            if not state["attack_on"] and time.time() >= state["resume_at"] > 0:
                set_attack(True, "15s resume")
                state["resume_at"] = 0.0
            shot = np.array(sct.grab(monitor))
            gray = cv2.cvtColor(shot, cv2.COLOR_BGRA2GRAY)
            shot_toggle = not shot_toggle
            cv2.imwrite(str(TEMP_DIR / ("guard-shot-a.png" if shot_toggle else "guard-shot-b.png")), shot)
            score = match_score(gray, templates)
            print(f"score={score:.3f} attack_on={state['attack_on']}")
            if score >= THRESHOLD and state["attack_on"]:
                set_attack(False, f"GUARD score={score:.3f}")
                state["resume_at"] = time.time() + RESUME_AFTER_SEC
            time.sleep(CHECK_INTERVAL)


if __name__ == "__main__":
    main()
