# ==================================================
# ~/.zshrc
# ==================================================
#
# Plugins (zsh-autosuggestions, zsh-syntax-highlighting, fzf-tab) are managed
# by zinit (https://github.com/zdharma-continuum/zinit). It installs itself on
# the first start (needs git and network access).
#
#   zinit update --all      update every plugin
#   zinit self-update       update zinit itself
#   zinit times             load time of each plugin
#   zinit delete --clean    remove plugins that are no longer loaded
#
# fzf-tab replaces the Tab completion menu with an fzf list. It must be loaded
# after compinit and before the plugins that wrap widgets (autosuggestions,
# syntax highlighting), so keep those sections in this order.
#
# Debugging
#   Syntax check   zsh -n ~/.zshrc
#   Startup time   time zsh -i -c exit


# --------------------------------------------------
# Interactive shell
# --------------------------------------------------

[[ -o interactive ]] || return


# --------------------------------------------------
# History
# --------------------------------------------------

HISTSIZE=10000
SAVEHIST=20000
HISTFILE="$HOME/.zsh_history"

setopt APPEND_HISTORY
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_FIND_NO_DUPS
setopt SHARE_HISTORY


# --------------------------------------------------
# Path
# --------------------------------------------------

export PATH="$HOME/.local/bin:$HOME/bin:$PATH"


# --------------------------------------------------
# Plugin manager (zinit)
# --------------------------------------------------

ZINIT_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/zinit/zinit.git"

if [[ ! -r $ZINIT_HOME/zinit.zsh ]] && command -v git >/dev/null 2>&1; then
    mkdir -p "$(dirname "$ZINIT_HOME")"
    git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi

if [[ -r $ZINIT_HOME/zinit.zsh ]]; then
    source "$ZINIT_HOME/zinit.zsh"
else
    print -P "%F{yellow}zinit is not available (needs git and network): plugins are skipped%f" >&2
fi


# --------------------------------------------------
# eza
# --------------------------------------------------

if command -v eza >/dev/null 2>&1; then
    alias ls="eza --icons=auto"
    alias ll="eza -lah --icons=auto --git"
    alias la="eza -a --icons=auto --git"
    alias lt="eza --tree --level=2 --icons=auto --git"
fi


# --------------------------------------------------
# Git aliases
# --------------------------------------------------

alias gs="git status"
alias ga="git add"
alias gc="git commit"
alias gcm="git commit -m"
alias gp="git push"
alias gl="git log --graph --decorate --all"


# --------------------------------------------------
# fzf
# --------------------------------------------------

if command -v fzf >/dev/null 2>&1; then
    if [[ -f /usr/share/doc/fzf/examples/key-bindings.zsh ]]; then
        source /usr/share/doc/fzf/examples/key-bindings.zsh
    fi

    if [[ -f /usr/share/doc/fzf/examples/completion.zsh ]]; then
        source /usr/share/doc/fzf/examples/completion.zsh
    fi
fi


# --------------------------------------------------
# Zsh completion
# --------------------------------------------------

autoload -Uz compinit

if [[ -d /usr/share/zsh/vendor-completions ]]; then
    fpath=(/usr/share/zsh/vendor-completions $fpath)
fi

if [[ -d /usr/share/zsh/site-functions ]]; then
    fpath=(/usr/share/zsh/site-functions $fpath)
fi

compinit

zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"


# --------------------------------------------------
# fzf-tab
# --------------------------------------------------
# After compinit (and after fzf's own completion above), before the plugins
# that wrap widgets. Needs zinit and fzf; otherwise the classic menu is kept.

if (( $+functions[zinit] )) && command -v fzf >/dev/null 2>&1; then
    zinit light Aloxaf/fzf-tab

    # fzf-tab needs zsh's own completion menu OFF (it replaces the former
    # "menu select" style)
    zstyle ':completion:*' menu no

    # Plain text only: fzf-tab ignores escape sequences in group titles
    zstyle ':completion:*:descriptions' format '[%d]'

    # Jump between completion groups (files, options...) with < and >
    zstyle ':fzf-tab:*' switch-group '<' '>'

    # Preview the directory content when completing cd
    if command -v eza >/dev/null 2>&1; then
        zstyle ':fzf-tab:complete:cd:*' fzf-preview 'eza -1 --color=always --icons=auto $realpath'
    fi
else
    zstyle ':completion:*' menu select
fi


# --------------------------------------------------
# zsh-autosuggestions
# --------------------------------------------------

if (( $+functions[zinit] )); then
    zinit light zsh-users/zsh-autosuggestions
fi


# --------------------------------------------------
# zsh-syntax-highlighting
# --------------------------------------------------

if (( $+functions[zinit] )); then
    zinit light zsh-users/zsh-syntax-highlighting
fi


# --------------------------------------------------
# Starship Prompt
# --------------------------------------------------

eval "$(starship init zsh)"
