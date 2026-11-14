[[ -o interactive ]] || return

typeset -U path fpath
path=("$HOME/.local/bin" "$HOME/bin" $path)
fpath=(/usr/share/zsh/site-functions /usr/share/zsh/vendor-completions $fpath)

HISTSIZE=10000
SAVEHIST=20000
HISTFILE="$HOME/.zsh_history"
setopt APPEND_HISTORY HIST_IGNORE_DUPS HIST_IGNORE_SPACE HIST_FIND_NO_DUPS SHARE_HISTORY

ZINIT_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/zinit/zinit.git"

if [[ ! -r $ZINIT_HOME/zinit.zsh ]] && (( $+commands[git] )); then
    git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi

if [[ -r $ZINIT_HOME/zinit.zsh ]]; then
    source "$ZINIT_HOME/zinit.zsh"
else
    print -P "%F{yellow}zinit is not available (needs git and network): plugins are skipped%f" >&2
fi

if (( $+commands[eza] )); then
    alias ls="eza --icons=auto"
    alias ll="ls -lah --git"
    alias la="ls -a --git"
    alias lt="ls --tree --level=2 --git"
fi

alias gs="git status"
alias ga="git add"
alias gc="git commit"
alias gcm="git commit -m"
alias gp="git push"
alias gl="git log --graph --decorate --all"

if (( $+commands[fzf] )); then
    for f in /usr/share/doc/fzf/examples/{key-bindings,completion}.zsh(N); do
        source $f
    done
fi

autoload -Uz compinit
compinit

zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu select

if (( $+functions[zinit] )); then
    if (( $+commands[fzf] )); then
        zinit light Aloxaf/fzf-tab

        zstyle ':completion:*' menu no
        zstyle ':completion:*:descriptions' format '[%d]'
        zstyle ':fzf-tab:*' switch-group '<' '>'

        if (( $+commands[eza] )); then
            zstyle ':fzf-tab:complete:cd:*' fzf-preview 'eza -1 --color=always --icons=auto $realpath'
        fi
    fi

    zinit light zsh-users/zsh-autosuggestions
    zinit light zsh-users/zsh-syntax-highlighting
fi

eval "$(starship init zsh)"
