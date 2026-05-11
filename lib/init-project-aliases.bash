#!/usr/bin/env bash
# =============================================================================
# File: lib/init-project-aliases.bash
# Description: Generate project aliases for directories in WORK
# =============================================================================
# This script generates dynamic shell aliases for all projects found in the
# $WORK directory. Each project directory gets an alias in the form:
#   go-<project_name>
#
# This allows quick navigation to and initialization of any project in WORK.
#
# USAGE: source init-project-aliases.sh
#
# ALIASES GENERATED:
#   go-<project_name>    Navigate to and set up <project_name>
#
# ENVIRONMENT VARIABLES:
#   $WORK    Directory containing project subdirectories (optional)
#
# =============================================================================

# Generate aliases for all projects in the WORK directory
gen_project_aliases() {
    # Process WORK directory if it exists
    if [[ -n "${WORK:-}" ]] && [[ -d "$WORK" ]]; then
        for dir in "$WORK"/*/; do
            [[ -d "$dir" ]] || continue
            local project_name=$(basename "$dir")
            alias "go-$project_name"="go_project $project_name 1"
        done
    fi
}

# Generate project aliases on load
gen_project_aliases
