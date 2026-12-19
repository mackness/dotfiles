# ~/Dotfiles

My personal dev environment based on [Neovim](https://neovim.io/), [Rex](https://www.superlogical.com/rex), [Tmux](https://github.com/tmux/tmux), [Sesh](https://github.com/joshmedeski/sesh),
[Claude Code](https://claude.com/claude-code) all managed with [Chezmoi](https://www.chezmoi.io/).

<img alt="terminal" src=".github/screenshot.png" />

# Requirements

- macOS
- Homebrew (the install script will install Homebrew)
- Zsh (the install script will install Zsh via Homebrew)

# Install

Install Chezmoi and apply the dotfiles on a fresh machine

```sh
sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply mackness
```

The first run asks a few setup questions, then installs:

| What                     | Installed with            | Purpose                                                                             |
| ------------------------ | ------------------------- | ----------------------------------------------------------------------------------- |
| Neovim                   | Homebrew                  | Editor; pinned so `brew upgrade` doesn't replace it mid-session                     |
| Tmux, Tmuxinator, Sesh   | Homebrew                  | Terminal multiplexer and session managers                                           |
| fzf, bat, ripgrep, tree  | Homebrew                  | Search and file viewing                                                             |
| zoxide, direnv           | Homebrew                  | Directory jumping and per-directory environment variables                           |
| Starship                 | Homebrew                  | Shell prompt                                                                        |
| GitHub CLI, Lazygit      | Homebrew                  | GitHub from the command line and a terminal UI for Git                              |
| tree-sitter CLI          | Homebrew                  | Needed by nvim-treesitter                                                           |
| StyLua, luacheck         | Homebrew                  | Format and lint the Lua in this repo                                                |
| mise                     | Homebrew                  | Tool version manager; versions are listed in `~/.config/mise/config.toml`           |
| Node (LTS)               | mise                      | JavaScript runtime                                                                  |
| Python 3.14              | mise                      | Python runtime                                                                      |
| Amazon Corretto 21       | mise                      | Default JDK, used for projects                                                      |
| Amazon Corretto 25       | mise                      | JDK that runs the Java language server                                              |
| Rust (stable)            | mise, through rustup      | Rust toolchain                                                                      |
| Coursier                 | Homebrew, then `cs setup` | Scala toolchain                                                                     |
| Rex                      | Homebrew cask             | Terminal                                                                            |
| JetBrains Mono Nerd Font | Homebrew cask             | Terminal font                                                                       |
| Oh My Zsh                | Its install script        | Zsh framework, with the `zsh-autosuggestions` and `zsh-syntax-highlighting` plugins |
| TPM and tmux plugins     | `git clone`, then TPM     | Tmux plugin manager and the plugins in `.tmux.conf`                                 |

# Usage

The source files live in `~/.local/share/chezmoi`. Edit them there, then apply
the changes on the local machine

```sh
chezmoi apply
```

A pre-commit hook refuses a commit while the Lua config (Neovim and Rex) is
unformatted or fails the linter. Format it and see what the linter reports with

```sh
.scripts/lua-format
.scripts/lua-lint
```

Commit and push changes to the remote repo:

```sh
chezmoi git add .
chezmoi git -- commit -m "example commit message"
chezmoi git push
```

Other machines can now pull and apply the changes by running

```sh
chezmoi update
```
