# Env Alias

[![PyPI](https://img.shields.io/pypi/v/env-alias.svg)](https://pypi.org/project/env-alias/)
[![Python](https://img.shields.io/pypi/pyversions/env-alias.svg)](https://pypi.org/project/env-alias/)
[![Tests](https://github.com/threatpatrols/env-alias/actions/workflows/project-tests.yml/badge.svg?branch=main)](https://github.com/threatpatrols/env-alias/actions/workflows/project-tests.yml)
[![Docs](https://github.com/threatpatrols/env-alias/actions/workflows/docs.yml/badge.svg?branch=main)](https://github.com/threatpatrols/env-alias/actions/workflows/docs.yml)
[![License](https://img.shields.io/badge/license-BSD--2--Clause-green.svg)](https://github.com/threatpatrols/env-alias/blob/main/LICENSE)

Env Alias is an environment variable swiss-army-knife that lets you load complex collections of environment
variables from a variety of sources **only when you need them**, reducing the risk of working with sensitive values.

It loads values from local files, http(s) URLs, shell `exec` output, KeePass databases, Ansible Vault files, and SOPS-encrypted files — in
**JSON**, **YAML**, **TOML**, **dotenv (`.env`)**, **Plaintext** and **INI** formats — and exports them into your
shell as a one-shot sourced command (or injects them ephemerally into a single command via `--run`). Values are
fetched lazily, on demand, when you invoke the alias, so secrets are never loaded until you actually use them.

## Features

* **Data sources:** local files, `http(s)` URLs, `<getpass>`, `<stdin>`, KeePass, Ansible Vault, SOPS (`sops: true`), and stdout from `exec`.
* **Content formats:** JSON, YAML, TOML, dotenv (`.env`), INI, and plaintext.
* **Selectors:** dot, slash, and bracket paths for JSON/YAML/TOML; exact key names for dotenv; `<section>.<option>` for INI; line numbers for plaintext.
* **Shell targets:** Bash/Zsh (default) and Fish (`--shell fish`).
* **Ephemeral execution & teardown:** `--run <file.yml>... -- <command>` injects exported variables into a single child command without exporting them to your interactive shell; `--unset <file.yml>...` emits `unset` / `set -e` statements.
* **Static validation & inspection:** `--check <file.yml>...` validates definitions without fetching secrets or running `exec`; `--list <file.yml>...` inspects variable names and source types.
* **Safety & policy flags:** `--safe-alias` preserves non-zero exit codes in aliases; `--no-exec` refuses `exec` entries; `--https-only` and `--block-private-ips` harden remote URL fetches.
* **Per-run caching & fallbacks:** repeatable sources (and multi-entry KeePass `.kdbx` files) are fetched/unlocked once per run; `default` and `optional: true` handle missing optional values cleanly.
* **Ansible Vault Password File helper:** generates the executable password-file arrangement Ansible expects.
* **`env:NAME` references & `template`:** reuse one whole value with `env:NAME`, or compose multiple variables safely with `template: "...{VAR}..."`.
* **Internal-only values:** `name: null` suppresses normal export to the calling shell while retaining the value for later definitions in the same run.
* **`exec` support:** run prerequisite or startup commands as part of a definition.
* **Terminal-only messages:** `value_to: <stderr>` writes to the terminal without polluting stdout.
* **`--debug` output:** written to STDERR; treat it as sensitive because it can contain secret material.
* **Multi-file invocation:** define many lazy aliases with one command.
* Easy installation from PyPI.

## Installation

Requires Python 3.10 or later.

```shell
pipx install env-alias
```

(Plain `pip install env-alias` works too.)

## How it works

1. **Alias definition phase** — you add a line to `.bash_aliases` / `.bashrc`. At shell startup `env-alias` prints
   one or more shell `alias` commands, which your shell sources. The aliases are lightweight placeholders — they do
   **not** load any secrets yet.
2. **Invocation phase** — when you actually run an alias (e.g. type `env-awesome`), it shells out to
   `env-alias --generator <file>`, which resolves the values and prints `export "VAR"='value'` lines that your shell
   sources. This is where the real (possibly slow, network/secret-fetching) work happens.

Because a child process can never modify your current shell, the command must be **sourced**:

```shell
source <(env-alias ...)
# equivalent:
eval "$(env-alias ...)"
```

## How values are generated

Env Alias definition files are YAML format files that define how the value for each environment variable is
generated.

* All Env Alias definition files MUST have an `env-alias` top-level root.
* Environment variable names are defined by their key name, or their `name` attribute.
* Each environment-variable definition uses attributes that define how their values are generated or obtained.

Most definitions use exactly one of `source`, `exec`, `value`, or `template`. For ordinary file, HTTP(S), and
`exec` content, generation follows three steps:

1. **Acquire content** from a local file, HTTP(S) URL, or command stdout.
2. **Parse content** as JSON, YAML, TOML, dotenv (`.env`), INI, or plaintext.
3. **Select one value** with a JSON/YAML/TOML path, a dotenv key name, an INI `<section>.<option>`, or a plaintext line number.

Direct `value`, `<stdin>`, and `<getpass>` definitions return raw values. KeePass uses its selector as
an entry/attribute lookup, while Ansible Vault and password-file support are special cases.

Definitions are evaluated top-to-bottom. An `env:NAME` reference first reads the process environment,
then a value generated by an earlier definition, so put a value-producing definition before its consumer.

## Quick start

```shell
# one alias, name inferred from the filename
source <(env-alias ~/projects/awesome/env-awesome-vars.yml)

# one alias, explicit name (only one file may follow an explicit name)
source <(env-alias awesome-envvars ~/projects/awesome/env-awesome-vars.yml)

# MANY projects in one line — one alias per file, each lazy-loaded
source <(env-alias \
  ~/.config/env-alias/env-proj-a.yml \
  ~/.config/env-alias/env-proj-b.yml \
  ~/.config/env-alias/env-proj-c.yml)

# Or match with a quoted glob pattern
source <(env-alias '~/.config/env-alias/env-*.yml')

# Fish shell (~/.config/fish/config.fish)
env-alias --shell fish '~/.config/env-alias/env-*.yml' | source

# Run a single command with ephemeral secrets (nothing exported to your shell; globs supported)
env-alias --run '~/.config/env-alias/env-prod*.yml' -- terraform plan

# Preserve non-zero exit codes in Bash/Zsh aliases and disable exec
source <(env-alias --safe-alias --no-exec '~/.config/env-alias/env-*.yml')

# Tear down exported variables when finished
source <(env-alias --unset ~/projects/awesome/env-awesome-vars.yml)

# Validate or inspect definitions without fetching secrets or running exec
env-alias --check '~/.config/env-alias/env-*.yml'
env-alias --list ~/projects/awesome/env-awesome-vars.yml
```

The multi-file form is recommended when you have many definitions: it collapses many `env-alias` process startups
into one, while each emitted alias still lazily loads only its own file.

## Example definition

```yaml
env-alias:

  MYPROJECT_KEEPASS_FILE:
    name: null                 # internal only — not exported
    exec: 'root="$(git rev-parse --show-toplevel)" && printf "%s/secrets/myproject-keepass.kdbx" "$root"'

  MYPROJECT_KEEPASS_PASSPHRASE:
    source: "<getpass>"        # prompt the user (getpass) when run
    override: false            # don't re-prompt if already set

  MYPROJECT_ANSIBLE_VAULT_PASSWORD:
    name: null
    source: "env:MYPROJECT_KEEPASS_FILE"
    selector: "myproject-name/ansible-vault-entry-name:Password"
    keepass_password: "env:MYPROJECT_KEEPASS_PASSPHRASE"

  ANSIBLE_VAULT_PASSWORD_FILE:
    ansible_vault_password: "env:MYPROJECT_ANSIBLE_VAULT_PASSWORD"
    ansible_vault_password_file: true   # render an Ansible Vault password file

  AWS_SECRET_ACCESS_KEY:
    source: "env:MYPROJECT_KEEPASS_FILE"
    selector: "myproject-name/aws-entry-name:Password"
    keepass_password: "env:MYPROJECT_KEEPASS_PASSPHRASE"

  AWS_ACCESS_KEY_ID:
    source: "env:MYPROJECT_KEEPASS_FILE"
    selector: "myproject-name/aws-entry-name:Username"
    keepass_password: "env:MYPROJECT_KEEPASS_PASSPHRASE"
```

`MYPROJECT_KEEPASS_PASSPHRASE` is prompted for via `getpass` but only if not already set (`override: false`), then
used to open the KeePass file so the AWS credentials and Ansible Vault password can be selected. The passphrase is
exported so it can be reused in the current shell; run `unset MYPROJECT_KEEPASS_PASSPHRASE` when finished.

By naming your aliases with an easy-to-remember prefix such as `env-`, they group together for shell
**tab-completion**.

## CLI Reference

| Flag | Purpose |
| --- | --- |
| `(default)` | Emit shell `alias` definition(s) for one or more definition files (use `--safe-alias` to preserve non-zero exit codes in Bash/Zsh). |
| `--generator <file>` | Evaluate a definition file immediately and print `export` / `set -gx` commands to stdout. |
| `--run <file>... -- <cmd>` | Inject resolved variables ephemerally into a single child command without modifying your interactive shell; returns the child's exit code. |
| `--unset <file>...` | Emit `unset` (or Fish `set -e`) commands for all variables exported by the file(s). |
| `--check <file>...` | Static validation of schema, selectors, variable names, local files, and external binaries (no prompts, no `exec`). Supports `--no-exec` and `--https-only`. |
| `--list <file>...` | Inspect exported variable names and source types without evaluating secrets. |
| `--shell <bash\|zsh\|fish>` | Target shell syntax (default `bash`; works for Zsh too). |
| `--no-exec` | Refuse all `exec:` definitions across `--generator`, `--run`, `--check`, and emitted aliases. |
| `--https-only` / `--block-private-ips` | Harden remote HTTP(S) source fetches against cleartext HTTP and private/loopback/metadata IPs. |
| `--debug` | Emit verbose diagnostics to stderr (also enabled via `ENVALIAS_DEBUG=true\|yes\|enable\|on`; set `NO_COLOR=1` to disable ANSI colors). |
| `--version` | Print installed `env-alias` version and exit. |

Exit codes: `0` on success, `1` on validation/runtime error, `130` on `Ctrl-C`, or the child command's exit status under `--run`.

## What's next

* [Definition attributes](definition-attributes/source.md) — every attribute explained.
* [Extended Examples](examples/terraform-aws-project.md) — real-world setups, each tagged with the definition attributes they use.
* [Troubleshooting](troubleshooting.md) — common issues and fixes.
* [Security](security.md) — threat model and best practices.
* [Development](development.md) — building and testing with the Makefile/uv toolchain.
