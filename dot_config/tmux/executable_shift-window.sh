#!/bin/sh
# Shift the current tmux window left or right by one position, with the focus
# following the window (the window you were on stays active in its new slot).
# Wraps around: shifting the first window left moves it to the end, and shifting
# the last window right moves it to the front.
#
# Usage: shift-window.sh left|right
#
# Notes:
#   - swap-window swaps contents but never moves focus, so we re-select by id.
#   - We track the window by its stable id (#{window_id}), not its index, since
#     the index changes as it moves.
#   - renumber-windows does NOT fire on move-window (only on close), so at an
#     edge we move past the end/front and then `move-window -r` to close the gap.

set -eu

dir=${1:?usage: shift-window.sh left|right}

id=$(tmux display-message -p '#{window_id}')
cur=$(tmux display-message -p '#{window_index}')
first=$(tmux list-windows -F '#{window_index}' | head -n1)
last=$(tmux list-windows -F '#{window_index}' | tail -n1)

case "$dir" in
  left)
    if [ "$cur" -eq "$first" ]; then
      tmux move-window -s "$id" -t 99999
      tmux move-window -r
    else
      tmux swap-window -s "$id" -t "$((cur - 1))"
    fi
    ;;
  right)
    if [ "$cur" -eq "$last" ]; then
      tmux move-window -s "$id" -t 0
      tmux move-window -r
    else
      tmux swap-window -s "$id" -t "$((cur + 1))"
    fi
    ;;
  *)
    echo "shift-window.sh: unknown direction '$dir' (use left|right)" >&2
    exit 1
    ;;
esac

tmux select-window -t "$id"
