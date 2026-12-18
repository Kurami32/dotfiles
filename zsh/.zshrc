# Enable Powerlevel10k instant prompt. Create cache files for faster load.
# This must to be first here, everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# ---------------------------
#          History
# ---------------------------
HISTFILE=~/.zsh_history
SAVEHIST=50000
HISTSIZE=50000
HISTORY_IGNORE='(clear|exit|..)'
setopt INC_APPEND_HISTORY   # Write immediately (not on exit)
setopt HIST_IGNORE_ALL_DUPS # Remove older duplicates
setopt HIST_REDUCE_BLANKS   # Remove unnecessary spaces
setopt HIST_IGNORE_SPACE    # Skip commands starting with a space

# ---------------------------
#         Plugins
# ---------------------------
source ~/.zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
source ~/.zsh/plugins/zsh-auto-notify/auto-notify.plugin.zsh

# ---------------------------
#       Auto-completion
# ---------------------------
# -C skips the security check; delete ~/.zcompdump* to pick up new completions
autoload -Uz compinit && compinit -C -u
# Case-insensitive matching with partial-word completion
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=*' 'l:|=* r:|=*'
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#808080' # Auto-suggestions color
autoload -U colors && colors # Enable colors in commands

# Faster completion (caching)
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path ~/.zsh/cache

# Group completion results by category
zstyle ':completion:*' group-name ''
zstyle ':completion:*:descriptions' format '%F{green}-- %d --%f'

zstyle ':completion:*' menu select                       # Navigate completions with arrows
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"  # Colorize file completions

# ---------------------------
#          Theme
# ---------------------------
source ~/.zsh/themes/powerlevel10k/powerlevel10k.zsh-theme
# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# ---------------------------
#        GPG & SSH
# ---------------------------
export GPG_TTY=$TTY
export SSH_AUTH_SOCK=$(gpgconf --list-dirs agent-ssh-socket)
gpgconf --launch gpg-agent

# ---------------------------
#      Safety & UX
# ---------------------------
setopt no_beep                 # Disable beeping
setopt no_clobber              # Prevent accidental file overwrites (use >| to force)
setopt interactivecomments     # Allow comments in interactive shells (e.g., `echo #test`)
setopt auto_cd                 # Type a directory name to cd into it

# ---------------------------
#       Useful Addons
# ---------------------------

# Colorize man pages
export LESS_TERMCAP_mb=$'\e[1;32m'     # Bold
export LESS_TERMCAP_md=$'\e[1;34m'     # Headings
export LESS_TERMCAP_so=$'\e[01;35m'    # Standout
export LESS_TERMCAP_us=$'\e[1;33m'     # Underline
export LESS_TERMCAP_me=$'\e[0m'        # Reset
export DIFFPROG=nvim

# Environment variables
export EDITOR=micro
export PAGER=less
export COLORTERM=truecolor
export PATH="$HOME/.local/bin:$PATH"
# export __GLX_VENDOR_LIBRARY_NAME=nvidia
# export LIBVA_DRIVER_NAME=nvidia
# export GBM_BACKEND=mesa # or nvidia-drm

# Start ssh-agent if not already running (now managed by GPG)
#eval "$(keychain --eval --quiet --noask id_ed25519)"

# ---------------------------
#       Modular config
# ---------------------------
source ~/.zsh/config/aliases.zsh
source ~/.zsh/config/functions.zsh
source ~/.zsh/config/fzf.zsh

# ---------------------------
#   Must stay at the end
# ---------------------------
source ~/.zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
source ~/.zsh/plugins/zsh-history-substring-search/zsh-history-substring-search.zsh
bindkey '^[[A' history-substring-search-up
bindkey '^[[B' history-substring-search-down
bindkey '^[OA' history-substring-search-up
bindkey '^[OB' history-substring-search-down
