#!/usr/bin/env bash

: <<'HOWTOINCLUDE'
PROGDIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"

# shellcheck source=common.bash
source "$PROGDIR/common.bash"
HOWTOINCLUDE

# Holds one file per titled workspace. Each file is named after its workspace
# and contains the title.
: "${WORKSPACE_TITLES_DIR="$HOME/.local/state/aerospace/workspace_titles"}"

# Holds the last automatically cleared title of each workspace, in the same
# format, along with a log of when each title was cleared.
: "${CLEARED_WORKSPACE_TITLES_DIR="$HOME/.local/state/aerospace/cleared_workspace_titles"}"

trim_string() {
    # Usage: trim_string "   example   string    " (emits "example string")
    : "${1#"${1%%[![:space:]]*}"}"
    : "${_%"${_##*[![:space:]]}"}"
    printf '%s\n' "$_"
}

# Print a workspace's title, or nothing if it doesn't have one.
get_workspace_title() {
  local file="$WORKSPACE_TITLES_DIR/$1"
  if [[ -f "$file" ]]; then
    printf '%s\n' "$(<"$file")"
  fi
}

# Set a workspace's title, or clear it if the title is blank.
set_workspace_title() {
  local file="$WORKSPACE_TITLES_DIR/$1" title
  title="$(trim_string "$2")"
  if [[ "$title" ]]; then
    mkdir -p "$WORKSPACE_TITLES_DIR" && printf '%s\n' "$title" >"$file"
  else
    rm -f "$file"
  fi
}

# Clear a workspace's title, keeping a copy so it can be recovered.
archive_workspace_title() {
  local title
  title="$(get_workspace_title "$1")"
  mkdir -p "$CLEARED_WORKSPACE_TITLES_DIR" \
    && mv -f "$WORKSPACE_TITLES_DIR/$1" "$CLEARED_WORKSPACE_TITLES_DIR/$1" \
    && printf '%s cleared title of workspace %s: %s\n' "$(date -Iseconds)" "$1" "$title" \
      >>"$CLEARED_WORKSPACE_TITLES_DIR/cleared.log"
}

# Maximum length of workspace titles in the choose pickers.
MAX_PICKER_TITLE_LEN=12

# Read "WORKSPACE | ..." lines and rewrite them as "WORKSPACE [TITLE] | ...",
# padding the first column so that the ones after it stay aligned.
add_workspace_titles() {
  local line ws title label width=0
  local labels=() rests=()

  while IFS= read -r line; do
    ws="$(trim_string "${line%%|*}")"
    rests+=("${line#*|}")

    title="$(truncate_str "$(get_workspace_title "$ws")" "$MAX_PICKER_TITLE_LEN")"
    label="$ws${title:+ [$title]}"
    labels+=("$label")
    if (( ${#label} > width )); then width="${#label}"; fi
  done

  local i
  for i in "${!labels[@]}"; do
    label="${labels[$i]}"
    printf '%s%*s |%s\n' "$label" "$(( width - ${#label} ))" '' "${rests[$i]}"
  done
}

remove_first_field_from_lines() {
  sed 's/[^|]* \| //'
}

error() {
  printf 'error: %s\n' "$*" >&2
}

fatal() {
  printf 'fatal: %s\n' "$*" >&2
  exit 1
}

is_assoc_array() {
  local -n __is_assoc_array__var="$1"
  [[ "${__is_assoc_array__var@a}" == *A* ]]
}

truncate_str() {
  local str="$1"
  local maxlen="$2"
  printf '%s' "$(trim_string "${str:0:$maxlen}")"
  if [[ "${#str}" -gt "$maxlen" ]]; then
    printf '%s' "..."
  fi
}
