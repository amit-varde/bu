#!/usr/bin/env bash
# =============================================================================
# File: lib/init-terminal.bash
# Description: Terminal and shell configuration
# =============================================================================
# This script configures terminal-specific shell options and behaviors.
#
# USAGE: source init-terminal.sh
#
# SETTINGS:
#   - unsetopt share_history: Disable shared history between shell sessions
#     Each shell session maintains its own independent history.
#
# =============================================================================

# Disable shared history between shell sessions (zsh only)
if [[ -n "${ZSH_VERSION:-}" ]]; then
    unsetopt share_history
    setopt prompt_subst
fi

# Set prompt: user@host BU_ENV_CODE location (green / yellow / magenta)
#   location = <project>/<subdir> when a project is active, else cwd basename
change_prompt() {
    local ws="${PROJECT_WORKSPACE:-}" name="${PROJECT_NAME:-}" loc sub

    if [[ -z "$ws" && -n "${WORK:-}" && "$PWD" == "$WORK"/* ]]; then
        sub="${PWD#$WORK/}"
        name="${sub%%/*}"
        ws="$WORK/$name"
    fi

    if [[ -n "$ws" ]]; then
        name="${name:-${ws##*/}}"
        if [[ "$PWD" == "$ws" ]]; then
            loc="$name"
        elif [[ "$PWD" == "$ws"/* ]]; then
            loc="$name/${PWD#$ws/}"
        else
            loc="$name"
        fi
    else
        loc="${PWD##*/}"
        [[ -z "$loc" ]] && loc="/"
    fi

    local _pu="${GREEN:-}" _pe="${YELLOW:-}" _pl="${MAGENTA:-}" _pr="${RESET:-}"
    if [[ -n "${ZSH_VERSION:-}" ]]; then
        export PROMPT="${_pu}"'%n@%m '"${_pr}${_pe}"' $BU_ENV_CODE '"${_pr}${_pl}${loc}: ${_pr}"
    else
        export PS1="${_pu}\u@\h ${_pr}${_pe} ${BU_ENV_CODE:-} ${_pr}${_pl}${loc}: ${_pr}"
    fi
}

change_prompt
if [[ -n "${ZSH_VERSION:-}" ]]; then
    autoload -Uz add-zsh-hook 2>/dev/null
    add-zsh-hook chpwd change_prompt
elif [[ -n "${BASH_VERSION:-}" ]] && [[ "${PROMPT_COMMAND:-}" != *change_prompt* ]]; then
    PROMPT_COMMAND="change_prompt${PROMPT_COMMAND:+;$PROMPT_COMMAND}"
fi
