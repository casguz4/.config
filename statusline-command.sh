#!/usr/bin/env bash
# Claude Code status line - based on oh-my-posh Dracula theme

input=$(cat)

cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // empty')
model=$(echo "$input" | jq -r '.model.display_name // empty')
used_pct=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
used_tokens=$(echo "$input" | jq -r '.context_window.total_input_tokens // empty')
window_size=$(echo "$input" | jq -r '.context_window.context_window_size // empty')
cache_read=$(echo "$input" | jq -r '.context_window.current_usage.cache_read_input_tokens // empty')
cache_write=$(echo "$input" | jq -r '.context_window.current_usage.cache_creation_input_tokens // empty')

# Path segment (purple #bd93f9 -> dimmed in status line)
folder=$(basename "$cwd")
[ -z "$folder" ] && folder="/"

# Git segment (orange #ffb86c)
git_part=""
if git -C "$cwd" --no-optional-locks rev-parse --git-dir > /dev/null 2>&1; then
  branch=$(git -C "$cwd" --no-optional-locks symbolic-ref --short HEAD 2>/dev/null || git -C "$cwd" --no-optional-locks rev-parse --short HEAD 2>/dev/null)

  if [ -n "$branch" ]; then
    git_part=" $branch"

    # Ahead/behind remote
    upstream=$(git -C "$cwd" --no-optional-locks rev-parse --abbrev-ref "@{u}" 2>/dev/null)
    if [ -n "$upstream" ]; then
      ahead=$(git -C "$cwd" --no-optional-locks rev-list --count "@{u}..HEAD" 2>/dev/null)
      behind=$(git -C "$cwd" --no-optional-locks rev-list --count "HEAD..@{u}" 2>/dev/null)
      [ "${ahead:-0}" -gt 0 ] 2>/dev/null && git_part="$git_part ↑${ahead}"
      [ "${behind:-0}" -gt 0 ] 2>/dev/null && git_part="$git_part ↓${behind}"
    fi

    # Parse git status porcelain
    status_output=$(git -C "$cwd" --no-optional-locks status --porcelain 2>/dev/null)

    staged=0
    modified=0
    deleted=0
    untracked=0
    conflicted=0

    while IFS= read -r line; do
      [ -z "$line" ] && continue
      x="${line:0:1}"  # index (staged)
      y="${line:1:1}"  # worktree (unstaged)

      # Staged changes (index column non-space and non-?)
      case "$x" in
        A|M|R|C|T) staged=$((staged + 1)) ;;
        D) staged=$((staged + 1)) ;;
        U) conflicted=$((conflicted + 1)) ;;
      esac

      # Unstaged worktree changes
      case "$y" in
        M|T) modified=$((modified + 1)) ;;
        D) deleted=$((deleted + 1)) ;;
        U) conflicted=$((conflicted + 1)) ;;
        \?) untracked=$((untracked + 1)) ;;
      esac
    done <<< "$status_output"

    icons=""
    [ "$staged" -gt 0 ]     && icons="$icons ✓${staged}"      # checkmark = staged
    [ "$modified" -gt 0 ]   && icons="$icons ✎${modified}"    # pencil = modified
    [ "$deleted" -gt 0 ]    && icons="$icons ✖${deleted}"     # x = deleted
    [ "$untracked" -gt 0 ]  && icons="$icons ❓${untracked}"   # ? = untracked
    [ "$conflicted" -gt 0 ] && icons="$icons ⚠${conflicted}"  # warning = conflict

    # Stash count
    stash_count=$(git -C "$cwd" --no-optional-locks stash list 2>/dev/null | wc -l | tr -d ' ')
    [ "${stash_count:-0}" -gt 0 ] 2>/dev/null && icons="$icons 📦${stash_count}"

    [ -n "$icons" ] && git_part="$git_part$icons"
    git_part="($git_part )"
  fi
fi

# Time segment (pink #ff79c6)
time_part=$(date +%H:%M)

# Context usage - descriptive breakdown
ctx_part=""
if [ -n "$used_pct" ] && [ -n "$used_tokens" ] && [ -n "$window_size" ]; then
  used_k=$(awk "BEGIN { printf \"%.0f\", $used_tokens / 1000 }")
  total_k=$(awk "BEGIN { printf \"%.0f\", $window_size / 1000 }")
  pct_fmt=$(printf '%.0f' "$used_pct")

  ctx_part=" ctx:${used_k}k/${total_k}k (${pct_fmt}%)"

  # Cache details when available
  if [ -n "$cache_read" ] && [ "$cache_read" -gt 0 ] 2>/dev/null; then
    cache_read_k=$(awk "BEGIN { printf \"%.0f\", $cache_read / 1000 }")
    ctx_part="$ctx_part ↺${cache_read_k}k"   # recycled symbol = cache read
  fi
  if [ -n "$cache_write" ] && [ "$cache_write" -gt 0 ] 2>/dev/null; then
    cache_write_k=$(awk "BEGIN { printf \"%.0f\", $cache_write / 1000 }")
    ctx_part="$ctx_part ⯬${cache_write_k}k"  # arrow into box = cache write
  fi
elif [ -n "$used_pct" ]; then
  ctx_part=" ctx:$(printf '%.0f' "$used_pct")%"
fi

# Model segment
model_part=""
if [ -n "$model" ]; then
  model_part=" $model"
fi

printf "\033[38;2;245;194;231m %s \033[0m" "$folder"
if [ -n "$git_part" ]; then
  printf "\033[38;2;180;190;254m%s \033[0m" "$git_part"
fi
printf "\033[38;2;249;226;175m ♥ %s\033[0m" "$time_part"
if [ -n "$model_part" ]; then
  printf "\033[38;2;148;226;213m%s\033[0m" "$model_part"
fi
if [ -n "$ctx_part" ]; then
  printf "\033[38;2;147;153;178m%s\033[0m" "$ctx_part"
fi
