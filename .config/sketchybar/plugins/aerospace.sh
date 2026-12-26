#!/usr/bin/env bash
# Update the whole AeroSpace workspace list in sketchybar.
#
# usage: aerospace.sh WORKSPACE...
#
# The arguments are the workspaces that have a sketchybar item. A workspace is
# shown if it has windows or is active, meaning focused or visible on any
# monitor. The title of a workspace that's empty and inactive is cleared.
#
# One hidden item runs this script for the entire list, so each event costs one
# set of AeroSpace queries and one sketchybar call instead of one per workspace.

# Provides the workspace title functions and truncate_str.
# shellcheck source=../../aerospace/scripts/common.bash
source "$HOME/.config/aerospace/scripts/common.bash"

MAX_WORKSPACE_TITLE_LEN=12

# Sets of workspace names, filled in by query_workspaces.
declare -A focused active occupied

# Returns nonzero if AeroSpace can't be queried.
query_workspaces() {
  local workspaces windows ws is_focused is_visible

  workspaces="$(aerospace list-workspaces --all \
    --format '%{workspace}|%{workspace-is-focused}|%{workspace-is-visible}')" || return
  windows="$(aerospace list-windows --all --format '%{workspace}')" || return

  while IFS='|' read -r ws is_focused is_visible; do
    [[ "$ws" ]] || continue
    if [[ "$is_focused" == true ]]; then focused["$ws"]=1; fi
    if [[ "$is_focused" == true || "$is_visible" == true ]]; then active["$ws"]=1; fi
  done <<<"$workspaces"

  while read -r ws; do
    if [[ "$ws" ]]; then occupied["$ws"]=1; fi
  done <<<"$windows"

  # Some workspace is always focused, so finding none means the output was bad.
  (( ${#focused[@]} ))
}

clear_unused_titles() {
  # Windows can all disappear from AeroSpace temporarily, such as while the
  # screen is locked, so having no windows anywhere isn't a reason to clear
  # titles.
  (( ${#occupied[@]} )) || return

  local file ws
  for file in "$WORKSPACE_TITLES_DIR"/*; do
    [[ -f "$file" ]] || continue
    ws="${file##*/}"
    if [[ ! "${occupied["$ws"]}" && ! "${active["$ws"]}" ]]; then
      archive_workspace_title "$ws"
    fi
  done
}

# Print the workspace name, followed by its title if it has one.
workspace_label() {
  local title
  title="$(get_workspace_title "$1")"
  printf '%s' "$1"
  if [[ "$title" ]]; then
    printf ' %s' "$(truncate_str "$title" "$MAX_WORKSPACE_TITLE_LEN")"
  fi
}

update_sketchybar() {
  local ws args=()
  for ws in "$@"; do
    args+=(--set "space.WS$ws")

    if [[ ! "${occupied["$ws"]}" && ! "${active["$ws"]}" ]]; then
      # This hides the entire item, unlike label.drawing=off, which leaves a gap.
      args+=(drawing=off)
      continue
    fi

    args+=(drawing=on label="$(workspace_label "$ws")")
    if [[ "${focused["$ws"]}" ]]; then
      args+=(background.drawing=on)
    else
      args+=(background.drawing=off)
    fi
    if [[ "${occupied["$ws"]}" ]]; then
      args+=(label.color=0xffffffff label.font.style=Bold)
    else
      args+=(label.color=0xffdddddd label.font.style=Italic)
    fi
  done

  if (( ${#args[@]} )); then
    sketchybar "${args[@]}"
  fi
}

main() {
  query_workspaces || fatal "couldn't query AeroSpace - leaving the workspace list alone"
  clear_unused_titles
  update_sketchybar "$@"
}
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
