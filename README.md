# ~/Dotfiles

My personal dev environment based on [Neovim](https://neovim.io/), [Tmux](https://github.com/tmux/tmux), [Sesh](https://github.com/joshmedeski/sesh),
[Claude Code](https://claude.com/claude-code) all managed with [Chezmoi](https://www.chezmoi.io/).

<img alt="terminal" src="https://github.com/user-attachments/assets/6c50de21-3661-4b45-a624-834979103bf7" />

# Requirements

* MacOS
* Homebrew (Install script requires Homebrew)

# Usage

Install Chezmoi and apply dotfiles on a fresh machine run
```sh
sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply mackness
```

After making edits to files apply the changes on the local machine
```sh
chezmoi apply
```

Commit and push changes to the remote repo
```sh
chezmoi git add .
chezmoi git -- commit -m "example commit message"
chezmoi git push
```

Other machines can now pull and apply the changes by running
```sh
chezmoi apply
```
