#!/usr/bin/env bash
# Open a new Firefox window on the current workspace.
#
# `firefox --new-window` and `open -na Firefox` focus Firefox's last-used window
# first, which makes AeroSpace switch to that window's workspace. Clicking the
# menu item through the Accessibility API avoids that.

osascript -e '
if application "Firefox" is running then
  tell application "System Events" to tell process "Firefox"
    click menu item "New Window" of menu "File" of menu bar item "File" of menu bar 1
  end tell
else
  tell application "Firefox" to activate
end if
'
