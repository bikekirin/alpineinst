# X205TA (Alpine) 用の軽量 zsh 設定
# プロンプトに現在のディレクトリと git ブランチを表示する

autoload -Uz compinit vcs_info
compinit -C
zstyle ':vcs_info:git:*' formats ' (%b)'
precmd() { vcs_info }

setopt prompt_subst
PROMPT='%F{green}%n@%m%f %F{blue}%~%f${vcs_info_msg_0_} %# '

# 履歴
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000
setopt hist_ignore_dups share_history

# 補完
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'

# よく使うエイリアス
alias ll='ls -l'
alias la='ls -la'
alias ..='cd ..'
