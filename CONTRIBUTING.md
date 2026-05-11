# Contributing to BU

Thanks for your interest. BU is a small, opinionated developer-productivity
toolkit; contributions are welcome but the project favors stability over
breadth.

## Reporting issues

File issues at https://github.com/amit-varde/bu/issues. Please include:

- OS and shell (`uname -a`, `bash --version` or `echo $ZSH_VERSION`)
- The exact command run and its full output
- Contents of `bu env show "$BU_ORG"` if the issue is org-config related (redact secrets)

## Local setup

```bash
git clone https://github.com/amit-varde/bu.git ~/work/bu
export WORK="$HOME/work"
export BU="$WORK/bu"
export BU_ORG="ACME"            # pick your own 3-letter code
source "$BU/bu.sh"               # will fail until you scaffold an org file
bu env init acme                 # creates $BU/.env.acme from .env.example
# edit $BU/.env.acme, then:
source "$BU/bu.sh"
```

Org config files (`.env.<org>`) are gitignored. Only `.env.example` (the
schema) and `.env.host` (host paths) are tracked.

## Coding rules

1. **Standalone-first.** Each utility under `utils/` must run without sourcing
   `bu.sh`. No utility may `source` an org file directly — consume already-
   exported `BU_ORG_*` variables.
2. **Bash + Zsh portable.** Avoid `=~`, `local -A`, and other Bash-only
   constructs. Test under both:
   ```bash
   BU_ORG=ACME bash -c '<your command>'
   BU_ORG=ACME zsh  -c '<your command>'
   ```
3. **`set -euo pipefail`** at the top of every shell utility.
4. **Use `lib/logging.bash`** (`info`, `warn`, `err`, `debug`,
   `success`) for all user-facing output. No raw `echo` for status messages.
5. **Validate required env vars** at the top with `: "${VAR:?...}"`.
6. **`# DESCRIPTION:` header** on every utility — `bu list` reads it.
7. **No org-specific strings in tracked files.** Anything specific to a
   single organization belongs in that org's `.env.<org>` file.
8. **No author lines, no dated TODO comments** in committed code.

## Adding a new `BU_ORG_*` variable

1. Add it to `.env.example` (with a comment explaining purpose).
2. Run `bu env validate <each-org>` locally — every existing local
   `.env.<org>` will fail until updated.
3. Update consumers with `: "${BU_ORG_NEWVAR:?...}"`.
4. Document it in the README "Org config" table.

## Pull requests

- One logical change per PR.
- Keep `bu.sh` thin — push logic into `utils/`.
- Update README sections affected by the change.
- Run `bu list` and `bu env validate <your-org>` before pushing.

## License

By contributing, you agree that your contributions are licensed under the
Apache-2.0 License (see [LICENSE](LICENSE)).
