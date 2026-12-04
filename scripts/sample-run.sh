#!/bin/sh
# Runs the current code on a sample Board, never the real one: bundles, quits every
# MacKanban (failing if one won't quit, so no test runs on an old build), installs,
# writes the sample store if asked or missing, and starts MacKanban on it with its
# stderr in <store folder>/stderr.log. NSLog text shows there in full; `log show`
# prints it as <private>.
# Usage: scripts/sample-run.sh [--no-build] [--fresh] [--blocked] <store.sqlite>
#   --no-build  install and start what build/ already holds
#   --fresh     rewrite the store (SampleBoard --replace); a missing store is always written
#   --blocked   with a written store: fill it until creating is blocked
# Afterwards the real Board stays quit: `open ~/Applications/MacKanban.app` starts it.
set -e
build=1 fresh=0 blocked=""
while [ $# -gt 1 ]; do
  case $1 in
    --no-build) build=0 ;;
    --fresh) fresh=1 ;;
    --blocked) blocked=--blocked ;;
    *) echo "sample-run.sh: unknown option $1" >&2; exit 2 ;;
  esac
  shift
done
store=${1:?usage: scripts/sample-run.sh [--no-build] [--fresh] [--blocked] <store.sqlite>}
case $store in /*) ;; *) store="$PWD/$store" ;; esac
cd "$(dirname "$0")/.."

[ "$build" = 1 ] && scripts/bundle.sh

# Every instance, the real Board and earlier sample runs alike.
if pkill -x MacKanban; then
  tries=0
  while pgrep -x MacKanban >/dev/null; do
    tries=$((tries + 1))
    if [ "$tries" -gt 100 ]; then
      echo "MacKanban hasn't quit after 10 seconds (an alert or sheet open?). Quit it, then run this again." >&2
      exit 1
    fi
    sleep 0.1
  done
fi
scripts/install.sh --no-start

mkdir -p "$(dirname "$store")"
if [ "$fresh" = 1 ]; then
  swift run SampleBoard --replace $blocked "$store" | tail -1
elif [ ! -e "$store" ]; then
  swift run SampleBoard $blocked "$store" | tail -1
fi

log="$(dirname "$store")/stderr.log"
: > "$log"
# Retried as in install.sh: right after a quit, `open` can fail with error -600.
tries=0
until open -n --stderr "$log" --env MACKANBAN_STORE="$store" ~/Applications/MacKanban.app 2>/dev/null; do
  tries=$((tries + 1))
  if [ "$tries" -ge 10 ]; then
    echo "MacKanban didn't start on $store after 5 seconds." >&2
    exit 1
  fi
  sleep 0.5
done
tries=0
until pgrep -x MacKanban >/dev/null; do
  tries=$((tries + 1))
  if [ "$tries" -ge 50 ]; then
    echo "MacKanban isn't running 5 seconds after opening it on $store." >&2
    exit 1
  fi
  sleep 0.1
done
echo "Running on $store; stderr in $log"
