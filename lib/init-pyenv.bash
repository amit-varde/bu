#!/usr/bin/env bash
# =============================================================================
# File: lib/init-pyenv.bash
# Description: Initialize Python version management with Pyenv
# =============================================================================
# This script initializes Pyenv and Pyenv-virtualenv if they are installed
# on the system. Sets up the necessary environment variables and evaluates
# the initialization hooks.
#
# USAGE: source init-pyenv.sh
#
# =============================================================================

if [[ -z "${PYENV_ROOT:-}" ]]; then
    export PYENV_ROOT="$HOME/.pyenv"
fi

# Add pyenv bin to PATH if not already present
if [[ ":$PATH:" != *":$PYENV_ROOT/bin:"* ]]; then
    export PATH="$PYENV_ROOT/bin:$PATH"
fi

# Initialize pyenv if it exists
if command -v pyenv >/dev/null 2>&1; then
    eval "$(pyenv init -)"
fi

# Initialize pyenv-virtualenv if it exists
if command -v pyenv-virtualenv >/dev/null 2>&1; then
    eval "$(pyenv virtualenv-init -)"
fi
