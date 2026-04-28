#!/usr/bin/zsh
# Most environment variables should be placed in config/environment.d/
# This file is only for:
# vars that require some computation to evaluate
# vars that are specific to interactive shells

# This env var check is used as a proxy to figure out if the current environment
# has not loaded ~/.config/environment.d/ which my dotfiles depend on.
if [[ -z $XDG_CONFIG_HOME ]]; then
    for conf in "$HOME"/.config/environment.d/*.conf; do
        if [[ -f "$conf" ]] || [[ -L "$conf" && -e "$conf" ]]; then
            set -a; source <(grep -vE '^#' "$conf"); set +a;
        elif [[ -L "$conf" && ! -e "$conf" ]]; then
            echo "WARNING: environment conf symlink is broken [$conf]" >&2
        fi
    done
fi

if [[ -n ${DISPLAY} ]] && [[ -n ${WAYLAND_DISPLAY} ]]; then
    if command -v code >/dev/null 2>&1; then
        export VISUAL="code --wait"
    elif command -v codium >/dev/null 2>&1; then
        export VISUAL="codium --wait"
    fi
fi

# A surprising amount of modern apps misbehave without this specific value.
export TERM='xterm-256color'

if [[ -z $COLORTERM ]] && [[ -n $LC_COLORTERM ]]; then
    export COLORTERM=$LC_COLORTERM
fi

starting_path=":$PATH:"
vimwrapper_dir=$(dirname "$HOME/.local/bin/vim")
modified_path=(${path:#$vimwrapper_dir})
real_vim="$(PATH="${(j|:|)modified_path}" command -v vim 2>/dev/null)"
# This is the "simplest" way to get this that I've been able to find...
# https://stackoverflow.com/a/43704557
export VIMRUNTIME=$("$real_vim" -e -T dumb --cmd 'exe "set t_cm=\<C-M>"|echo $VIMRUNTIME|q' 2>&1 | tr -d '\015' | sed -E 's/(\s|\n|\r)+$//g')
unset starting_path vimwrapper_dir modified_path real_vim

if [[ -d "$HOME/.local/lib/bc.d" ]]; then
    for file in "$HOME"/.local/lib/bc.d/*.bc; do
        BC_ENV_ARGS="$file $BC_ENV_ARGS "
    done
    unset file
    export BC_ENV_ARGS
fi

# Yikes to this command, but this is what it takes to allow environment
# variables defined with ~/.config/environment.d/*.conf within SSH sessions
# without any shell RC hacks.
SSH_TMUX_CMD="/usr/bin/systemd-run --user -E SSH_CLIENT=\"\$SSH_CLIENT\" -E SSH_CONNECTION=\"\$SSH_CONNECTION\" -E SSH_TTY=\"\$SSH_TTY\" -E LC_COLORTERM=\"\$LC_COLORTERM\" --pty --same-dir --wait --collect --service-type=exec /usr/bin/dash -c '/usr/bin/systemd-run --scope --user /usr/bin/tmux new -As work 2>/dev/null' 2> /dev/null"
SSH_TMUX_CMD_DEBUG="set -x; /usr/bin/systemd-run --user -E SSH_CLIENT=\"\$SSH_CLIENT\" -E SSH_CONNECTION=\"\$SSH_CONNECTION\" -E SSH_TTY=\"\$SSH_TTY\" -E LC_COLORTERM=\"\$LC_COLORTERM\" --pty --same-dir --wait --collect --service-type=exec /usr/bin/dash -c 'set -x; /usr/bin/systemd-run --scope --user /usr/bin/tmux new -As work'"

typeset -F SECONDS  # Use floating point numbers for command time.
ZSH_COMMAND_TIME_COLOR="250"  # Gray
ZSH_COMMAND_TIME_EXCLUDE=(vim visudo journalctl jctl tig less lessc lessv man info "git commit" "g commit" "git cm" "g cm" "git help" "g help" "tail -f" "dmesg -w" "dmesg -W")
ZSH_COMMAND_TIME_MSG="[%%*] Runtime: %s"

if command -v brew 2>&1 >/dev/null; then
    HOMEBREW_BIN=$(command -v brew)
elif [ -x "/usr/local/bin/brew" ]; then
    HOMEBREW_BIN="/usr/local/bin/brew"
elif [ -x "/opt/homebrew/bin/brew" ]; then
    HOMEBREW_BIN="/opt/homebrew/bin/brew"
fi

if [ -n "$HOMEBREW_BIN" ]; then
    HOMEBREW_PREFIX=$("$HOMEBREW_BIN" --prefix)
    HOMEBREW_CELLAR=$("$HOMEBREW_BIN" --cellar)
    HOMEBREW_REPOSITORY=$("$HOMEBREW_BIN" --repository)
    if [ -d "${HOMEBREW_PREFIX}/opt/binutils" ]; then
        export LDFLAGS="-L${HOMEBREW_PREFIX}/opt/binutils/lib"
        export CPPFLAGS="-I${HOMEBREW_PREFIX}/opt/binutils/include"
    fi
fi
