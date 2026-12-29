# Put Homebrew and what it installed on PATH. On a fresh machine the shell
# that runs `chezmoi apply` doesn't have it yet. Shared by the scripts that
# call brew, mise or tmux.
for brew_bin in /opt/homebrew/bin/brew /usr/local/bin/brew; do
  if [[ -x "$brew_bin" ]]; then
    eval "$("$brew_bin" shellenv)"
    break
  fi
done
