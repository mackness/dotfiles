# Oh My Zsh — sourced from ~/.zshrc

export ZSH="$HOME/.oh-my-zsh"

# Prompt comes from starship (set up at the end of ~/.zshrc), so no omz theme.
ZSH_THEME=""

plugins=(git zsh-autosuggestions zsh-syntax-highlighting)

# Skip compinit verification on startup (saves ~280ms)
ZSH_DISABLE_COMPFIX=true
DISABLE_UPDATE_PROMPT=true

# Custom completions (e.g. sesh) — must precede oh-my-zsh's compinit
fpath=(~/.zsh/completions $fpath)

source $ZSH/oh-my-zsh.sh
