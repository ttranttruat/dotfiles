# ==================================================
# Interactive shell
# ==================================================

[[ -o interactive ]] || return


# ==================================================
# History
# ==================================================

HISTSIZE=10000
SAVEHIST=20000
HISTFILE="$HOME/.zsh_history"

setopt APPEND_HISTORY
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_FIND_NO_DUPS
setopt SHARE_HISTORY


# ==================================================
# Path
# ==================================================

export PATH="$HOME/.local/bin:$HOME/bin:$PATH"


# ==================================================
# eza
# ==================================================

if command -v eza >/dev/null 2>&1; then
    alias ls="eza --icons=auto"
    alias ll="eza -lah --icons=auto --git"
    alias la="eza -a --icons=auto --git"
    alias lt="eza --tree --level=2 --icons=auto --git"
fi


# ==================================================
# Git aliases
# ==================================================

alias gs="git status"
alias ga="git add"
alias gc="git commit"
alias gcm="git commit -m"
alias gp="git push"
alias gl="git log --graph --decorate --all"


# ==================================================
# fzf
# ==================================================

if command -v fzf >/dev/null 2>&1; then
    if [[ -f /usr/share/doc/fzf/examples/key-bindings.zsh ]]; then
        source /usr/share/doc/fzf/examples/key-bindings.zsh
    fi

    if [[ -f /usr/share/doc/fzf/examples/completion.zsh ]]; then
        source /usr/share/doc/fzf/examples/completion.zsh
    fi
fi


# ==================================================
# Zsh completion
# ==================================================

autoload -Uz compinit

if [[ -d /usr/share/zsh/vendor-completions ]]; then
    fpath=(/usr/share/zsh/vendor-completions $fpath)
fi

if [[ -d /usr/share/zsh/site-functions ]]; then
    fpath=(/usr/share/zsh/site-functions $fpath)
fi

compinit

zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'
zstyle ':completion:*' menu select
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"


# ==================================================
# zsh-autosuggestions
# ==================================================

if [[ -f /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]]; then
    source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
elif [[ -f /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]]; then
    source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
fi


# ==================================================
# zsh-syntax-highlighting
# ==================================================

if [[ -f /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]]; then
    source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
elif [[ -f /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]]; then
    source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
fi


# ==================================================
# Starship Prompt
# ==================================================

eval "$(starship init zsh)"
