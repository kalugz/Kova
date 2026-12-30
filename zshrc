# ============================================================
# Zsh — Kova (Hyprland 0.57+ Lua + Material 3 Expressive)
# ============================================================

# Local scripts (idempotent PATH)
case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) export PATH="$HOME/.local/bin:$PATH" ;;
esac
export EDITOR="nvim"
export VISUAL="nvim"

# History
HISTFILE="$HOME/.zsh_history"
HISTSIZE=10000
SAVEHIST=10000
setopt APPEND_HISTORY
setopt SHARE_HISTORY
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_REDUCE_BLANKS

# Navigation and completion (case-insensitive + menu)
setopt AUTO_CD
autoload -Uz compinit && compinit
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
zstyle ':completion:*' menu select
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

# Keybindings (Home/End/Delete + history search with arrow keys)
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
bindkey '^[OA' up-line-or-beginning-search
bindkey '^[OB' down-line-or-beginning-search

# Zsh autosuggestions (multi-distro paths: Arch, CachyOS, Gentoo, Fedora, Debian/Ubuntu, openSUSE, Void)
for _zplug in \
    /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh \
    /usr/share/zsh/site-functions/zsh-autosuggestions.zsh \
    /usr/share/zsh/site-contrib/zsh-autosuggestions/zsh-autosuggestions.zsh \
    /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh \
    /usr/local/share/zsh-autosuggestions/zsh-autosuggestions.zsh; do
    if [[ -f "$_zplug" ]]; then
        source "$_zplug"
        break
    fi
done
unset _zplug

# Zoxide (smart cd -> use: z <folder>)
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init zsh)"

# FZF (Ctrl+R history, Ctrl+T files — supports both fzf >=0.48 and older Debian/Ubuntu)
if command -v fzf >/dev/null 2>&1; then
    if fzf --zsh >/dev/null 2>&1; then
        source <(fzf --zsh)
    else
        [[ -f /usr/share/doc/fzf/examples/key-bindings.zsh ]] && source /usr/share/doc/fzf/examples/key-bindings.zsh
        [[ -f /usr/share/doc/fzf/examples/completion.zsh ]] && source /usr/share/doc/fzf/examples/completion.zsh
    fi
fi

# Starship prompt (or clean fallback if starship is not installed yet)
if command -v starship >/dev/null 2>&1; then
    eval "$(starship init zsh)"
else
    PROMPT='%F{green}%~%f %F{blue}❯%f '
fi

# Aliases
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

# zsh-syntax-highlighting MUST be sourced at the very end of .zshrc (wraps ZLE widgets cleanly)
for _zplug in \
    /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
    /usr/share/zsh/site-functions/zsh-syntax-highlighting.zsh \
    /usr/share/zsh/site-contrib/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
    /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
    /usr/local/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh; do
    if [[ -f "$_zplug" ]]; then
        source "$_zplug"
        break
    fi
done
unset _zplug

# Auto-run fastfetch (auto-detected compact distro logo) on interactive terminal startup
if [[ -o interactive ]] && command -v fastfetch >/dev/null 2>&1; then
    fastfetch
fi
