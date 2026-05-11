#!/usr/bin/env bash
# =============================================================================
# File: lib/init-paths.bash
# Description: Initialize system PATH and MANPATH
# =============================================================================
# This script sets up common path directories including local bin, man pages,
# and user-specific executables.
#
# USAGE: source init-paths.sh
#
# DIRECTORIES ADDED:
#   - $HOME/.local/bin    User local executables
#   - /usr/local/man      Local man pages
#
# =============================================================================

# Add user local bin to PATH if not already present
if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
    export PATH="$HOME/.local/bin:$PATH"
fi

# Configure MANPATH for local man pages
export MANPATH="/usr/local/man:${MANPATH:-}"
