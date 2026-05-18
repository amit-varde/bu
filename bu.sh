#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# File: bu/bu.sh
# Description: Minimal BU framework setup - PATH and aliases only
# -----------------------------------------------------------------------------
# Usage: source bu.sh
#
# This sets up:
#   - $BU environment variable pointing to this directory
#   - Adds $BU/bin to PATH
#   - Sources $BU/lib/init-* shell modules
#   - Sources $BU/alias for command aliases
#   - Provides bu() help function for command discovery
# -----------------------------------------------------------------------------
# Detect BU directory (works in bash and zsh)
if [[ -n "${BASH_SOURCE:-}" ]]; then
    _BU_SCRIPT_PATH="${BASH_SOURCE[0]}"
elif [[ -n "${ZSH_VERSION:-}" ]]; then
    _BU_SCRIPT_PATH="${(%):-%N}"
else
    echo "ERROR: Cannot determine BU directory"
    return 1 2>/dev/null || exit 1
fi
export BU="$(cd "$(dirname "${_BU_SCRIPT_PATH}")" && pwd)"
# -----------------------------------------------------------------------------
# Validate BU directory
if [[ ! -d "$BU" ]]; then
    echo "ERROR: BU directory does not exist: $BU"
    return 1 2>/dev/null || exit 1
fi
# Add to PATH (avoid duplicates). Only $BU/bin holds executables; $BU/lib
# contains sourceables and stays off $PATH.
[[ ":$PATH:" != *":$BU/bin:"* ]] && export PATH="$BU/bin:$PATH"
# Export common environment variables
export BU_VERBOSE_LEVEL=${BU_VERBOSE_LEVEL:-0}
# Source terminal color definitions (used by all downstream modules)
[[ -f "$BU/lib/term-colors.bash" ]] && source "$BU/lib/term-colors.bash"
# -----------------------------------------------------------------------------

# -----------------------------------------------------------------------------
# Source host-specific path defaults (WORK, DL, DOCS, iDrive). Must precede
# every other source operation so downstream files can rely on these vars.
[[ -f "$BU/.env.host" ]] && source "$BU/.env.host"
# -----------------------------------------------------------------------------

#-----------------------------------------------------------------------------
# Source the active environment configuration. BU_ENV (e.g., "ACME") selects
# which $BU/.env.<lowercase> file to source. Each .env.<env> file mirrors
# the structure defined in $BU/.env.example and exports BU_ENV_* variables.
#
# BU_ENV is optional. If unset (or set to a missing file), the framework
# still loads — `bu env list` / `bu env init <ENV>` / `bu env switch <ENV>`
# remain available so the user can bootstrap an environment. Utilities
# under $BU/bin that need BU_ENV_* values fail fast on their own.
if [[ -n "${BU_ENV:-}" ]]; then
    export BU_ENV
    _bu_env_lc="$(printf '%s' "$BU_ENV" | tr '[:upper:]' '[:lower:]')"
    _bu_env_file="$BU/.env.${_bu_env_lc}"
    if [[ -f "$_bu_env_file" ]]; then
        source "$_bu_env_file"
    else
        echo "WARN: BU_ENV=$BU_ENV but $_bu_env_file not found; continuing without an active environment" >&2
        unset BU_ENV
    fi
    unset _bu_env_lc _bu_env_file
fi
# -----------------------------------------------------------------------------

#-----------------------------------------------------------------------------
# Source initialization modules
# Automatically loads all init-*.bash files from $BU/lib
# (no need to hardcode new modules; add them and they load automatically)
# -----------------------------------------------------------------------------
for _bu_module in "$BU/lib"/init-*.bash; do
    [[ -f "$_bu_module" ]] && source "$_bu_module"
done
unset _bu_module
# -----------------------------------------------------------------------------

# -----------------------------------------------------------------------------
# Source aliases 
# Must be the last step so all environment variables are defined for alias files to reference.
# -----------------------------------------------------------------------------
[[ -f "$BU/alias" ]] && source "$BU/alias"
# -----------------------------------------------------------------------------
# `bu env` subsystem — manage $BU/.env.<env> configuration files and the
# active environment in this shell.
# -----------------------------------------------------------------------------
# Schema (variable names + scalar/array kind) is discovered from
# $BU/.env.example. New files are scaffolded from $BU/.env.example as the
# canonical structure template. Helpers are namespaced with `_bu_env_` to
# avoid polluting the user's shell.
# -----------------------------------------------------------------------------
_bu_env_lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }
_bu_env_upper() { printf '%s' "$1" | tr '[:lower:]' '[:upper:]'; }
_bu_env_file_path() { printf '%s/.env.%s' "$BU" "$(_bu_env_lower "$1")"; }

_bu_env_parse_schema() {
    local file="${1:-$BU/.env.example}"
    [[ -f "$file" ]] || return 0
    # grep + sed avoids =~ entirely so this is portable across bash and zsh.
    grep -E '^export[[:space:]]+BU_ENV_[A-Z0-9_]+=' "$file" 2>/dev/null \
        | sed -E 's/^export[[:space:]]+(BU_ENV_[A-Z0-9_]+)=.*$/scalar:\1/'
    grep -E '^BU_ENV_[A-Z0-9_]+=\(' "$file" 2>/dev/null \
        | sed -E 's/^(BU_ENV_[A-Z0-9_]+)=.*$/array:\1/'
}

_bu_env_schema_kind() {
    local var="$1" entry
    while IFS= read -r entry; do
        if [[ "${entry#*:}" == "$var" ]]; then
            printf '%s' "${entry%%:*}"
            return 0
        fi
    done < <(_bu_env_parse_schema)
}

_bu_env_unset_vars() {
    # Unset every BU_ENV_* parameter currently in scope (but not BU_ENV itself).
    # Bash's `compgen -v` is unavailable in zsh; oh-my-zsh ships a shim that
    # returns invalid names (e.g. "!"), and `unset !` is a fatal error in zsh
    # that aborts even within `( ... ) || true`. So branch on the actual shell.
    local var
    if [[ -n "${BASH_VERSION:-}" ]]; then
        while IFS= read -r var; do
            [[ -n "$var" ]] && unset "$var"
        done < <(compgen -v BU_ENV_ 2>/dev/null)
    elif [[ -n "${ZSH_VERSION:-}" ]]; then
        for var in ${(k)parameters[(I)BU_ENV_*]}; do
            unset "$var"
        done
    fi
}

_bu_env_read_value() {
    local file="$1" var="$2" kind="$3"
    (
        _bu_env_unset_vars
        # shellcheck disable=SC1090
        source "$file" >/dev/null 2>&1 || true
        if [[ "$kind" == "array" ]]; then
            eval 'local -a _arr=("${'"$var"'[@]:-}")'
            local out="" elem
            for elem in "${_arr[@]:-}"; do
                [[ -z "$elem" && ${#_arr[@]} -eq 1 ]] && continue
                out+="\"$elem\" "
            done
            printf '%s' "${out% }"
        else
            eval 'printf "%s" "${'"$var"':-}"'
        fi
    )
}

_bu_env_write_value() {
    local file="$1" var="$2" kind="$3" value="$4"
    if [[ "$value" == *'"'* ]]; then
        echo "Error: value for $var contains a double-quote; refusing (would break file format)" >&2
        return 1
    fi
    local tmp; tmp="$(mktemp)"
    local found=0 line
    # Use sed-style line rewriting so we don't depend on bash/zsh =~ differences.
    if [[ "$kind" == "array" ]]; then
        local body="" item
        local -a items
        # zsh doesn't word-split unquoted vars in array assignment; bash does.
        if [[ -n "${ZSH_VERSION:-}" ]]; then
            items=( ${=value} )
        else
            # shellcheck disable=SC2206
            items=( $value )
        fi
        for item in "${items[@]:-}"; do
            [[ -z "$item" ]] && continue
            body+="\"$item\" "
        done
        body="${body% }"
        # Match: <var>=( ... )<trailing>  ->  <var>=(<body>)<trailing>
        # Escape any sed-special chars in body just in case.
        local body_esc; body_esc="$(printf '%s' "$body" | sed -e 's/[\/&]/\\&/g')"
        while IFS= read -r line || [[ -n "$line" ]]; do
            case "$line" in
                "$var"=\(*\)*)
                    printf '%s\n' "$line" \
                        | sed -E "s/^(${var})=\([^)]*\)(.*)$/\1=(${body_esc})\2/" >> "$tmp"
                    found=1
                    ;;
                *)
                    printf '%s\n' "$line" >> "$tmp"
                    ;;
            esac
        done < "$file"
    else
        local value_esc; value_esc="$(printf '%s' "$value" | sed -e 's/[\/&]/\\&/g')"
        while IFS= read -r line || [[ -n "$line" ]]; do
            case "$line" in
                export\ *"$var"=\"*\"*|export\ \ *"$var"=\"*\"*|export\	*"$var"=\"*\"*)
                    printf '%s\n' "$line" \
                        | sed -E "s/^(export[[:space:]]+${var})=\"[^\"]*\"(.*)$/\1=\"${value_esc}\"\2/" >> "$tmp"
                    found=1
                    ;;
                *)
                    printf '%s\n' "$line" >> "$tmp"
                    ;;
            esac
        done < "$file"
    fi
    if [[ "$found" -eq 0 ]]; then
        rm -f "$tmp"
        echo "Error: $var line not found in $(basename "$file")" >&2
        return 1
    fi
    mv "$tmp" "$file"
}

_bu_env_init() {
    local env="${1:-}"
    if [[ -z "$env" ]]; then echo "Usage: bu env init <env>" >&2; return 1; fi
    local upper lower target template="$BU/.env.example"
    upper="$(_bu_env_upper "$env")"
    lower="$(_bu_env_lower "$env")"
    target="$(_bu_env_file_path "$env")"
    if [[ "$upper" == "EXAMPLE" || "$upper" == "HOST" ]]; then
        echo "Error: '$upper' is reserved (template / host config). Pick a different env code." >&2
        return 1
    fi
    if [[ -e "$target" ]]; then
        echo "Error: $target already exists; refusing to overwrite" >&2
        return 1
    fi
    if [[ ! -f "$template" ]]; then
        echo "Error: template not found: $template" >&2
        return 1
    fi
    local tmp; tmp="$(mktemp)"
    local line rewritten
    while IFS= read -r line || [[ -n "$line" ]]; do
        case "$line" in
            "# File: bu/.env.example"*)
                printf '# File: bu/.env.%s\n' "$lower" >> "$tmp"
                continue
                ;;
            "# Description:"*)
                printf '# Description: %s environment configuration for BU\n' "$upper" >> "$tmp"
                continue
                ;;
            "export "*BU_ENV_*=\"*\"*)
                # Clear scalar value: export FOO="x"   # comment -> export FOO=""   # comment
                printf '%s\n' "$line" \
                    | sed -E 's/^(export[[:space:]]+BU_ENV_[A-Z0-9_]+)="[^"]*"(.*)$/\1=""\2/' >> "$tmp"
                continue
                ;;
            BU_ENV_*=\(*\)*)
                # Clear array value: FOO=(a b)  # comment -> FOO=()  # comment
                printf '%s\n' "$line" \
                    | sed -E 's/^(BU_ENV_[A-Z0-9_]+)=\([^)]*\)(.*)$/\1=()\2/' >> "$tmp"
                continue
                ;;
        esac
        rewritten="$line"
        printf '%s\n' "$rewritten" >> "$tmp"
    done < "$template"
    mv "$tmp" "$target"
    _bu_env_write_value "$target" "BU_ENV_CODE" "scalar" "$upper" || true
    echo "Created $target"
    echo "Next: edit it, or use 'bu env set $upper <VAR> <VALUE>' / 'bu env validate $upper'"
}

_bu_env_show() {
    local org="${1:-${BU_ENV:-}}"
    if [[ -z "$org" ]]; then
        echo "Error: no environment specified and BU_ENV is unset." >&2
        echo "Usage: bu env show [<env>]   (defaults to active \$BU_ENV)" >&2
        return 1
    fi
    local file; file="$(_bu_env_file_path "$org")"
    if [[ ! -f "$file" ]]; then echo "Error: not found: $file" >&2; return 1; fi
    local upper; upper="$(_bu_env_upper "$org")"
    local marker=""
    [[ "${BU_ENV:-}" == "$upper" ]] && marker=" (active)"
    echo "Schema values from $(basename "$file")${marker}:"
    local entry kind name value
    while IFS= read -r entry; do
        kind="${entry%%:*}"
        name="${entry#*:}"
        value="$(_bu_env_read_value "$file" "$name" "$kind")"
        printf '  %-32s [%s] = %s\n' "$name" "$kind" "$value"
    done < <(_bu_env_parse_schema)
}

_bu_env_get() {
    local org="${1:-}" var="${2:-}"
    if [[ -z "$org" || -z "$var" ]]; then echo "Usage: bu env get <env> <var>" >&2; return 1; fi
    local file; file="$(_bu_env_file_path "$org")"
    if [[ ! -f "$file" ]]; then echo "Error: not found: $file" >&2; return 1; fi
    local kind; kind="$(_bu_env_schema_kind "$var")"
    if [[ -z "$kind" ]]; then echo "Error: $var is not a schema variable" >&2; return 1; fi
    _bu_env_read_value "$file" "$var" "$kind"
    printf '\n'
}

_bu_env_set() {
    if [[ $# -lt 3 ]]; then echo "Usage: bu env set <env> <var> <value>" >&2; return 1; fi
    local org="$1" var="$2" value="$3"
    local file; file="$(_bu_env_file_path "$org")"
    if [[ ! -f "$file" ]]; then echo "Error: not found: $file" >&2; return 1; fi
    local kind; kind="$(_bu_env_schema_kind "$var")"
    if [[ -z "$kind" ]]; then echo "Error: $var is not a schema variable" >&2; return 1; fi
    _bu_env_write_value "$file" "$var" "$kind" "$value" || return $?
    echo "Set $var in $(basename "$file")"
}

_bu_env_validate() {
    local org="${1:-}"
    if [[ -z "$org" ]]; then echo "Usage: bu env validate <env>" >&2; return 1; fi
    local file; file="$(_bu_env_file_path "$org")"
    if [[ ! -f "$file" ]]; then echo "Error: not found: $file" >&2; return 1; fi
    local entry kind name missing=0
    while IFS= read -r entry; do
        kind="${entry%%:*}"
        name="${entry#*:}"
        if [[ "$kind" == "scalar" ]]; then
            grep -qE "^export[[:space:]]+${name}=" "$file" || { echo "Missing scalar: $name" >&2; missing=$((missing + 1)); }
        else
            grep -qE "^${name}=\(" "$file" || { echo "Missing array: $name" >&2; missing=$((missing + 1)); }
        fi
    done < <(_bu_env_parse_schema)
    if [[ "$missing" -gt 0 ]]; then echo "Error: $file is missing $missing variable(s)" >&2; return 1; fi
    echo "$(basename "$file") matches the .env.example schema"
}

_bu_env_clear() {
    _bu_env_unset_vars
    unset BU_ENV
}

_bu_env_list() {
    local f base lc upper any=0
    for f in "$BU"/.env.*; do
        [[ -f "$f" ]] || continue
        base="$(basename "$f")"
        case "$base" in
            .env.example|.env.host) continue ;;
        esac
        lc="${base#.env.}"
        upper="$(printf '%s' "$lc" | tr '[:lower:]' '[:upper:]')"
        any=1
        if [[ "${BU_ENV:-}" == "$upper" ]]; then
            printf '* %-6s %s\n' "$upper" "$f"
        else
            printf '  %-6s %s\n' "$upper" "$f"
        fi
    done
    if [[ "$any" -eq 0 ]]; then
        echo "No environments configured. Run 'bu env init <ENV>' to scaffold one." >&2
        return 1
    fi
}

_bu_env_switch() {
    local target="${1:-}"
    if [[ -z "$target" ]]; then
        echo "Usage: bu env switch <env>" >&2
        return 1
    fi
    local upper lc file
    upper="$(_bu_env_upper "$target")"
    lc="$(_bu_env_lower "$target")"
    file="$BU/.env.${lc}"
    if [[ ! -f "$file" ]]; then
        echo "Error: $file not found. Run 'bu env init $upper' first." >&2
        return 1
    fi
    _bu_env_clear
    export BU_ENV="$upper"
    # shellcheck disable=SC1090
    source "$BU/bu.sh"
}

_bu_env_reset() {
    _bu_env_clear
    # Re-source the non-env pieces so the shell still has a working
    # framework. Mirrors bu.sh's load chain but skips the env-config step.
    [[ -f "$BU/.env.host" ]] && source "$BU/.env.host"
    local _m
    for _m in "$BU/lib"/init-*.bash; do
        [[ -f "$_m" ]] && source "$_m"
    done
    unset _m
    [[ -f "$BU/alias" ]] && source "$BU/alias"
    echo "BU_ENV cleared. Run 'bu env switch <ENV>' to load one."
}

_bu_env_usage() {
    cat <<'EOF'
Usage: bu env <subcommand> [args]

Subcommands:
  list                        List configured environments (active marked *)
  switch <env>                Switch the active environment in this shell
  reset                       Clear $BU_ENV and all $BU_ENV_*; reload non-env pieces
  init <env>                  Scaffold $BU/.env.<env> from .env.example (no overwrite)
  show [<env>]                Print all schema variables and current values
                              (defaults to the active $BU_ENV)
  get <env> <var>             Print the value of <var>
  set <env> <var> <value>     Update <var>, preserving inline comments
  validate <env>              Verify .env.<env> defines every schema variable

Examples:
  bu env init acme
  bu env switch acme
  bu env show acme
  bu env get acme BU_ENV_GITHUB_ORG
  bu env set acme BU_ENV_CONTACT "support@example.com"
  bu env set acme BU_ENV_LIBS_SUBMODULES "lib-utils lib-other"
  bu env validate acme
  bu env reset
EOF
}

_bu_env_dispatch() {
    local subcmd="${1:-help}"
    [[ $# -gt 0 ]] && shift
    case "$subcmd" in
        list)              _bu_env_list "$@" ;;
        switch)            _bu_env_switch "$@" ;;
        reset)             _bu_env_reset "$@" ;;
        init)              _bu_env_init "$@" ;;
        show)              _bu_env_show "$@" ;;
        get)               _bu_env_get "$@" ;;
        set)               _bu_env_set "$@" ;;
        validate)          _bu_env_validate "$@" ;;
        -h|--help|help)    _bu_env_usage ;;
        *)
            echo "Error: unknown env subcommand: $subcmd" >&2
            _bu_env_usage
            return 1
            ;;
    esac
}

# -----------------------------------------------------------------------------
# bu() - Interactive help function for command discovery
# -----------------------------------------------------------------------------
bu() {
    local cmd="${1:-help}"

    case "$cmd" in
        help|--help|-h)
            echo "BU - Bash Utilities Framework"
            echo ""
            echo "Usage: bu <command>"
            echo ""
            echo "Commands:"
            echo "  help       Show this help message"
            echo "  list       List all available commands"
            echo "  aliases    Show all defined aliases"
            echo "  search     Search commands by pattern"
            echo "  reload     Re-source \$BU/bu.sh"
            echo "  env        Manage \$BU/.env.<env> files and the active environment"
            echo "             (subcommands: list, switch, reset, init, show, get, set, validate)"
            echo ""
            echo "All commands are standalone executables in \$BU/bin/"
            echo "Run any command with --help for usage information."
            ;;
        list)
            echo "Available BU commands..."
            echo ""
            for cmd_path in "$BU/bin"/*; do
                [[ -d "$cmd_path" || ! -x "$cmd_path" ]] && continue
                local cmd_name=$(basename "$cmd_path")
                local cmd_desc=""
                [[ -z "$cmd_desc" ]] && cmd_desc=$(grep -m1 "^# Description:" "$cmd_path" 2>/dev/null | sed 's/# Description: //')
                [[ -z "$cmd_desc" ]] && cmd_desc=$(grep -m1 "^# DESCRIPTION:" "$cmd_path" 2>/dev/null | sed 's/# DESCRIPTION: //')
                printf "  %-28s - %s\n" "$cmd_name" "$cmd_desc"
            done
            ;;
        aliases)
            echo "Defined aliases:"
            echo ""
            if [[ -f "$BU/alias" ]]; then
                grep "^alias " "$BU/alias" | sed 's/^/  /'
            else
                echo "  No alias file found"
            fi
            ;;
        reload)
            source "$BU/bu.sh"
            ;;
        search)
            local pattern="${2:-}"
            if [[ -z "$pattern" ]]; then
                echo "Usage: bu search <pattern>"
                return 1
            fi
            echo "Commands matching '$pattern':"
            ls -1 "$BU/bin" | grep -i "$pattern" | sed 's/^/  /'
            ;;
        env)
            shift
            _bu_env_dispatch "$@"
            ;;
        *)
            echo "Unknown command: $cmd"
            echo "Use 'bu help' for available commands"
            return 1
            ;;
    esac
}

# -----------------------------------------------------------------------------
# Shell functions that modify shell state (cannot be standalone executables)
# -----------------------------------------------------------------------------
#echo "BU loaded. Run 'bu help' for commands."
