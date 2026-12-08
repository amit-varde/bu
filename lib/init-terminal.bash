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
# PROMPT:
#   user@host [ENV] <dir> >
#   - user@host: blue
#   - [ENV]: green ($BU_ENV_CODE or $BU_ENV)
#   - <dir> >: yellow (basename of cwd)
#
# =============================================================================

# Disable shared history between shell sessions (zsh only)
if [[ -n "${ZSH_VERSION:-}" ]]; then
    unsetopt share_history
    setopt prompt_subst
fi

# Set prompt: user@host [ENV] <cwd-basename> > (blue / green / yellow)
change_prompt() {
    local env_tag="${BU_ENV_CODE:-${BU_ENV:-}}"
    local _pb="${BLUE:-}"
    local _pg="${GREEN:-}"
    local _py="${YELLOW:-}"
    local _pr="${RESET:-}"

    if [[ -n "${ZSH_VERSION:-}" ]]; then
        if [[ -n "$env_tag" ]]; then
            export PROMPT="${_pb}"'%n@%m'"${_pr} ${_pg}"'['"$env_tag"']'"${_pr} ${_py}"'%1~ > '"${_pr}"
        else
            export PROMPT="${_pb}"'%n@%m'"${_pr} ${_py}"'%1~ > '"${_pr}"
        fi
    elif [[ -n "${BASH_VERSION:-}" ]]; then
        if [[ -n "$env_tag" ]]; then
            export PS1='\['"${_pb}"'\]\u@\h\['"${_pr}"'\] \['"${_pg}"'\]['"${env_tag}"']\['"${_pr}"'\] \['"${_py}"'\]\W > \['"${_pr}"'\]'
        else
            export PS1='\['"${_pb}"'\]\u@\h\['"${_pr}"'\] \['"${_py}"'\]\W > \['"${_pr}"'\]'
        fi
    fi
    return 0
}

change_prompt
if [[ -n "${ZSH_VERSION:-}" ]]; then
    autoload -Uz add-zsh-hook 2>/dev/null
    add-zsh-hook chpwd change_prompt
elif [[ -n "${BASH_VERSION:-}" ]] && [[ "${PROMPT_COMMAND:-}" != *change_prompt* ]]; then
    PROMPT_COMMAND="change_prompt${PROMPT_COMMAND:+;$PROMPT_COMMAND}"
fi
