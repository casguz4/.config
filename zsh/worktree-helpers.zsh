# ── Claude Code worktree helpers ─────────────────────────────────────────────
# Usage: cw <branch-name>
# Creates a git worktree + tmux session and launches Claude Code in it
cw() {
  local branch="$1"
  local repo_root
  repo_root=$(git rev-parse --show-toplevel 2>/dev/null) || {
    echo "Not in a git repo"
    return 1
  }
  local repo_name
  repo_name=$(basename "$repo_root")
  local dir_slug="${branch//\//-}"
  local worktree_path="${repo_root}/../${repo_name}-${dir_slug}"
  local session_name="${repo_name}-${dir_slug}"

  if git worktree list | rg -q "$worktree_path"; then
    echo "Worktree already exists at $worktree_path"
  else
    git worktree add -b "$branch" "$worktree_path" 2>/dev/null ||
      git worktree add "$worktree_path" "$branch"
  fi

  # Share .claude/ (settings, memory, jobs) between the main checkout and the
  # worktree so both Claude and non-Claude sessions see the same state.
  if [[ -d "${repo_root}/.claude" && ! -e "${worktree_path}/.claude" ]]; then
    ln -s "${repo_root}/.claude" "${worktree_path}/.claude"
  fi

  if tmux has-session -t "$session_name" 2>/dev/null; then
    tmux attach -t "$session_name"
  else
    tmux new-session -d -s "$session_name" -c "$worktree_path"
    tmux send-keys -t "$session_name" "claude" Enter
    tmux attach -t "$session_name"
  fi
}

# List all active Claude worktree sessions
cwls() {
  tmux ls 2>/dev/null | rg -v "^$" || echo "No tmux sessions"
}

# List git worktrees for the current repo
cwl() {
  git rev-parse --show-toplevel >/dev/null 2>&1 || {
    echo "Not in a git repo"
    return 1
  }
  git worktree list
}

# Remove a worktree and kill its session
cwrm() {
  local branch="$1"
  local repo_root
  repo_root=$(git rev-parse --show-toplevel 2>/dev/null) || {
    echo "Not in a git repo"
    return 1
  }
  local repo_name
  repo_name=$(basename "$repo_root")
  local dir_slug="${branch//\//-}"
  local worktree_path="${repo_root}/../${repo_name}-${dir_slug}"
  local session_name="${repo_name}-${dir_slug}"

  tmux kill-session -t "$session_name" 2>/dev/null && echo "Killed session: $session_name"
  git worktree remove "$worktree_path" && echo "Removed worktree: $worktree_path"
}
