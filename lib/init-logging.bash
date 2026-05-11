#!/usr/bin/env bash
# =============================================================================
# File:        lib/init-logging.bash
# =============================================================================
#
# DESCRIPTION:
#   Provides standardized logging functions for all BU framework utilities.
#   Supports multiple verbosity levels, colored output, optional timestamps,
#   and caller information for debugging. Compatible with both Bash and Zsh.
#
# FUNCTIONS:
#   err <message>
#       Display error message in red with caller file:line info. Outputs to
#       stderr. Always shown unless BU_VERBOSE_LEVEL=-1.
#
#   warn <message>
#       Display warning message in yellow. Outputs to stderr. Shown when
#       BU_VERBOSE_LEVEL >= 1.
#
#   info <message>
#       Display informational message in cyan. Shown when BU_VERBOSE_LEVEL >= 0.
#
#   info_bold <message>
#       Display bold informational message. Shown when BU_VERBOSE_LEVEL >= 0.
#
#   debug <message>
#       Display debug message in magenta with caller info. Shown when
#       BU_VERBOSE_LEVEL >= 2.
#
#   success <message>
#       Display success message in green. Shown when BU_VERBOSE_LEVEL >= 0.
#
#   bu_print [format] [args...]
#       Printf wrapper that respects verbosity. Prints newline if no args.
#
#   print [format] [args...]
#       Alias for bu_print (disabled in zsh unless BU_ENABLE_PRINT_SHIM=1).
#
# ENVIRONMENT VARIABLES:
#   BU_VERBOSE_LEVEL   Verbosity level (default: 0)
#                      -1 = silent (no output)
#                       0 = info, success, error only
#                       1 = + warnings
#                       2 = + debug messages
#
#   BU_LOG_SHOWDATES   Show timestamps in log messages (default: 0)
#                      Set to "1" to enable [YYYY-MM-DD HH:MM:SS] prefix
#
#   BU_ENABLE_PRINT_SHIM  Enable print() shim in zsh (default: 0)
#                         Set to "1" to override zsh's builtin print
#
# USAGE:
#   source "$BU/lib/logging.bash"
#
#   info "Starting process..."
#   warn "Configuration file not found, using defaults"
#   err "Failed to connect to server"
#   debug "Variable x = $x"
#   success "Operation completed successfully"
#
# EXAMPLES:
#   # Basic logging
#   info "Processing file: $filename"
#
#   # Enable timestamps
#   export BU_LOG_SHOWDATES=1
#   info "This message has a timestamp"
#
#   # Enable debug output
#   export BU_VERBOSE_LEVEL=2
#   debug "Entering function with args: $*"
#
#   # Silent mode (errors still shown)
#   export BU_VERBOSE_LEVEL=-1
#
# =============================================================================

# Source colors if not already loaded (support bash and zsh)
if [[ -z "${RESET:-}" ]]; then
    if [[ -n "${BASH_SOURCE:-}" ]]; then
        _LOG_SCRIPT_PATH="${BASH_SOURCE[0]}"
    elif [[ -n "${ZSH_VERSION:-}" ]]; then
        _LOG_SCRIPT_PATH="${(%):-%N}"
    else
        _LOG_SCRIPT_PATH="$0"
    fi
    _COMMON_DIR="$(cd "$(dirname "${_LOG_SCRIPT_PATH}")" && pwd)"
    source "$_COMMON_DIR/term-colors.bash"
fi

# Verbosity level: -1=none, 0=info, 1=+warn, 2=+debug
export BU_VERBOSE_LEVEL=${BU_VERBOSE_LEVEL:-0}

# Resolve actual script directory (works when called via PATH).
# Usage: SCRIPT_DIR=$(get_script_dir "$BASH_SOURCE" "$ZSH_VERSION")
# Returns the absolute path to the directory containing the calling script.
get_script_dir() {
    local bash_source="$1"
    local zsh_version="$2"
    local script_path

    # Determine the script path based on shell
    if [[ -n "$bash_source" ]]; then
        script_path="$bash_source"
    elif [[ -n "$zsh_version" ]]; then
        script_path="${(%):-%N}"
    else
        script_path="$0"
    fi

    # Use realpath if available (most reliable), fall back to manual resolution
    if command -v realpath &>/dev/null; then
        dirname "$(realpath "$script_path")"
    else
        (cd "$(dirname "$script_path")" && pwd)
    fi
}

# Get caller information for error messages
_get_caller_info() {
    if [[ -n "${ZSH_VERSION:-}" ]]; then
        local trace=(${funcsourcetrace[@]:-})
        if [[ ${#trace[@]} -gt 1 ]]; then
            echo "${trace[2]##*:}:$(basename "${trace[2]%:*}" 2>/dev/null)"
            return
        fi
    fi

    local lineno="${BASH_LINENO[1]:-}"
    local file="${BASH_SOURCE[2]:-}"
    echo "${lineno}:$(basename "${file}" 2>/dev/null)"
}

_get_timestamp() {
    [[ "${BU_LOG_SHOWDATES:-0}" = "1" ]] && echo "[$(date '+%Y-%m-%d %H:%M:%S')] "
}

err() {
    local caller_info=""
    if [[ -n "${ZSH_VERSION:-}" ]]; then
        local trace=(${funcsourcetrace[@]:-})
        if [[ ${#trace[@]} -gt 1 ]]; then
            caller_info="${trace[2]##*:}:$(basename "${trace[2]%:*}" 2>/dev/null)"
        fi
    fi
    if [[ -z "$caller_info" ]]; then
        caller_info="${BASH_LINENO[0]:-}:$(basename "${BASH_SOURCE[1]:-}" 2>/dev/null)"
    fi

    if [[ "${BU_VERBOSE_LEVEL:-0}" -gt -1 ]]; then
        echo -e "${ERR_COLOR:-\033[0;31m}Error: $(_get_timestamp)[${caller_info}] $*${RESET:-\033[0m}" >&2
    fi
}

warn() {
    if [[ "${BU_VERBOSE_LEVEL:-0}" -ge 1 ]]; then
        echo -e "${WARN_COLOR:-\033[0;33m}$(_get_timestamp)Warning: $*${RESET:-\033[0m}" >&2
    fi
}

info() {
    if [[ "${BU_VERBOSE_LEVEL:-0}" -ge 0 ]]; then
        echo -e "${INFO_COLOR:-\033[0;36m}$(_get_timestamp)Info: $*${RESET:-\033[0m}"
    fi
}

info_bold() {
    if [[ "${BU_VERBOSE_LEVEL:-0}" -ge 0 ]]; then
        echo -e "${BOLD:-\033[1m}${INFO_COLOR:-\033[0;36m}$(_get_timestamp)Info: $*${RESET:-\033[0m}"
    fi
}

debug() {
    local caller_info="$(_get_caller_info)"
    if [[ "${BU_VERBOSE_LEVEL:-0}" -ge 2 ]]; then
        echo -e "${DEBUG_COLOR:-\033[0;35m}$(_get_timestamp)Debug [${caller_info}]: $*${RESET:-\033[0m}"
    fi
}

success() {
    if [[ "${BU_VERBOSE_LEVEL:-0}" -ge 0 ]]; then
        echo -e "${SUCCESS_COLOR:-\033[0;32m}$(_get_timestamp)$*${RESET:-\033[0m}"
    fi
}

bu_print() {
    if [[ "${BU_VERBOSE_LEVEL:-0}" -ge 0 ]]; then
        if [[ $# -eq 0 ]]; then
            printf "\n"
        else
            printf "$@"
            printf "\n"
        fi
    fi
}

# Avoid shadowing zsh's builtin print used in prompts; enable shim only when requested.
if [[ -z "${ZSH_VERSION:-}" ]] || [[ "${BU_ENABLE_PRINT_SHIM:-0}" == "1" ]]; then
    print() { bu_print "$@"; }
fi
