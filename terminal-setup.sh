#!/bin/bash
#
# terminal-setup.sh: a nicer default terminal for macOS (zsh + Homebrew) with no Oh-My-Zsh.
#
# Usage:
#   bash terminal-setup.sh        show what will change, then ask
#   bash terminal-setup.sh -y     don't ask
#
# What it does:
#   - installs any of these that are missing: starship fzf zoxide eza bat fd
#     ripgrep git-delta zsh-autosuggestions zsh-syntax-highlighting
#   - writes ~/.config/terminal-setup/init.zsh and loads it from your .zshrc
#   - writes ~/.config/starship.toml, unless you already have one
#   - adds git settings, skipping any you have already set
#   - ignores .DS_Store in every git repo
#
# Files it edits are first copied to ~/.dotfiles-backup-<date>. It is safe to
# run again, but that replaces init.zsh, so keep your own settings in .zshrc.
#
# To undo: delete the "terminal-setup" line from your .zshrc and restore
# .gitconfig from the backup folder. Delete ~/.config/starship.toml and
# ~/.config/terminal-setup if you no longer want them.

set -euo pipefail

TOOLS=(starship fzf zoxide eza bat fd ripgrep git-delta
       zsh-autosuggestions zsh-syntax-highlighting)

ZSHRC="${ZDOTDIR:-$HOME}/.zshrc"
INIT="$HOME/.config/terminal-setup/init.zsh"
STARSHIP="$HOME/.config/starship.toml"
BACKUP="$HOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"

say() { printf '%s\n' "$*"; }
die() { printf 'Error: %s\n' "$*" >&2; exit 1; }

# --- Checks ------------------------------------------------------------------
ASSUME_YES=no
case "${1:-}" in
  '') ;;
  -y|--yes) ASSUME_YES=yes ;;
  -h|--help) say "Usage: bash terminal-setup.sh [-y]"; exit 0 ;;
  *) die "unknown option: $1 (try --help)" ;;
esac

[ "$(uname -s)" = Darwin ] || die "this script is for macOS."
[ "$(id -u)" -ne 0 ] || die "run this as your normal user, not with sudo."

BREW="$(command -v brew || true)"
for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
  if [ -z "$BREW" ] && [ -x "$b" ]; then BREW="$b"; fi
done
[ -n "$BREW" ] || die "Homebrew is required. Install it from https://brew.sh and run this again."
git --version >/dev/null 2>&1 || die "git is required. Run: xcode-select --install"

MISSING=()
for tool in "${TOOLS[@]}"; do
  "$BREW" list --formula "$tool" >/dev/null 2>&1 || MISSING+=("$tool")
done

# --- Confirm -----------------------------------------------------------------
say "This will:"
if [ "${#MISSING[@]}" -gt 0 ]; then
  say "  - install with Homebrew: ${MISSING[*]}"
fi
say "  - write $INIT"
say "  - load it from $ZSHRC"
[ -e "$STARSHIP" ] || say "  - write $STARSHIP"
say "  - add git settings you haven't already set"
say "  - add .DS_Store to your global git ignore file"
if [ "$ASSUME_YES" = no ]; then
  [ -t 0 ] || die "can't ask for confirmation here. Run again with -y."
  read -r -p "Continue? [y/N] " answer
  case "$answer" in [yY]|[yY][eE][sS]) ;; *) say "Nothing changed."; exit 0 ;; esac
fi

# --- Install -----------------------------------------------------------------
if [ "${#MISSING[@]}" -gt 0 ]; then
  "$BREW" install "${MISSING[@]}"
fi

# --- Back up -----------------------------------------------------------------
GIT_DIR_XDG="${XDG_CONFIG_HOME:-$HOME/.config}/git"
IGNORE="$(git config --global --type=path --get core.excludesFile || true)"
IGNORE="${IGNORE:-$GIT_DIR_XDG/ignore}"

for f in "$ZSHRC" "$INIT" "$HOME/.gitconfig" "$GIT_DIR_XDG/config" "$IGNORE"; do
  if [ -f "$f" ]; then
    dest="$BACKUP/${f#"$HOME"/}"
    mkdir -p "$(dirname "$dest")"
    cp -pL "$f" "$dest"
  fi
done

# --- zsh ---------------------------------------------------------------------
mkdir -p "$(dirname "$INIT")"
cat > "$INIT" <<'EOF'
# Written by terminal-setup.sh. Running the script again replaces this file,
# so put your own settings in .zshrc.

# Find Homebrew if .zprofile hasn't already.
for _brew in /opt/homebrew/bin/brew /usr/local/bin/brew; do
  [[ -z $HOMEBREW_PREFIX && -x $_brew ]] && eval "$($_brew shellenv)"
done
unset _brew

# --- History -----------------------------------------------------------------
: ${HISTFILE:=$HOME/.zsh_history}
HISTSIZE=100000
SAVEHIST=100000
setopt SHARE_HISTORY          # share history between open tabs
setopt EXTENDED_HISTORY       # record when each command ran
setopt HIST_IGNORE_ALL_DUPS   # keep only the latest copy of a repeated command
setopt HIST_IGNORE_SPACE      # don't save commands that start with a space
setopt HIST_REDUCE_BLANKS
setopt HIST_VERIFY            # show an expanded !command before running it

# --- Navigation --------------------------------------------------------------
setopt AUTO_CD                # type a folder name to enter it
setopt AUTO_PUSHD PUSHD_IGNORE_DUPS PUSHD_SILENT PUSHD_MINUS  # cd -<Tab> lists recent folders
setopt INTERACTIVE_COMMENTS   # allow pasted commands that contain # comments

# --- Completion --------------------------------------------------------------
typeset -U path fpath
fpath=($HOMEBREW_PREFIX/share/zsh/site-functions $fpath)
autoload -Uz compinit && compinit -i
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list '' 'm:{a-zA-Z}={A-Za-z}'  # exact case first, then any case
zstyle ':completion:*' list-colors ''
zstyle ':completion:*:descriptions' format '%F{yellow}%d%f'
zstyle ':completion:*' group-name ''

# --- Keys --------------------------------------------------------------------
bindkey -e                    # for vi keys, change to: bindkey -v
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search    # Up/Down search for what you've typed
bindkey '^[OA' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search
bindkey '^[OB' down-line-or-beginning-search

# --- Aliases -----------------------------------------------------------------
alias ..='cd ..'
alias ...='cd ../..'
alias ll='eza -l --git --group-directories-first'
alias la='eza -la --git --group-directories-first'
alias lt='eza --tree --level=2 --group-directories-first'
alias gs='git status -sb'
alias gd='git diff'
alias gl='git log --oneline --graph --decorate -20'

# AWS: the prompt shows the active profile in red. Rather than exporting a
# powerful profile in every tab, add an alias like this to your .zshrc:
#   alias awsadmin='export AWS_PROFILE=your-admin-profile'
alias awsoff='unset AWS_PROFILE'

# --- Tools -------------------------------------------------------------------
if (( $+commands[fzf] )); then
  if (( $+commands[fd] )); then
    export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
    export FZF_CTRL_T_COMMAND=$FZF_DEFAULT_COMMAND
  fi
  export FZF_DEFAULT_OPTS='--height=40% --layout=reverse --border'
  source <(fzf --zsh)         # Ctrl-R: history, Ctrl-T: files
fi
(( $+commands[zoxide] ))   && eval "$(zoxide init zsh)"     # z <part of folder name>
(( $+commands[starship] )) && eval "$(starship init zsh)"   # prompt

# Keep these last, in this order.
for _plugin in zsh-autosuggestions zsh-syntax-highlighting; do
  _plugin=$HOMEBREW_PREFIX/share/$_plugin/$_plugin.zsh
  [[ -r $_plugin ]] && source $_plugin
done
unset _plugin
EOF

if ! grep -qs 'terminal-setup/init.zsh' "$ZSHRC"; then
  # shellcheck disable=SC2016  # $HOME should be expanded by zsh, not here
  printf '\n%s\n' 'source "$HOME/.config/terminal-setup/init.zsh"  # terminal-setup' >> "$ZSHRC"
fi

# --- Prompt ------------------------------------------------------------------
if [ -e "$STARSHIP" ]; then
  say "Kept your existing $STARSHIP"
else
  cat > "$STARSHIP" <<'EOF'
"$schema" = 'https://starship.rs/config-schema.json'

# Plain symbols only, so no special font is needed.
format = '$directory$git_branch$git_state$git_status$aws$cmd_duration$line_break$character'

[directory]
truncation_length = 4
truncate_to_repo = true
style = 'bold cyan'

[git_branch]
symbol = ''
format = '[$branch]($style) '
style = 'purple'

[git_status]
format = '([$all_status$ahead_behind]($style) )'
style = 'yellow'
ahead = '↑${count}'
behind = '↓${count}'
diverged = '↑${ahead_count}↓${behind_count}'

[aws]
symbol = ''
format = '[aws:$profile]($style) '
style = 'bold red'
force_display = true

# Optional: shorten long profile names in the prompt.
# [aws.profile_aliases]
# your-admin-profile = 'admin'

[cmd_duration]
min_time = 2000
format = '[took $duration]($style) '
style = 'dimmed white'

[character]
success_symbol = '[❯](green)'
error_symbol = '[❯](red)'
EOF
fi

# --- git ---------------------------------------------------------------------
git_default() {
  if git config --global --get-all "$1" >/dev/null; then
    say "Kept your existing git setting: $1"
  else
    git config --global "$1" "$2"
  fi
}

# zdiff3 needs git 2.35 or later.
conflict_style=zdiff3
git_version="$(git --version | awk '{print $3}')"
if [ "$(printf '%s\n' 2.35 "$git_version" | sort -V | head -1)" != 2.35 ]; then
  conflict_style=diff3
fi

git_default push.autoSetupRemote true          # first push sets the upstream
git_default fetch.prune true                   # forget branches deleted on the remote
git_default merge.conflictStyle "$conflict_style"  # show the original text in conflicts
git_default diff.algorithm histogram
git_default diff.colorMoved default
git_default core.pager delta
git_default interactive.diffFilter 'delta --color-only'
git_default delta.navigate true                # n / N jump between files in a diff

mkdir -p "$(dirname "$IGNORE")"
grep -qsxF '.DS_Store' "$IGNORE" || printf '%s\n' '.DS_Store' >> "$IGNORE"

# --- Done --------------------------------------------------------------------
say ""
say "Done. Open a new terminal tab to use it."
[ ! -d "$BACKUP" ] || say "Your previous files are in $BACKUP"
if grep -qsE '^[[:space:]]*export[[:space:]]+AWS_PROFILE=' "$ZSHRC"; then
  say "Note: your .zshrc sets AWS_PROFILE in every tab. If that profile has admin"
  say "rights, consider replacing the line with an alias (see $INIT)."
fi

