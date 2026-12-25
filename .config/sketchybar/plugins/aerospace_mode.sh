#!/usr/bin/env bash
# Show the current AeroSpace mode, or hide the item in main mode.
#
# Triggered by on-mode-changed in aerospace.toml. The mode is queried here
# instead of being passed in the event so that the label is also correct after
# sketchybar reloads.

mode="$(aerospace list-modes --current)"
if [[ "$mode" == main ]]; then
  sketchybar --set "$NAME" drawing=off
else
  sketchybar --set "$NAME" drawing=on label="${mode:-mode unknown}"
fi
