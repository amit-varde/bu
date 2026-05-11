# BU — Bazinga Utils

> Developer-productivity toolkit for the terminal. Shell utilities + minimal framework that automate Git, project navigation, Python/Node setup, GitHub admin, Perforce queries, and per-organization configuration.

Licensed under [Apache-2.0](LICENSE).


---

## Table of Contents

1. [What BU is](#what-bu-is)
2. [Installation](#installation)
3. [Usage](#usage)
   - [The `bu` command](#the-bu-command)
   - [Multi-environment configuration (`bu env`)](#multi-environment-configuration-bu-env)
   - [Project navigation](#project-navigation)
4. [Utility reference](#utility-reference)
5. [Aliases](#aliases)
6. [Environment variables](#environment-variables)
7. [Architecture](#architecture)
8. [Developer guide](#developer-guide)
9. [Project layout](#project-layout)
10. [License & support](#license--support)

---

## What BU is

BU (Bazinga Utils) is a thin Bash/Zsh framework plus ~40 standalone utilities. It does three things:

1. **Puts utilities on `$PATH`** — every script in `$BU/bin` becomes a first-class command (`git-clone`, `git-update`, `pydev`, `env-check`, `prjmgt-list`, …).
2. **Parameterizes by organization** — `$BU_ENV` selects an environment-specific configuration file (`.env.<env>`) so the same scripts work across multiple GitHub orgs / Jira projects without code changes.
3. **Initializes the shell** — `bu.sh` wires up PATH, editor, NVM, Pyenv, iTerm2 integration, terminal options, project aliases, and color-coded logging in one source step.

| Task | Without BU | With BU |
|------|-----------|---------|
| Clone a repo with all submodules | `git clone --recursive git@github.com:<your-org>/foo.git` | `git-clone foo` |
| Update repo + every submodule | Multiple `git submodule` commands | `git-update -r` |
| Branch in main + every submodule | Loop manually | `git-set-branch -f my-feature` |
| Jump to project, set `$PROJECT_WORKSPACE`, open VS Code workspace | Manual | `go-foo` |
| List environment's repos with local-clone status | Web UI + manual checks | `gh-work-status` |
| Switch active environment | Edit env + reload | `BU_ENV=ACME && so` |

---

## Installation

### Prerequisites

| Tool | Required for |
|------|--------------|
| `bash` ≥ 4 or `zsh` ≥ 5 | core framework |
| `git` ≥ 2.30 | git-* utilities |
| `gh` (GitHub CLI) | gh-* utilities (authenticated: `gh auth login`) |
| `python` ≥ 3.10 + `pyenv` | pydev / pypi-* utilities |
| `p4` | Perforce utilities (only if you use P4) |

### 1. Clone

```bash
mkdir -p ~/work
cd ~/work
git clone https://github.com/amit-varde/bu.git
```

### 2. Choose an active environment

The framework requires `$BU_ENV` to be set. It selects which `.env.<env>` file is sourced. No environment configs are shipped — pick a 3-letter code for your organization and scaffold one:

```bash
bu env init <env>   # creates $BU/.env.<env> from .env.example
```

The repo ships only `.env.example` (the schema) and `.env.host` (host paths).

### 3. Add to your shell profile

Append to `~/.zshrc` (macOS default) or `~/.bashrc` (Linux):

```bash
# --- BU framework -----------------------------------------------------------
export WORK="${HOME}/work"            # parent dir for all your project checkouts
export BU="${WORK}/bu"                # BU repo location
export BU_ENV="ACME"                  # active environment (optional — pick a 3-letter code, or omit and bootstrap with `bu env init <ENV>`)
source "$BU/bu.sh"
# ----------------------------------------------------------------------------
```

### 4. Reload and verify

```bash
source ~/.zshrc        # or ~/.bashrc
bu help                # list framework commands
bu list                # enumerate every utility on $PATH
bu env show "$BU_ENV"  # confirm the active environment config
```

You should see `BU loaded. Run 'bu help' for commands.` and `$BU/bin` on `$PATH`.

---

## Usage

### The `bu` command

`bu` is a thin help/dispatch wrapper. All real work happens in standalone scripts.

| Command | Purpose |
|---------|---------|
| `bu help` | Top-level help. |
| `bu list` | Enumerate every executable in `$BU/bin` with its `# Description:` line. |
| `bu search <pattern>` | Filter `bu list` by case-insensitive substring. |
| `bu aliases` | Dump every alias defined in `$BU/alias`. |
| `bu reload` | Re-source `$BU/bu.sh` (use after editing the framework). |
| `bu env <subcmd>` | Manage `.env.<env>` files (see below). |

### Multi-environment configuration (`bu env`)

Each environment maps to one `$BU/.env.<env>` file matching the schema in `$BU/.env.example`. The schema declares scalars (`export BU_ENV_FOO=""`) and arrays (`BU_ENV_BAR=()`) — every environment file MUST define every schema variable so consumers can rely on a stable surface.

| Subcommand | Use |
|------------|-----|
| `bu env init <ENV>` | Scaffold `$BU/.env.<env>` from `.env.example` (template). Refuses to overwrite. |
| `bu env show <ENV>` | Print every schema variable + current value for the environment. |
| `bu env get <ENV> <VAR>` | Print a single value. |
| `bu env set <ENV> <VAR> <VALUE>` | Update a value, preserving inline comments and order. Refuses values containing `"`. |
| `bu env validate <ENV>` | Verify the file defines every schema variable from `.env.example`. |

```bash
# Add a new environment:
bu env init acme
bu env set ACME BU_ENV_GITHUB_ORG acme-corp
bu env set ACME BU_ENV_LIBS_SUBMODULES "lib-utils lib-other"
bu env validate ACME
BU_ENV=ACME && so   # switch shell to use it
```

### Project navigation

`bu.sh` sources `init-project-aliases.bash`, which scans `$WORK` and generates a `go-<project>` alias for every directory found there. So after `git-clone foo` into `$WORK`, you can type `go-foo` to:

1. `cd` into `$WORK/foo`
2. Set `$PROJECT_NAME` and `$PROJECT_WORKSPACE`
3. Activate the project's Python venv if one exists
4. Open the `.code-workspace` file in VS Code (when running outside an existing VS Code terminal)

| Command | Purpose |
|---------|---------|
| `prjmgt-list [filter]` | List project dirs under `$WORK`. Filter by case-insensitive substring. |
| `prjs` (alias) | `prjmgt-list` |
| `env-prjs` (alias) | `prjmgt-list "$BU_ENV_PROJECT_FILTER"` — only the active environment's projects. |
| `list-prj` (back-compat alias) | `prjmgt-list` — kept for legacy invocations. |
| `go-<project>` | Auto-generated; jumps to and initializes a project. |
| `go-bu` | Jump to `$BU` itself. |
| `dev` (alias for `open-dev-env`) | Open the `.code-workspace` for the cwd in VS Code. |

---

## Utility reference

Every utility supports `--help` (or has a `# DESCRIPTION:` header you can read with `bu list`). Below is a categorized index.

### Common libraries (sourced, not invoked)

| File | Provides |
|------|----------|
| [lib/term-colors.bash](lib/term-colors.bash) | ANSI color escapes (`$RED`, `$BGREEN`, `$INFO_COLOR`, `$RESET`, …). |
| [lib/init-logging.bash](lib/init-logging.bash) | `info`, `warn`, `err`, `debug`, `success`, `info_bold`, `bu_print`. Verbosity controlled by `$BU_VERBOSE_LEVEL` (`-1`=silent, `0`=info, `1`=+warn, `2`=+debug). Timestamps via `$BU_LOG_SHOWDATES=1`. |

### Git utilities

| Command | Purpose |
|---------|---------|
| `git-clone <repo> [dest]` | SSH-clone from `$BU_ENV_GITHUB_SSH_PREFIX` with `--recurse-submodules`. |
| `git-update [-r] [submodule…]` | Pull main; `-r` recurses into submodules; positional args limit scope. |
| `git-set-branch -f\|-b\|-e <name>` | Create feature (`-f`) / bugfix (`-b`) / existing (`-e`) branch across main + every submodule. |
| `git-checkin [-s <sub>] [msg]` | Commit identical message across main and all (or selected) submodules. |
| `git-add-submodule [-e] <repo> <path>` | Add a submodule. Default: prefix with `$BU_ENV_GITHUB_SSH_PREFIX`. `-e` for external URL. |
| `git-remove-submodule [-f] <path>` | Remove submodule + every reference (`.gitmodules`, `.git/config`, on-disk dir). |
| `git-submodule <git-args…>` | Run a git command inside every submodule. |
| `git-tag-all-repos [-a] [-p] <tag> [msg]` | Tag main + every submodule. `-a` annotated, `-p` push. |
| `git-move-tag [-p] <tag> [commit]` | Move tag to commit (default HEAD); `-p` pushes. |
| `git-install-hook-large-files [--maxmb=N]` | Install pre-commit hook blocking files > N MB (default 10). |
| `git-compare-repos <a> <b>` | Diff directory tree of two checkouts. |
| `git-get-branches [-r] [pattern]` | List branches with optional remote-only / pattern filter. |

### GitHub utilities (require authenticated `gh`)

| Command | Purpose |
|---------|---------|
| `gh-auth [repo]` | Convert HTTPS remotes to SSH; configure SSH key for GitHub. |
| `gh-setup-gpg` | Configure GPG signing key for git commits and register it with GitHub. |
| `gh-clone-all-repos [org]` | Clone every repo from an environment into the cwd. |
| `gh-status` | Tabulated status of every repo for the user/organization (default branch, last push, visibility). |
| `gh-work-status` | Cross-reference `gh-status` against `$WORK`: which repos are cloned, which branch, dirty? |
| `gh-enable-issues [owner/repo]` / `gh-disable-issues [owner/repo]` | Toggle Issues feature. |

### Python development

| Command | Purpose |
|---------|---------|
| `pydev [-s]` | Show pyenv version, interpreter, pip, venv state. `-s` = brief. |
| `pydev-install` | Install pyenv via the official installer + wire `.bashrc` / `.zshrc`. |
| `pypi-setup-project <subcmd> [args]` | Generate PyPI files: `all`, `pyproject`, `setup`, `manifest`, `package`. Pulls environment metadata from `BU_ENV_*`. |
| `pypi-validate-project [dir]` | Verify presence of `pyproject.toml`, `setup.py`, `LICENSE`, `README.md`, `MANIFEST.in`, package `__init__.py`; lint `pyproject.toml`; check Python version pin. |

### Command runners (capture output)

Output is written to `$RUN_OUT` (default `$PROJECT_WORKSPACE/run.out` or `/tmp/$USER.run.out`).

| Command | Purpose |
|---------|---------|
| `run-py <script> [args]` | Run a Python script with tee'd stdout/stderr capture. Honors `$PYTHON`. |
| `run-cmd <cmd>` | Run any shell command with tee + timing. |
| `run-make [target] [vars]` | Run `make` with capture. |

### Perforce utilities

| Command | Purpose |
|---------|---------|
| `p4-changes [path]` | Fetch P4 changelists. Honors `$P4_CHANGES_LIMIT`. |
| `p4-changes-list [-u user] [-s status]` | Tabulated changelist view. |
| `p4-tags-history [tag]` | Show history of P4 labels. |

### Project & workspace

| Command | Purpose |
|---------|---------|
| `go_project <name> [open?]` | Function (defined in `lib/init-go-projects.bash`) that backs the auto-generated `go-<project>` aliases. Pass `0` to skip VS Code. |
| `prjmgt-list [filter]` | List projects in `$WORK` with repo metadata. |
| `prjmgt-init-workspace` | Generate a minimal `.code-workspace` if missing. |
| `open-dev-env [dir]` | Find and open the first `.code-workspace` in dir (or cwd) in VS Code. |

### Environment & files

| Command | Purpose |
|---------|---------|
| `env-check <VAR>…` | Verify each var is set and non-empty; print value or error per var. Returns non-zero on first failure when piped through `||`. |
| `env-check-path [filter\|-d]` | Numbered `$PATH` listing with duplicate detection; optional substring filter. |
| `fu-dos2unix <files>` | CRLF → LF in place (uses temp file). |
| `fu-unix2dos <files>` | LF → CRLF in place. |
| `open-file <files>` | Route by extension: `.code-workspace` → VS Code, `.txt` → Sublime, `.md` → Markdown Editor, else system default. |
| `fu-split-file <file> <size>` | Split a text file at line boundaries into numbered chunks ≤ `<size>`. |
| `default-browser <chrome\|choosy\|toggle\|current>` | macOS default-browser switch (requires `defaultbrowser`). |

### Init modules (sourced by `bu.sh`)

You normally don't run these directly — they're sourced during framework load.

| Module | Sets up |
|--------|---------|
| `init-paths.bash` | Adds `~/.local/bin`, `~/bin`, MANPATH defaults. |
| `init-editor.bash` | `LANG`, `LC_ALL`, `EDITOR` (VS Code in iTerm/IDE, vim otherwise). |
| `init-nvm.bash` | Sources `nvm.sh` if installed. |
| `init-pyenv.bash` | Initializes pyenv + pyenv-virtualenv. |
| `init-iterm2.bash` | Loads iTerm2 shell integration if present. |
| `init-terminal.bash` | `unsetopt share_history` etc. |
| `init-project-aliases.bash` | Generates `go-<project>` per directory in `$WORK`. |
| `prjmgt-init-workspace` | Helper for `.code-workspace` generation. |

---

## Aliases

`$BU/alias` defines environment-agnostic aliases. Environment-specific aliases live in each `.env.<env>`.

| Category | Alias | Maps to |
|----------|-------|---------|
| Navigation | `up` | `cd ..` |
| | `go-bu` | `cd $BU` |
| Listing | `lr`, `la`, `l1` | `ls -lrt`, `ls -a`, `ls -1` |
| Viewing | `h`, `t`, `m`, `g` | `head -20`, `tail -20`, `more`, `grep -i` |
| Permissions | `lock`, `unlock`, `mkexe` | `chmod -R 700/755/755` |
| Cleanup | `clean-temp-files`, `cleanup`, `pyclean`, `pipclean`, `brewclean` | various |
| macOS | `showfiles`, `hidefiles`, `flushdns` | Finder + DNS |
| Shell reload | `so` | re-source `~/.zshrc` / `~/.bashrc` / `~/.cshrc` |
| Path/env | `chkpath`, `chkenv` | `env-check-path`, `env-check` |
| Projects | `prjs`, `env-prjs` | `prjmgt-list` and `prjmgt-list "$BU_ENV_PROJECT_FILTER"` |
| VS Code | `dev`, `code`, `vscode`, `cursor` | open in respective editors |
| Browser | `default-browser-{chrome,choosy,toggle,current}` | `default-browser` |
| Files | `o`, `fname`, `dname` | `openf`, `realpath`, `dirname $(realpath …)` |
| PyPI | `setup-pypi-prj`, `check-pypi-prj` | `pypi-setup-project`, `pypi-validate-project` |

---

## Environment variables

### Framework core

| Variable | Description | Default |
|----------|-------------|---------|
| `BU` | BU root. | Auto-detected from `bu.sh` location. |
| `BU_ENV` | Active environment (uppercase, e.g. `ACME`). Optional — bu.sh loads without it; bootstrap with `bu env init <ENV>` and `bu env switch <ENV>`. | — |
| `BU_VERBOSE_LEVEL` | Logging level: `-1` silent, `0` info, `1` +warn, `2` +debug. | `0` |
| `BU_LOG_SHOWDATES` | `1` to prefix log messages with ISO 8601 timestamp. | `0` |
| `BU_ENABLE_PRINT_SHIM` | `1` to override zsh's builtin `print` with `bu_print`. | `0` |

### Host paths (set in `.env.host`, overridable by your shell profile)

| Variable | Description | Default |
|----------|-------------|---------|
| `WORK` | Parent of all project checkouts. | `$HOME/work` |
| `DL` | Downloads. | `$HOME/Downloads` |
| `DOCS` | Documents. | `$HOME/Documents` |
| `iDrive`, `iDOC`, `iDownloads` | iCloud Drive paths (macOS only). | `$HOME/Library/Mobile Documents/...` |

### Environment config (in `.env.<env>`, all prefixed `BU_ENV_`)

| Variable | Description |
|----------|-------------|
| `BU_ENV_CODE` | Three-letter uppercase code matching `$BU_ENV` and the file suffix. |
| `BU_ENV_NAME` | Human-readable environment name (LICENSE, banners). |
| `BU_ENV_CONTACT` | Primary email. |
| `BU_ENV_COPYRIGHT_YEAR` | Embedded into generated LICENSE files. |
| `BU_ENV_GITHUB_ORG` | GitHub slug used by `gh-*` utilities. |
| `BU_ENV_GITHUB_URL` | HTTPS base, trailing slash. |
| `BU_ENV_GITHUB_SSH_PREFIX` | SSH base used by `git-clone`, trailing slash. |
| `BU_ENV_LIBS_SUBMODULES` (array) | Default lib submodules added by project init. |
| `BU_ENV_DOCS_SUBMODULES` (array) | Default doc submodules. |
| `BU_ENV_JIRA_PROJECT_KEY` | Default Jira project key. |
| `BU_ENV_JIRA_CREDENTIALS` | Path to YAML with Jira creds. |
| `BU_ENV_PROJECT_FILTER` | Substring to filter `$WORK` listings. |

### Project-scoped (set by `go_project`)

| Variable | Description |
|----------|-------------|
| `PROJECT_NAME` | Active project name. |
| `PROJECT_WORKSPACE` | Absolute path to the active project. |
| `RUN_OUT` | Capture file used by `run-*`. Default `$PROJECT_WORKSPACE/run.out`. |
| `VIRTUAL_ENV`, `PYTHONPATH`, `PYENV_ROOT` | Standard Python; consumed by `pydev`. |

### Color exports

`$BLACK` `$RED` `$GREEN` `$YELLOW` `$BLUE` `$MAGENTA` `$CYAN` `$WHITE`, bold variants `$BRED`…`$BWHITE`, semantic aliases `$INFO_COLOR` `$WARN_COLOR` `$ERR_COLOR` `$DEBUG_COLOR` `$SUCCESS_COLOR`, and `$RESET`.

---

## Architecture

### Design principles

1. **Standalone-first.** Each utility is a self-contained executable with `#!/bin/bash` (or `python`) at the top. None of them require `bu.sh` to be loaded — only the alias generation and the `bu` dispatch helper depend on it. This keeps utilities usable from cron, CI, subshells, and `xargs`.
2. **One source of truth per concern.**
   - Environment config lives in **one** place: `$BU/.env.<env>`.
   - Host paths live in **one** place: `$BU/.env.host`.
   - The schema itself lives in **one** place: `$BU/.env.example`.
3. **No global state mutation outside `bu.sh`.** Utilities that need to alter the shell (`go_project`, init modules) are explicitly sourced; everything else runs in a subprocess.
4. **Environment-parameterized, not environment-hardcoded.** A new environment = `bu env init <ENV>` + edit values. Zero code changes.
5. **Bash + Zsh parity.** Every script must run unchanged under both. This rules out `=~`, `local -A` in places, and several other Bash-only constructs (see `bu.sh` for portability examples).

### Load order — `source $BU/bu.sh`

```
   source $BU/bu.sh
        │
        ├─ 1. Detect $BU from $BASH_SOURCE / %N
        ├─ 2. Prepend $BU/bin to $PATH (idempotent)
        ├─ 3. Default BU_VERBOSE_LEVEL=0
        │
        ├─ 4. source $BU/.env.host          # WORK, DL, DOCS, iDrive
        │
        ├─ 5. If $BU_ENV is set, source $BU/.env.<lower($BU_ENV)>; else skip silently
        │     source $BU/.env.<lowercase($BU_ENV)>
        │     (every BU_ENV_* defined here)
        │
        ├─ 6. source init modules from $BU/lib (in order):
        │       init-paths.bash        → ~/.local/bin etc.
        │       init-editor.bash       → LANG, LC_ALL, EDITOR
        │       init-nvm.bash          → Node version manager
        │       init-pyenv.bash        → Python version manager
        │       init-iterm2.bash       → iTerm2 shell integration
        │       init-terminal.bash     → zsh/bash terminal opts
        │       init-go-projects.bash  → defines the go_project function
        │       init-project-aliases.bash → emits one go-<X> per dir in $WORK
        │
        ├─ 7. source $BU/alias               # generic + project aliases
        │
        ├─ 8. Define `bu env` subsystem (_bu_env_*)
        ├─ 9. Define `bu()` dispatcher
        └─10. Print "BU loaded."
```

The order is load-bearing: `.env.host` must come before `.env.<env>` (environment files reference `$WORK`); init modules must come before `init-project-aliases.bash` (which depends on `$WORK`); aliases come last so they can reference everything.

### Environment-config layer

```
$BU/
├── .env.example   ← schema-defining template; cloned by `bu env init`
├── .env.host      ← host-specific paths (sourced at runtime)
└── .env.<X>       ← user-supplied environment config (gitignored), scaffolded via `bu env init X`
```

`bu env` operates by:

1. **Schema discovery.** `_bu_env_parse_schema` greps `.env.example` for `^export BU_ENV_*=` (scalar) and `^BU_ENV_*=(` (array). The schema is whatever is in `.env.example`, period — no separate registry.
2. **Read.** `_bu_env_read_value` sources the environment file in a subshell with all `BU_ENV_*` cleared, then echoes the value. Subshell isolation prevents cross-environment contamination.
3. **Write.** `_bu_env_write_value` does targeted sed-style line rewriting so inline comments and surrounding lines are preserved. Refuses values containing `"` to keep quoting simple.
4. **Init.** `_bu_env_init` clones `.env.example` (the structural template), rewrites the header, blanks every value, and stamps `BU_ENV_CODE`. Refuses to overwrite an existing target or the `EXAMPLE` / `HOST` reserved codes.
5. **Validate.** `_bu_env_validate` greps the environment file for every schema variable and reports missing ones.

### How utilities discover config

A utility never `source`s an environment file directly. Instead it consumes the already-exported `BU_ENV_*` variables from the current shell. Example, simplified from `git-clone`:

```bash
: "${BU_ENV_GITHUB_SSH_PREFIX:?BU_ENV_GITHUB_SSH_PREFIX is unset; check $BU/.env.<env>}"
git clone --recurse-submodules "${BU_ENV_GITHUB_SSH_PREFIX}${repo}.git" "$dest"
```

This means utilities are completely environment-agnostic. Switching environments is `BU_ENV=ACME && so`.

### Logging contract

Every utility that produces user output uses `info / warn / err / debug / success` from `lib/init-logging.bash`. This buys:

- Consistent color scheme.
- Single `$BU_VERBOSE_LEVEL` knob to silence/verbose all utilities at once.
- Caller info baked into errors and debug lines (`[lineno:script]`).
- Optional `$BU_LOG_SHOWDATES=1` ISO 8601 timestamps for capture-to-file scenarios.

A utility that uses raw `echo` or hard-coded ANSI codes is a bug — file it.

### Failure model

| Layer | Failure | Behavior |
|-------|---------|----------|
| `bu.sh` | `$BU_ENV` unset | no message; framework still loads. Run `bu env list` / `bu env init <ENV>` / `bu env switch <ENV>` to bootstrap. |
| `bu.sh` | `$BU_ENV` set but `.env.<env>` missing | print `WARN:` to stderr, `unset BU_ENV`, continue loading. |
| `bu env set` | Value contains `"` | error, no write. |
| `bu env init` | Target file already exists | error, no write. |
| Utility | Required `BU_ENV_*` unset | utility errors with the variable name; no partial side effect. |
| `git-checkin`, `git-set-branch` | Submodule fails partway | stops, reports failing submodule, leaves earlier submodules in their committed state (operator must fix manually — by design, no automatic rollback). |

Recovery is always: edit the file, `bu env validate`, re-run.

### State ownership

| State | Owner | Mutator | Recovery |
|-------|-------|---------|----------|
| `$BU_ENV_*` shell vars | shell session | `bu.sh` (load) | `so` to reload. |
| `$BU/.env.<env>` files | git | `bu env set` / hand-edit | `git checkout`. |
| Project venvs | per-project | `pydev-install`, project Makefiles | `rm -rf venv && recreate`. |
| `$PATH` | shell session | `bu.sh` step 2 | `so`. |
| `go-<project>` aliases | shell session | `init-project-aliases.bash` | `so` after creating new dir in `$WORK`. |

---

## Developer guide

### Repository layout

| Path | Convention |
|------|-----------|
| `bu.sh` | Single entry point. Keep this file thin; push logic into `bin/`. |
| `bin/<name>` | One file per standalone executable, hyphen-cased name **with a recognized prefix from the [Naming conventions](#naming-conventions-enforced) table** (e.g. `git-clone`, `pydev-install`). Layout is intentionally flat — no subdirectories. Only `bin/` is on `$PATH`. |
| `lib/init-<name>` | Sourceable shell init module. No execute bit needed; `bu.sh` sources it via the `init_modules` array. |
| `lib/init-go-projects.bash` | Sourceable module defining the `go_project` function that powers `go-<project>` aliases. |
| `lib/init-logging.bash`, `lib/term-colors.bash` | Shared, sourceable libraries — logging functions and ANSI color escapes. |
| `.env.example` | Authoritative schema for environment files. Edit this when adding a new `BU_ENV_*` variable. |
| `.env.<env>` | Environment-specific config; structure mirrors `.env.example`. |
| `alias` | Generic, environment-agnostic aliases. Environment-specific aliases go in `.env.<env>`. |

### Naming conventions (enforced)

Prefixes are the **sole grouping mechanism** for `bin/`. The directory is intentionally flat (see [Why flat?](#why-flat) below), so the prefix is what tells a reader (and `check-utils-naming`) which family a script belongs to.

| Domain | Prefix | Example | Notes |
|--------|--------|---------|-------|
| Git | `git-` | `git-clone`, `git-update` | Wraps `git` plumbing/porcelain. |
| GitHub | `gh-` | `gh-status`, `gh-auth` | Requires `gh` CLI. |
| Perforce | `p4-` | `p4-changes` | Requires `p4` CLI. |
| Python dev | `pydev`, `pypi-`, `run-py` | `pydev-install`, `pypi-validate-project` | `pydev` manages venvs; `pypi-` enforces packaging compliance. |
| File utility | `fu-` | `fu-split-file`, `fu-open` | Acts on files (open, split, transform). |
| Project mgmt | `prjmgt-` | `prjmgt-list`, `prjmgt-init-workspace` | Project-scoped operations against `$WORK` (listing, workspace generation). |
| Project init | `init-` | `init-pyenv.bash`, `init-paths.bash`, `init-go-projects.bash` | **Sourced, not executed.** Live in `lib/`; wired in via the `init_modules` array in `bu.sh`. |
| Command runner | `run-` | `run-cmd`, `run-make` | Output-capturing wrappers around external commands. |
| Validator/inspector | `check-` / `env-check-` | `env-check`, `env-check-path`, `check-utils-naming` | Read-only checks; non-zero exit on failure. |
| Schema vars | `BU_ENV_` (scalar `export`, array bare) | `BU_ENV_GITHUB_ORG` | Defined in `.env.example` and every `.env.<env>`. |
| Internal helpers | `_bu_<topic>_<verb>` | `_bu_env_set` | Shell-only helpers in `bu.sh`. Never on PATH. |

**New utilities must use a recognized prefix.** If a utility doesn't fit, propose a new prefix in the PR — don't pick a generic name. Run `check-utils-naming` (alias `chkutils`) before opening the PR; it fails on any unrecognized name.

#### Grandfathered exceptions (frozen list)

The following utility predates the strict prefix rule and remains un-prefixed because renaming it would break user-facing aliases in [alias](alias) and downstream shell configs. **This list is frozen** — `check-utils-naming` allowlists exactly these names and rejects any new un-prefixed addition.

| Utility | Why kept as-is |
|---------|----------------|
| `default-browser` | Aliased as `default-browser-chrome`, `default-browser-choosy`, `default-browser-toggle`, `default-browser-current` in [alias](alias). |

#### Why flat?

`bin/` is a single flat directory by design, not by accident:

1. **PATH simplicity.** [bu.sh](bu.sh) adds exactly one entry to `PATH`: `$BU/bin`. Subdirectories would either be invisible to the shell or require recursive PATH expansion (an antipattern that breaks `type`, `which`, and tab-completion in surprising ways).
2. **Prefix-as-namespace.** The prefix already provides the grouping a directory would. `ls bin/ | grep '^git-'` is just as readable as `ls bin/git/`, and `check-utils-naming --list` renders the categorized view on demand.
3. **`bin/` vs `lib/`.** The only structural split is between executables (`bin/`, on PATH) and sourceable shell modules (`lib/`, off PATH). Within each, the layout is flat.

Do not propose subdirectorizing `bin/` or `lib/`. If grouping needs to be more visible, extend `check-utils-naming --list` or improve the prefix table above.

### Authoring a standalone utility

```bash
#!/bin/bash
# =============================================================================
# File:        bin/my-tool
# =============================================================================
# DESCRIPTION: One-line summary used by `bu list`.
#   Longer description (3–6 lines) explaining what the tool does, what state it
#   reads/writes, and any non-obvious assumptions.
# USAGE:
#   my-tool <required-arg> [--flag]
# DEPENDENCIES:
#   - lib/init-logging.bash
#   - $BU_ENV_GITHUB_ORG
# =============================================================================
set -euo pipefail

# Bootstrap $BU from the script's location (parent of bin/) if not already set.
: "${BU:=$(cd "$(dirname "$(realpath "${BASH_SOURCE[0]}")")/.." && pwd)}"
source "$BU/lib/init-logging.bash"

usage() { sed -n '2,15p' "$0" >&2; exit 64; }

[[ $# -lt 1 ]] && usage
: "${BU_ENV_GITHUB_ORG:?BU_ENV_GITHUB_ORG is unset; check \$BU/.env.<env>}"

target="$1"
info "Processing $target in $BU_ENV_GITHUB_ORG"
# ... real work ...
success "Done"
```

Then:

```bash
chmod +x bin/my-tool
bu list | grep my-tool
```

**Rules:**

1. `set -euo pipefail` (or `set -e` minimum).
2. Source `$BU/lib/init-logging.bash`. Never `echo` for user output.
3. Validate every required env var with `: "${VAR:?...}"` so failures point at the missing input.
4. Add a `# DESCRIPTION:` line — `bu list` reads it.
5. Support `-h` / `--help` if it takes any args.
6. Bash + Zsh portable. Test under both with `BU_ENV=ACME bash -c '...'` and `BU_ENV=ACME zsh -c '...'`.
7. Name must start with a recognized prefix from the [Naming conventions](#naming-conventions-enforced) table. Run `check-utils-naming` (alias `chkutils`) before opening a PR; it must exit 0.

### Authoring an init module

Init modules are sourced, not executed. They mutate the shell state.

```bash
# lib/init-foo
# Description: Initialize foo if available
[[ -z "${FOO_HOME:-}" ]] && return 0
export PATH="$FOO_HOME/bin:$PATH"
```

To wire it in, append the module name to the `init_modules` array in `bu.sh`.

### Adding a new environment-config variable

1. Edit `.env.example` — add the `export BU_ENV_NEWVAR=""` (or `BU_ENV_NEWVAR=()` for arrays) with a `# comment` above explaining its purpose.
2. Run `bu env validate <each-env>` — every existing `.env.<env>` will fail validation until updated.
3. Add the variable to every `.env.<env>` (preserve schema order).
4. Update consumers (utilities) to require it via `: "${BU_ENV_NEWVAR:?...}"`.
5. Document it in the [Environment config](#environment-config-in-envorg-all-prefixed-bu_org_) table above.

### Adding a new environment

```bash
bu env init xyz                                 # creates .env.xyz from template
bu env set XYZ BU_ENV_NAME "Xyz Corp"
bu env set XYZ BU_ENV_GITHUB_ORG xyz-corp
bu env set XYZ BU_ENV_GITHUB_SSH_PREFIX "git@github.com:xyz-corp/"
# ... continue for every BU_ENV_* ...
bu env validate XYZ
BU_ENV=XYZ && so                                # activate
```

### Testing

There's no formal test runner in BU; utilities are validated by:

1. `bu env validate <env>` — schema completeness.
2. `bu list` — every utility loads without error.
3. Direct invocation with `--help`.
4. CI is expected at the consumer level (per-project), not at the BU level.

If you want to add tests, place them under `tests/` (gitignored entry already exists for ephemera; commit deliberately).

### Style — operational rules in force

This project follows the global rules in `~/.claude/CLAUDE.md`. Highlights that apply to BU contributors:

- **Production bias.** Every utility must work non-interactively, in CI, with `set -e`.
- **Automation first.** Manual instructions in this README should be backed by a script that does the same thing.
- **Source-of-truth discipline.** GitHub remotes come from `BU_ENV_GITHUB_*`; never hardcode.
- **No silent assumptions.** Validate inputs and env vars at the top of every utility.
- **Naming consistency.** Match the table above. Inconsistencies are bugs.

---

## Project layout

```
bu/
├── bu.sh                    # framework loader (source this)
├── alias                    # generic aliases (sourced by bu.sh)
├── .env.example             # schema for environment config files
├── .env.host                # host-specific paths (WORK, DL, DOCS, iDrive)
├── README.md                # you are here
├── LICENSE                  # Apache-2.0
├── CONTRIBUTING.md
├── bin/                     # standalone executables (only dir on $PATH)
│   ├── git-*                #   Git utilities
│   ├── gh-*                 #   GitHub CLI utilities
│   ├── p4-*                 #   Perforce utilities
│   ├── pydev*, pypi-*       #   Python dev / PyPI packaging
│   ├── run-*                #   Output-capturing command runners
│   ├── env-check, env-check-path
│   ├── fu-open, fu-split-file, fu-dos2unix, fu-unix2dos
│   ├── prjmgt-list, prjmgt-init-workspace
│   └── default-browser
└── lib/                     # sourceable shell modules (off $PATH)
    ├── logging.bash         #   logging functions (info/warn/err/debug/success)
    ├── term-colors.bash     #   ANSI color escapes
    ├── init-*               #   shell init modules (sourced by bu.sh)
    └── init-go-projects.bash     #   defines go_project function (sourced by bu.sh)
```

---

## License & support

Apache-2.0. See [LICENSE](LICENSE).

For questions or contributions, see [CONTRIBUTING](CONTRIBUTING.md) or open an issue at https://github.com/amit-varde/bu/issues.
