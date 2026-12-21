#!/usr/bin/env bash

# Directories to search for projects
# Override with SESSIONIZER_SEARCH_DIRS (space-separated, absolute paths)
if [[ -n $SESSIONIZER_SEARCH_DIRS ]]; then
    read -ra search_dirs <<< "$SESSIONIZER_SEARCH_DIRS"
else
    search_dirs=(~/dev/work ~/dev/personal)
fi

if [[ $# -eq 1 ]]; then
    selected=$1
else
    selected=$(find "${search_dirs[@]}" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | fzf)
fi

if [[ -z $selected ]]; then
    exit 0
fi

selected_name=$(basename "$selected" | tr . _)
tmux_running=$(pgrep tmux)

if [[ -z $TMUX ]] && [[ -z $tmux_running ]]; then
    tmux new-session -s "$selected_name" -c "$selected"
    exit 0
fi

if ! tmux has-session -t="$selected_name" 2>/dev/null; then
    tmux new-session -ds "$selected_name" -c "$selected"
fi

if [[ -z $TMUX ]]; then
    tmux attach-session -t "$selected_name"
else
    tmux switch-client -t "$selected_name"
fi
