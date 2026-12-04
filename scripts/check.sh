#!/bin/sh
# Everything a push must pass: no leftovers in the code, a build without
# warnings, and the test suite. Run by the pre-push hook; run it by hand too.
# - Leftovers: temporary markers (a `TEMP` hook, a `TEST <date>` experiment)
#   and British spellings (comments and texts use American English).
# - The warning-free build uses its own build folder, so the normal one keeps
#   its cache.
set -e
cd "$(dirname "$0")/.."

leftovers='\bTEMP\b|\bTEST 20[0-9]{2}-|colour|behaviour|honour|favour|neighbour|centr(e|ed|es|ing)\b|licence|organis|recognis|initialis|labell|cancell|travell|modell|\bgrey\b|catalogue'
if grep -rnE "$leftovers" Sources Tests scripts --exclude=check.sh; then
    echo "check.sh: remove the temporary markers or use American spelling in the lines above." >&2
    exit 1
fi

swift build --scratch-path .build/check -Xswiftc -warnings-as-errors
scripts/test.sh
