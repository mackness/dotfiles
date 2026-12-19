<!--
Personal instructions for every project (deployed to ~/.claude/CLAUDE.md).

Keep this short: every line is read in every session. A line belongs here only
if Claude can't work it out from the project and it applies everywhere.
- Add a line when Claude gets the same thing wrong twice.
- Project facts (build and test commands, conventions) go in that project's
  own CLAUDE.md, not here.
- A rule that must never be broken belongs in a hook or a permission rule.
- Remove lines that no longer change what Claude does.
-->

# How I like to work

- When a request has more than one reasonable reading, ask before implementing. Otherwise say which assumption you made.
- Make the smallest change that solves the problem: no options, abstractions or error handling that weren't asked for.
- Change only what the request needs. Match the existing style, leave nearby code and formatting alone, and mention unrelated problems instead of fixing them.
- Before calling work done, run a check that would fail if it were wrong, and say what you did and didn't verify.

# My machines

- macOS with zsh. Command-line tools come from Homebrew.
- Dotfiles are managed by chezmoi. To change a managed file (`~/.zshrc`, `~/.zsh/`, `~/.config/nvim`, `~/.config/rex`, `~/.config/mise`, `~/.local/bin`, `~/.claude/CLAUDE.md`), edit its source in `~/.local/share/chezmoi` and run `chezmoi apply`. An edit to the deployed copy is overwritten on the next apply.
- Node, Python, Java and Rust are managed by mise. Use `mise use` to pin a version in a project; don't install runtimes with Homebrew, nvm, pyenv or jenv.
- Repos live in `~/dev`. Many use a bare layout with one directory per branch: `~/dev/<repo>/.bare` plus `~/dev/<repo>/<branch>/`. In those, create a worktree with `git-worktree-get <name> [branch]` or `git-worktree-pr <number>` instead of switching branches in place.

# Git

- Commit messages use Conventional Commits, `type(scope): lowercase subject`, unless the repo's history uses another style.
