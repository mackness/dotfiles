# Worktree utils — sourced from ~/.zshrc

# Kill tmux session $1 if it exists. If we are attached to it, switch to the
# previous session first (like prefix L) so killing it doesn't detach tmux.
_worktree_kill_session() {
  tmux has-session -t "=$1" 2>/dev/null || return 0
  if [[ -n "$TMUX" && "$(tmux display-message -p '#S')" == "$1" ]]; then
    sesh last 2>/dev/null || tmux switch-client -n
  fi
  tmux kill-session -t "=$1"
}

# wt [-s] <name> [branch]
# Add a worktree at <repo>/<name> in a .bare-layout repo (~/dev/<repo>/{.bare,<name>/}).
# <branch> defaults to <name>; it is created from HEAD if it doesn't exist yet.
# If <branch> is already checked out in another worktree, that one is used.
# -s  also create and attach to a sesh session rooted at the new worktree.
wt() {
  local -a sesh
  zparseopts -D -E s=sesh

  local name=$1 branch=${2:-$1}
  if [[ -z "$name" ]]; then
    echo "usage: wt [-s] <name> [branch]" >&2
    return 1
  fi

  local common
  common=$(git rev-parse --path-format=absolute --git-common-dir) || return 1
  if [[ ${common:t} != .bare ]]; then
    echo "wt: not a .bare-layout repo ($common)" >&2
    return 1
  fi
  local dir=${common:h}/$name

  # If <branch> is already checked out in a worktree, use that one instead.
  local existing
  existing=$(git worktree list --porcelain | awk -v ref="branch refs/heads/$branch" \
    '/^worktree /{p=substr($0,10)} $0==ref{print p; exit}')
  if [[ -n "$existing" ]]; then
    echo "wt: $branch is already checked out at $existing"
    (( $#sesh )) && sesh connect "$existing"
    return 0
  fi

  if git show-ref --verify --quiet "refs/heads/$branch" ||
     git show-ref --verify --quiet "refs/remotes/origin/$branch"; then
    git worktree add "$dir" "$branch" || return 1
  else
    git worktree add "$dir" -b "$branch" || return 1
  fi

  if (( $#sesh )); then
    sesh connect "$dir"
  fi
}

# wt-pr [repo] <number>
# wt-pr <pr-url>
# Check out a pull request's branch into a worktree at <repo>/<branch> ("/" in
# the branch name becomes "-") and connect to it as a sesh session. A PR from a
# fork is checked out as a local branch named pr-<number>.
# [repo] is a directory name under ~/dev; without it the repo is inferred from
# the current directory. A PR URL (https://<host>/<owner>/<repo>/pull/<number>)
# supplies both.
wt-pr() {
  local repo_dir=$PWD pr=$1
  if (( $# == 2 )); then
    repo_dir=$HOME/dev/$1 pr=$2
  elif [[ $1 =~ '/([^/]+)/pull/([0-9]+)' ]]; then
    repo_dir=$HOME/dev/$match[1] pr=$match[2]
  fi
  if [[ -z "$pr" ]]; then
    echo "usage: wt-pr [repo] <number> | wt-pr <pr-url>" >&2
    return 1
  fi

  # Subshell so the cd doesn't leak into the calling shell.
  (
    cd "$repo_dir" || return 1
    local cross branch
    IFS=$'\t' read -r cross branch < <(gh pr view "$pr" \
      --json isCrossRepository,headRefName --jq '[.isCrossRepository, .headRefName] | @tsv')
    [[ -n "$branch" ]] || return 1
    if [[ $cross == true ]]; then
      # The head branch lives in a fork, so origin doesn't have it (or has an
      # unrelated branch of the same name). Fetch the PR ref into pr-<number>.
      branch=pr-$pr
      git fetch origin "pull/$pr/head" || return 1
      git show-ref --verify --quiet "refs/heads/$branch" || git branch "$branch" FETCH_HEAD || return 1
    else
      git fetch origin "$branch" || return 1
    fi
    wt -s "${branch//\//-}" "$branch"
  )
}

# wt-rm [-f] <name>
# Remove the worktree at <repo>/<name>, delete the branch it had checked out,
# and kill its sesh/tmux session (<repo>/<name>).
# -f  force: discard uncommitted changes and delete the branch even if unmerged.
wt-rm() {
  local -a force
  zparseopts -D -E f=force

  local name=$1
  if [[ -z "$name" ]]; then
    echo "usage: wt-rm [-f] <name>" >&2
    return 1
  fi

  local common
  common=$(git rev-parse --path-format=absolute --git-common-dir) || return 1
  if [[ ${common:t} != .bare ]]; then
    echo "wt-rm: not a .bare-layout repo ($common)" >&2
    return 1
  fi
  local root=${common:h}
  local dir=$root/$name

  # Empty if the worktree is on a detached HEAD — then there is no branch to delete.
  local branch
  branch=$(git -C "$dir" symbolic-ref --short -q HEAD 2>/dev/null)

  git -C "$root" worktree remove $force "$dir" || return 1

  local rc=0
  if [[ -n "$branch" ]]; then
    git -C "$root" branch ${force:+-D} ${force:--d} "$branch" || rc=1
  fi

  # Last, in case we are running inside the session being killed.
  # tmux replaces "." and ":" in session names with "_".
  local session=${${root:t}//[.:]/_}/${name//[.:]/_}
  _worktree_kill_session "$session"

  return $rc
}

# wt-park <name>
# Park the worktree at <repo>/<name>: keep the directory and branch, but run
# `git clean -fdx` in it (deletes untracked AND ignored files) and kill its
# sesh/tmux session (<repo>/<name>). Tracked changes are left alone.
wt-park() {
  local name=$1
  if [[ -z "$name" ]]; then
    echo "usage: wt-park <name>" >&2
    return 1
  fi

  local common
  common=$(git rev-parse --path-format=absolute --git-common-dir) || return 1
  if [[ ${common:t} != .bare ]]; then
    echo "wt-park: not a .bare-layout repo ($common)" >&2
    return 1
  fi
  local root=${common:h}
  local dir=$root/$name

  if [[ $(git -C "$dir" rev-parse --is-inside-work-tree 2>/dev/null) != true ]]; then
    echo "wt-park: not a worktree: $dir" >&2
    return 1
  fi

  git -C "$dir" clean -fdx || return 1

  # Last, in case we are running inside the session being killed.
  # tmux replaces "." and ":" in session names with "_".
  local session=${${root:t}//[.:]/_}/${name//[.:]/_}
  _worktree_kill_session "$session"
}
