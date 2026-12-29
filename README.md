# dotfiles

My Mac setup for writing software: zsh without Oh My Zsh, a Vim config with no plugins, and sensible defaults for git, VS Code and Claude Code.

## Quick start

You need a Mac with [Homebrew](https://brew.sh). Download or clone this repo, open a terminal in its folder, and read the script before you run it:

```bash
less terminal-setup.sh
```

```bash
bash terminal-setup.sh
```

It lists its changes and asks before making them. Then open a new terminal tab.

The script sets up the shell, prompt and git. It adds one line to your `.zshrc`, keeps any Starship config or git settings you already have, and copies the files it edits to `~/.dotfiles-backup-<date>` first. Everything else in this repo is optional and copied by hand.

## What's here

| File | Where it goes | What it does |
|---|---|---|
| `terminal-setup.sh` | Run it | Installs the tools below and sets up the shell, prompt and git |
| `macos.sh` | Run it | Faster key repeat, no curly quotes, hidden files shown in Finder, and more |
| `Brewfile` | Run `brew bundle` | Installs the same tools, plus Claude Code |
| `zshrc` | `~/.zshrc` | My full shell config, if you'd rather not use the script |
| `starship.toml` | `~/.config/starship.toml` | Prompt with git status, slow command times and the active AWS profile |
| `vimrc` | `~/.vimrc` | Vim with fuzzy search, completion, formatting and builds |
| `editorconfig` | `~/.editorconfig` | Default indentation for projects without their own |
| `fd-ignore` | `~/.config/fd/ignore` | Keeps `node_modules`, `.build` and similar out of file searches |
| `ssh-config.example` | `~/.ssh/config` | Example with keys kept in the Mac keychain |
| `vscode-settings.json` | VS Code user settings | Indentation, autosave and search exclusions |
| `CLAUDE.md` | `~/.claude/CLAUDE.md` | My standing instructions for Claude Code |

The script installs [starship](https://starship.rs), [fzf](https://github.com/junegunn/fzf), [zoxide](https://github.com/ajeetdsouza/zoxide), [eza](https://github.com/eza-community/eza), [bat](https://github.com/sharkdp/bat), [fd](https://github.com/sharkdp/fd), [ripgrep](https://github.com/BurntSushi/ripgrep), [delta](https://github.com/dandavison/delta), [zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions) and [zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting).

## Copying the other files

Copy only the ones you want. `cp -i` asks before replacing a file you already have.

```bash
cp -i vimrc ~/.vimrc
```

```bash
cp -i editorconfig ~/.editorconfig
```

```bash
mkdir -p ~/.config/fd && cp -i fd-ignore ~/.config/fd/ignore
```

```bash
mkdir -p ~/.claude && cp -i CLAUDE.md ~/.claude/CLAUDE.md
```

- **`zshrc`:** use this or `terminal-setup.sh`, not both. It expects Homebrew in `/opt/homebrew`, so on an Intel Mac change the `BREW=` line to `/usr/local`. Homebrew also needs to be on your `PATH`, which its installer explains how to do.
- **VS Code and SSH:** copy across the lines you want instead of replacing your whole file please.
- **`CLAUDE.md`:** these are my preferences, such as not installing Neovim. Edit them to match yours.

## Shortcuts

### Terminal

| Keys or command | What it does |
|---|---|
| Up / Down | Search history for what you've already typed |
| Ctrl-R / Ctrl-T | Fuzzy search history / files |
| Right arrow | Accept the grey suggestion |
| `z name` | Jump to a folder you've visited before |
| `ll`, `la`, `lt` | List files, include hidden ones, or show a tree |
| `gs`, `gd`, `gl` | Git status, diff and log |
| `awsoff` | Turn off the active AWS profile in this tab |

### Vim

Press Space then `?` for the full list.

| Keys | What it does |
|---|---|
| Space `f` | Find a file by name |
| Space `/` | Search text in the project |
| Space `*` | List every use of the word under the cursor |
| Space `e` | Show or hide the file tree |
| Space `=` | Format the file (Swift and JSON) |
| Space `m` | Save all files, build, and list any errors |
| Space `gb` / `gd` | Who last changed this line / compare with the last commit |
| `gcc` | Comment or uncomment a line |

The Vim config needs a recent Vim 9.1, like the one that comes with macOS 27, and the tools from `terminal-setup.sh` for searching.

## Mac preferences

`macos.sh` shows its changes and asks first. Delete any line you don't want before running it.

```bash
bash macos.sh
```

`bash macos.sh undo` resets those settings to the macOS defaults. It doesn't remember what you had before, so note down anything you've customised.

## Keeping private things private

`zshrc` loads `~/.zshrc.local` if it exists. Keep account IDs, work aliases and anything else you wouldn't publish in there, for example:

```bash
alias myawsalias='export AWS_PROFILE=your-chosen-profile'
```

If you used `terminal-setup.sh`, your own `.zshrc` isn't replaced, so add this line to it to get the same behaviour:

```bash
[[ -r ~/.zshrc.local ]] && source ~/.zshrc.local
```

No AWS profile is turned on by default, and the prompt shows the active one in red. That includes the full profile name, so check it before sharing a screenshot.

## Undoing the setup

1. Delete the line ending in `# terminal-setup` from your `.zshrc`.
2. Restore `.gitconfig` from `~/.dotfiles-backup-<date>`. If you had no `.gitconfig` before, remove the settings you don't want from the new one.
3. Delete `~/.config/terminal-setup`, and `~/.config/starship.toml` if the script created it.

The Homebrew tools stay installed until you remove them with `brew uninstall`.

