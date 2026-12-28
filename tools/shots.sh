#!/bin/bash
# Pictures of places without taking focus: bash tools/shots.sh "name,hour,x,z,yaw,pitch;name,hour,spot"
cd "$(dirname "$0")/.."; G="./runtime/godot-4.5.1/Godot_v4.5.1-stable_win64_console.exe"
printf '[display]\nwindow/size/no_focus=true\nwindow/size/borderless=true\n' > override.cfg; trap 'rm -f override.cfg' EXIT
timeout ${T:-75} "$G" --path . --audio-driver Dummy --disable-vsync --position 9000,9000 --resolution ${R:-1280x720} -- "shots=$1" 2>&1 | grep -vE "^$|Vulkan|Godot E" | awk '!s[$0]++' | head -${N:-50}
