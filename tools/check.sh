#!/bin/bash
# Script errors of every file, a few seconds.
cd "$(dirname "$0")/.."; G="./runtime/godot-4.5.1/Godot_v4.5.1-stable_win64_console.exe"
timeout 60 "$G" --headless --path . --import 2>&1 | grep -E "ERROR|^ +at:.*gd:" | awk '!s[$0]++' | head -30
