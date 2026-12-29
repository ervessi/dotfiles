# ~/.zshrc: settings for interactive shells. PATH setup lives in ~/.zprofile.

BREW=/opt/homebrew

# --- History -----------------------------------------------------------------
HISTFILE=~/.zsh_history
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
fpath=($BREW/share/zsh/site-functions $fpath)
autoload -Uz compinit && compinit
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list '' 'm:{a-zA-Z}={A-Za-z}'  # exact case first, then any case
zstyle ':completion:*' list-colors ''
zstyle ':completion:*:descriptions' format '%F{yellow}%d%f'
zstyle ':completion:*' group-name ''

# --- Keys --------------------------------------------------------------------
bindkey -e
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

# AWS: no profile is active by default. The alias that turns one on for the
# current tab is private, so it lives in ~/.zshrc.local.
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

# Private settings that shouldn't be published
[[ -r ~/.zshrc.local ]] && source ~/.zshrc.local

# Keep these last, in this order.
[[ -r $BREW/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]] &&
  source $BREW/share/zsh-autosuggestions/zsh-autosuggestions.zsh
[[ -r $BREW/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] &&
  source $BREW/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
unset BREW
