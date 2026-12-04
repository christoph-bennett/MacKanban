#!/bin/bash
# Prints, in one line, what has keyboard focus and how many sheets the front window
# has, so each step of a keyboard check can be confirmed before the next keystroke:
#   role | title | description | value | sheets: N
# Usage: scripts/ax-focus.sh [process=MacKanban]
set -euo pipefail
process=${1:-MacKanban}

osascript - "$process" <<'EOF'
on txt(v)
    try
        if v is missing value then return ""
        return v as text
    on error
        return ""
    end try
end txt

on run argv
    tell application "System Events" to tell process (item 1 of argv)
        set f to value of attribute "AXFocusedUIElement"
        set sheetCount to 0
        try
            set sheetCount to count of sheets of window 1
        end try
        return my txt(role of f) & " | " & my txt(title of f) & " | " & my txt(description of f) & " | " & my txt(value of f) & " | sheets: " & sheetCount
    end tell
end run
EOF
