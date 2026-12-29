# PATH — sourced first from ~/.zshrc, before anything that shells out.
# Entries are added lowest-priority first, so the last prepend wins.

# Keep PATH free of duplicates if this file is ever re-sourced
typeset -U path PATH

# Add a directory only if it actually exists
prepend() { [[ -d "$1" ]] && path=("$1" $path) }
append()  { [[ -d "$1" ]] && path=($path "$1") }

# Homebrew, after the system directories. A no-op where /etc/paths.d already adds it.
append "/opt/homebrew/bin"
append "/opt/homebrew/sbin"

# Personal scripts (chezmoi source: dot_local/bin)
prepend "$HOME/.local/bin"

# Homebrew Ruby, ahead of the macOS system ruby
prepend "/opt/homebrew/opt/ruby/bin"
prepend "/opt/homebrew/lib/ruby/gems/4.0.0/bin"

# Coursier (Scala toolchain)
append "$HOME/Library/Application Support/Coursier/bin"

unset -f prepend append
export PATH
