# ============================================================
# Zsh — Arch Linux + Hyprland + Material You + Liquid Glass
# ============================================================

# Lokalne skrypty (m.in. rice-theme)
export PATH="$HOME/.local/bin:$PATH"
export EDITOR="nvim"
export VISUAL="nvim"

# Historia
HISTFILE="$HOME/.zsh_history"
HISTSIZE=10000
SAVEHIST=10000
setopt APPEND_HISTORY
setopt SHARE_HISTORY
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_REDUCE_BLANKS

# Wygodna nawigacja i uzupełnianie (case-insensitive + menu)
setopt AUTO_CD
autoload -Uz compinit && compinit
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
zstyle ':completion:*' menu select
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

# Klawisze (Home/End/Delete + szukanie w historii strzałkami)
bindkey '^[[H'  beginning-of-line
bindkey '^[[F'  end-of-line
bindkey '^[[3~' delete-char
bindkey '^[[1;5C' forward-word
bindkey '^[[1;5D' backward-word
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search

# Pluginy Zsh (z repo Arch extra)
[[ -f /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]] && \
    source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh

[[ -f /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] && \
    source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# Zoxide (inteligentne cd -> używaj: z <folder>)
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init zsh)"

# FZF (Ctrl+R historia, Ctrl+T pliki)
command -v fzf >/dev/null 2>&1 && source <(fzf --zsh)

# Prompt Starship (albo czysty fallback, jeśli starship jeszcze nie jest zainstalowany)
if command -v starship >/dev/null 2>&1; then
    eval "$(starship init zsh)"
else
    PROMPT='%F{green}%~%f %F{blue}❯%f '
fi

# Aliasy
if command -v eza >/dev/null 2>&1; then
    alias ls='eza --icons --group-directories-first'
    alias ll='eza -la --icons --group-directories-first'
    alias la='eza -a --icons --group-directories-first'
    alias lt='eza --tree --level=2 --icons'
else
    alias ls='ls --color=auto'
    alias ll='ls -lah --color=auto'
fi

alias v='nvim'
alias ff='fastfetch'
alias theme='rice-theme'
alias reload-hypr='hyprctl reload'
alias c='clear'

# Automatyczny fastfetch (małe logo Arch) przy każdym otwarciu interaktywnego terminala
if [[ -o interactive ]] && command -v fastfetch >/dev/null 2>&1; then
    fastfetch
fi
