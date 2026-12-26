#!/usr/bin/env bash
# This is a callback script to be called for sketchybar items corresponding to
# each AeroSpace workspace. It updates each item's styling based on the state of
# the item's workspace.

## Uncomment this line to enable debug logging:
# AEROSPACE_SKETCHYBAR_DEBUG=1

# Provides get_workspace_title and truncate_str.
# shellcheck source=../../aerospace/scripts/common.bash
source "$HOME/.config/aerospace/scripts/common.bash"

MAX_WORKSPACE_TITLE_LEN=12

# TODO: Try finding a good way to hide labels for workspaces that are inactive.
# I tried using label.drawing=off, but that adds weird amounts of space between
# the labels that are visible.

# Check whether this item's workspace has open windows.
#
# Preconditions: check_workspace_state must be run first to set
# $has_open_windows.
has_open_windows() {
  [[ "$has_open_windows" ]]
}

# Check whether this item's workspace is currently focused.
#
# Preconditions: check_workspace_state must be run first to set
# $is_focused_workspace.
is_focused_workspace() {
  [[ "$is_focused_workspace" ]]
}

# Print the workspace name, followed by its title if it has one.
workspace_label() {
  local title
  title="$(get_workspace_title "$ws_name")"
  printf '%s' "$ws_name"
  if [[ "$title" ]]; then
    printf ' %s' "$(truncate_str "$title" "$MAX_WORKSPACE_TITLE_LEN")"
  fi
}

# Generate formatting params for the sketchybar item corresponding to ws_name.
update_sketchybar() {
  # Set default properties for each attribute to be sure they're always set.
  # BEWARE: Make sure to add properties here.
  bg_drawing=off
  label_color=0xffdddddd
  label_font_style=Italic

  # TODO: For now, we include the focused workspace here, but ideally I'd like
  # to find a way leave the workspace label gray and italic until it has open
  # windows. However, since this script only gets run when the focused workspace
  # changes, it won't update the active workspace.

  # if has_open_windows; then
  if has_open_windows || is_focused_workspace; then
    # If the workspace has open windows, make its label white and bold.
    echo "Workspace $ws_name has open windows and/or is focused"
    label_color=0xffffffff
    label_font_style=Bold
  else
    # If the workspace has no open windows, make its label grey and italic.
    echo "Workspace $ws_name has no open windows and is not focused"
    label_color=0xffdddddd
    label_font_style=Italic
  fi

  if is_focused_workspace; then
    # Draw a background for the focused workspace item only.
    echo "Workspace $ws_name is focused"
    bg_drawing=on
  else
    echo "Workspace $ws_name is not focused"
    bg_drawing=off
  fi

  params=(
    label="$(workspace_label)"
    background.drawing="$bg_drawing"
    label.color="$label_color"
    label.font.style="$label_font_style"
  )

  sketchybar --set "$NAME" "${params[@]}"
}

# Read the active workspaces file and update globals with the state of the
# focused workspace.
check_workspace_state() {
  # aerospace_active_workspaces.txt is updated by _update_active_workspaces.sh,
  # which should be invoked in exec-on-workspace-change and after-startup-command
  # in aerospace.toml.
  #
  # This file contains a list of workspace names in the format "ws:NAME" -- e.g.
  # "ws:1", "ws:2", etc. Matches below include the surrounding newlines so that
  # "ws:10" doesn't match "ws:100".
  active_workspaces=$'\n'"$(<"$ACTIVE_WORKSPACES_FILE")"$'\n'

  has_open_windows=
  if [[ "$active_workspaces" == *$'\n'"ws:$ws_name"$'\n'* ]]; then
    has_open_windows=1
  fi

  is_focused_workspace=
  # When sketchybar is restarted/reloaded, FOCUSED_WORKSPACE will be unset.
  # Therefore, iff FOCUSED_WORKSPACE is null, we check the active workspaces
  # file to see if this workspace is focused.
  if [[ "$FOCUSED_WORKSPACE" == "$ws_name" || ( ! "$FOCUSED_WORKSPACE" && "$active_workspaces" == *$'\n'"focused:$ws_name"$'\n'* ) ]]; then
    is_focused_workspace=1
  fi
}

main() {
  if [[ "$AEROSPACE_SKETCHYBAR_DEBUG" ]]; then
    exec >"/tmp/sketchybar_aerospace_plugin_$1.log" 2>&1
  fi

  # echo "===== $(date) -- ws_name=$1 ====="
  # set -x

  ws_name="$1"

  check_workspace_state
  update_sketchybar

  set +x
}
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi