#!/bin/bash
# Prints a window's accessibility tree, one element per line, indented by depth:
#   role | title | description | value | position | size
# System Events' "entire contents" skips custom elements (the Archive's
# "About Counts" sits under a table header group), so this walks UI elements
# level by level instead.
# Usage: scripts/ax-tree.sh <window name> [depth=5] [process=MacKanban]
set -euo pipefail
window=${1:?usage: scripts/ax-tree.sh <window name> [depth] [process]}
depth=${2:-5}
process=${3:-MacKanban}

osascript - "$window" "$depth" "$process" <<'EOF'
on txt(v)
    try
        if v is missing value then return ""
        return v as text
    on error
        return ""
    end try
end txt

on walk(e, level, maxLevel, indent)
    tell application "System Events"
        set line_ to indent & my txt(role of e) & " | " & my txt(title of e) & " | " & my txt(description of e) & " | " & my txt(value of e)
        try
            set p to position of e
            set s to size of e
            set line_ to line_ & " | " & (item 1 of p) & "," & (item 2 of p) & " | " & (item 1 of s) & "x" & (item 2 of s)
        end try
        set out to line_ & linefeed
        if level < maxLevel then
            try
                repeat with c in (UI elements of e)
                    set out to out & my walk(c, level + 1, maxLevel, indent & "  ")
                end repeat
            end try
        end if
    end tell
    return out
end walk

on run argv
    set {windowName, maxLevel, processName} to {item 1 of argv, (item 2 of argv) as integer, item 3 of argv}
    tell application "System Events" to set w to window windowName of process processName
    return my walk(w, 0, maxLevel, "")
end run
EOF
