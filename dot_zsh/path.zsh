# PATH — sourced first from ~/.zshrc, before anything that shells out.
# Entries are added lowest-priority first, so the last prepend wins.

# Keep PATH free of duplicates if this file is ever re-sourced
typeset -U path PATH

# Add a directory only if it actually exists
prepend() { [[ -d "$1" ]] && path=("$1" $path) }
append()  { [[ -d "$1" ]] && path=($path "$1") }

# Personal scripts (chezmoi source: dot_local/bin)
prepend "$HOME/.local/bin"

# Homebrew Ruby, ahead of the macOS system ruby
prepend "/opt/homebrew/opt/ruby/bin"
prepend "/opt/homebrew/lib/ruby/gems/4.0.0/bin"

# Node — put nvm's default version on PATH so starship can read the version
# without paying the ~900ms to source nvm.sh (nvm is lazy-loaded in ~/.zshrc)
export NVM_DIR="$HOME/.nvm"
NVM_DEFAULT=$(cat "$NVM_DIR/alias/default" 2>/dev/null)
if [[ -n "$NVM_DEFAULT" ]]; then
  # Follow named aliases to a version: default -> lts/* -> lts/jod -> v22.x.y
  repeat 3; do
    [[ -f "$NVM_DIR/alias/$NVM_DEFAULT" ]] || break
    NVM_DEFAULT=$(<"$NVM_DIR/alias/$NVM_DEFAULT")
  done
  # "node"/"stable" mean the newest installed version (the glob below, unfiltered)
  [[ "$NVM_DEFAULT" == (node|stable) ]] && NVM_DEFAULT=
  if [[ -d "$NVM_DIR/versions/node/$NVM_DEFAULT/bin" ]]; then
    prepend "$NVM_DIR/versions/node/$NVM_DEFAULT/bin"
  else
    # Partial alias (e.g. "24") -> highest matching installed version.
    # nvm dirs are named v24.x.y; (N) = no error if nothing matches, nOn = newest first
    nvm_bins=("$NVM_DIR"/versions/node/v${NVM_DEFAULT#v}*/bin(N/nOn))
    prepend "${nvm_bins[1]}"
    unset nvm_bins
  fi
fi
unset NVM_DEFAULT

# Coursier (Scala toolchain)
append "$HOME/Library/Application Support/Coursier/bin"

# Java — jenv's active version; jenv itself is lazy-loaded in ~/.zshrc
# (left unset when jenv has no global version, or it is "system")
jenv_home="$HOME/.jenv/versions/$(cat "$HOME/.jenv/version" 2>/dev/null)"
if [[ -x "$jenv_home/bin/java" ]]; then
  export JAVA_HOME="$jenv_home"
  prepend "$JAVA_HOME/bin"
fi
unset jenv_home

unset -f prepend append
export PATH
