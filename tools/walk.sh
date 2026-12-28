#!/bin/bash
# Walks the main routes and sits on every bench without a window.
cd "$(dirname "$0")/.."; G="./runtime/godot-4.5.1/Godot_v4.5.1-stable_win64_console.exe"
timeout 60 "$G" --headless --path . -- shots=walk 2>&1 | grep -E "^walk|STUCK|BENCH|STAND|benches|screens|SCRIPT|at:.*gd" | awk '!s[$0]++' | head -40
