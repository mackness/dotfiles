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
| Nushell                  | Homebrew                  | Shell with structured data; run it with `nu`                                        |
| GitHub CLI, Lazygit      | Homebrew                  | GitHub from the command line and a terminal UI for Git                              |
| tree-sitter CLI          | Homebrew                  | Needed by nvim-treesitter                                                           |
| luacheck                 | Homebrew                  | Lints the Lua in this repo                                                          |
| ImageMagick              | Homebrew                  | Converts images for inline display in Neovim                                        |
| xcode-build-server       | Homebrew                  | Lets the Swift language server understand Xcode projects                            |
| chezmoi                  | Homebrew                  | Dotfile manager; puts `chezmoi` on the PATH after the first run                     |
| mise                     | Homebrew                  | Tool version manager; versions are listed in `~/.config/mise/config.toml`           |
| Node (LTS)               | mise                      | JavaScript runtime                                                                  |
| Python 3.14              | mise                      | Python runtime                                                                      |
| Amazon Corretto 21       | mise                      | Default JDK, used for projects                                                      |
| Amazon Corretto 25       | mise                      | JDK that runs the Java language server                                              |
| Rust (stable)            | mise, through rustup      | Rust toolchain, with rust-analyzer                                                  |
| Zig, ZLS                 | mise                      | Zig toolchain and its language server                                               |
| uv                       | mise                      | Python package manager; runs the Python debugger in Neovim                          |
| StyLua                   | mise                      | Formats Lua, in this repo and in Neovim                                             |
| Ruff                     | mise                      | Python linter and formatter                                                         |
| Mermaid CLI              | mise, through npm         | Renders diagrams inline in Neovim                                                   |
| Pi, OpenSpec             | mise, through npm         | Coding agent and spec-driven development CLI                                        |
| Coursier                 | Homebrew, then `cs setup` | Scala toolchain                                                                     |
| Claude Code              | Homebrew cask             | Coding agent                                                                        |
| Rex                      | Homebrew cask             | Terminal                                                                            |
| Raycast                  | Homebrew cask             | Launcher                                                                            |
| 1Password                | Homebrew cask             | Password manager                                                                    |
| Google Chrome            | Homebrew cask             | Browser                                                                             |
| Tailscale                | Homebrew cask             | Mesh VPN                                                                            |
| JetBrains Mono Nerd Font | Homebrew cask             | Terminal font                                                                       |
| MonoLisa                 | Private repo, with `gh`   | Paid font; installed on the first apply after `gh auth login`                       |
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
