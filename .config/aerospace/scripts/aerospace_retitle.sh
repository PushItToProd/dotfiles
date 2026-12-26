#!/usr/bin/env bash
# Set a display title for the focused workspace.
#
# AeroSpace can't rename workspaces, so titles are stored separately (see
# common.bash) and shown next to the workspace's real name in sketchybar and
# choose_workspace.sh. Titles last until they're cleared.

PROGDIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"

# shellcheck source=common.bash
source "$PROGDIR/common.bash"

usage() {
  cat <<USAGE
usage: ${0##*/} [--name TITLE | --nameif TITLE]

With no arguments, prompt for a title. Submitting an empty title clears it.

  --name TITLE      Set the title. An empty TITLE clears it.
  --nameif TITLE    Set the title only if the workspace doesn't have one.
USAGE
} >&2

# Print the title entered by the user. Returns 1 if the prompt was cancelled.
prompt_for_title() {
  # This hacks `choose` into a text input. By default, choose won't show its
  # prompt if stdin is empty, but `-e` forces it to show the prompt anyway. `-m`
  # returns the user's input no matter what (by default inputs not in the stdin
  # list will be ignored), `-n` sets the number of rows choose shows below the
  # text input (0 since there are no options to choose form), `-q` sets the
  # initial input if we already have a title, and `-p` sets the prompt displayed
  # when the input is empty.
  choose -e -m -n 0 -p "Workspace title" -q "$1" </dev/null
}

main() {
  local workspace current_title new_title status

  workspace="$(aerospace list-workspaces --focused)"
  [[ "$workspace" ]] || fatal "couldn't get the focused workspace"
  current_title="$(get_workspace_title "$workspace")"

  case "$#:$1" in
    0:)
      new_title="$(prompt_for_title "$current_title")"
      status="$?"
      if (( status == 1 )); then
        return 0 # cancelled
      elif (( status != 0 )); then
        fatal "choose failed with status $status"
      fi
      ;;
    2:--name)
      new_title="$2"
      ;;
    2:--nameif)
      if [[ "$current_title" ]]; then
        echo "workspace $workspace is already titled '$current_title'" >&2
        return 0
      fi
      new_title="$2"
      ;;
    *)
      usage
      exit 2
      ;;
  esac

  set_workspace_title "$workspace" "$new_title" \
    || fatal "couldn't save the title for workspace $workspace"

  sketchybar --trigger aerospace_workspace_change \
    FOCUSED_WORKSPACE="$(aerospace list-workspaces --focused)"
}
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
