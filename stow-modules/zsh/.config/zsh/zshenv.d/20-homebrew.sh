# Rex starts commands with `zsh -lc`, which skips /etc/zshrc's brew shellenv.
[ -x /opt/homebrew/bin/brew ] && eval "$(/opt/homebrew/bin/brew shellenv)"
