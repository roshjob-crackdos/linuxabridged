# Dragon Ball Super OS - Fish configuration
# Starship prompt in cyan/orange, fastfetch on interactive start.

set -gx EDITOR nvim
set -gx VISUAL nvim
set -gx PAGER less
set -gx BROWSER firefox-esr
set -gx STARSHIP_CONFIG ~/.config/starship.toml

if status is-interactive
    # Starship prompt
    if command -q starship
        starship init fish | source
    end

    # Dragon Ball logo and system summary on terminal launch
    if command -q fastfetch; and not set -q SSH_CONNECTION
        fastfetch
    end

    # Small quality-of-life aliases
    alias ll 'ls -lah --color=auto'
    alias la 'ls -A --color=auto'
    alias l 'ls -CF --color=auto'
    alias grep 'grep --color=auto'
    alias df 'df -h'
    alias free 'free -h'
    alias update 'sudo apt update && sudo apt full-upgrade'
    alias snap 'sudo snapper -c root list'
    alias rollback 'sudo snapper -c root list'
    alias dev 'distrobox enter dev-arch'
    alias gs 'git status'
    alias gl 'git log --oneline --graph --decorate -20'
end
