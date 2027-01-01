#!/usr/bin/env bash
# Show the battery level of a Bluetooth keyboard, or hide the item when the
# keyboard isn't connected.
#
# Usage: keyboard_battery.sh <device name>
#
# The name must match the one in `pmset -g accps`, which lists accessories as:
#  -Keychron K2 HE (id=41620400)	79%;

device="$1"
percentage="$(pmset -g accps | grep -F -- "-$device (id=" | grep -Eo '[0-9]+%' | head -n 1)"

if [[ -z "$percentage" ]]; then
  sketchybar --set "$NAME" drawing=off
  exit 0
fi

color=0xffffffff
if (( ${percentage%\%} <= 20 )); then
  color=0xfffc0000
fi

sketchybar --set "$NAME" drawing=on label="$percentage" \
           icon.color="$color" label.color="$color"
