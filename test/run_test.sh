#!/bin/bash
# GUARD 检测回归测试：用 test/fixtures 里的截屏验证检测器
# 用法: bash test/run_test.sh
set -u
cd "$(dirname "$0")/.."

DETECTOR="archer/guard/ocr_guard"
if [ ! -x "$DETECTOR" ]; then
  echo "未找到编译好的 $DETECTOR，先编译:"
  echo "  cd archer/guard && swiftc -O ocr_guard.swift -o ocr_guard"
  exit 1
fi

pass=0; fail=0
check() {
  local file="$1" expect="$2"  # expect: guard | noguard
  local score
  score=$("$DETECTOR" "$file")
  if awk "BEGIN{exit !($score < 0.75)}"; then
    py="$HOME/Library/Application Support/GuardDetector/venv/bin/python"
    if [ -x "$py" ]; then
      s2=$("$py" archer/guard/match_one.py "$file")
      awk "BEGIN{exit !($s2 >= 0.62)}" && score=1.000
    fi
  fi
  local ok=0
  if [ "$expect" = "guard" ]; then
    awk "BEGIN{exit !($score >= 0.75)}" && ok=1
  else
    awk "BEGIN{exit !($score < 0.75)}" && ok=1
  fi
  if [ "$ok" = "1" ]; then
    echo "PASS $file score=$score expect=$expect"; pass=$((pass+1))
  else
    echo "FAIL $file score=$score expect=$expect"; fail=$((fail+1))
  fi
}

check test/fixtures/guard_mid.png   guard
check test/fixtures/guard_small.png guard
check test/fixtures/guard_right.png guard


check test/fixtures/no_guard_cursor.png noguard

check test/fixtures/guard_full.png guard

check test/fixtures/guard_full2.png guard

echo "---"
echo "pass=$pass fail=$fail"
[ "$fail" = "0" ]
