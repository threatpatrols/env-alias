# Env Alias

[![PyPI](https://img.shields.io/pypi/v/env-alias.svg)](https://pypi.org/project/env-alias/)
[![Python](https://img.shields.io/pypi/pyversions/env-alias.svg)](https://pypi.org/project/env-alias/)
[![Tests](https://github.com/threatpatrols/env-alias/actions/workflows/project-tests.yml/badge.svg?branch=main)](https://github.com/threatpatrols/env-alias/actions/workflows/project-tests.yml)
[![Docs](https://github.com/threatpatrols/env-alias/actions/workflows/docs.yml/badge.svg?branch=main)](https://github.com/threatpatrols/env-alias/actions/workflows/docs.yml)
[![License](https://img.shields.io/badge/license-BSD--2--Clause-green.svg)](https://github.com/threatpatrols/env-alias/blob/main/LICENSE)

Authored and maintained by **[Threat Patrols Pty Ltd](https://github.com/threatpatrols)**.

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
* **Ephemeral execution & teardown:** `--run <file.yml>... -- <command>` injects exported vars into a single command without polluting your interactive shell; `--unset <file.yml>...` emits `unset` / `set -e` statements.
* **Static validation & inspection:** `--check <file.yml>...` validates definitions without fetching secrets or running `exec`; `--list <file.yml>...` inspects variables and source types.
* **Safety & policy flags:** `--safe-alias` preserves non-zero exit codes in generated Bash/Zsh/Fish aliases; `--no-exec` refuses `exec` entries; `--https-only` and `--block-private-ips` restrict remote URL fetches.
* **Per-run source caching:** repeatable `local`, `remote`, `sops`, `ansible_vault`, and multi-entry KeePass `.kdbx` sources are fetched/unlocked once per run.
* **Fallbacks & optional entries:** `default` provides a literal or `env:` fallback; `optional: true` skips failing definitions with a warning.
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

There are two phases:

1. **Alias definition phase** — you add a line to `.bash_aliases` / `.bashrc`. When a new shell starts, `env-alias`
   prints one or more shell `alias` commands, which your shell sources. The aliases are lightweight placeholders —
   they do **not** load any secrets yet.
2. **Invocation phase** — when you actually run an alias (e.g. type `env-awesome`), it shells out to
   `env-alias --generator <file>`, which resolves the values and prints `export "VAR"='value'` lines that your
   shell sources. This is where the real (possibly slow, network/secret-fetching) work happens.

Because a child process can never modify your current shell, the command must be **sourced**. The standard wrapper is:

```shell
source <(env-alias ...)
# equivalent:
eval "$(env-alias ...)"
```

## Usage — `.bash_aliases`

### One alias, name inferred from the filename

```shell
source <(env-alias ~/projects/awesome/env-awesome-vars.yml)
```

This defines the alias `env-awesome-vars` (from the filename — note **hyphens are fine**), which when run loads the
environment defined in `env-awesome-vars.yml`.

### One alias, explicit name

```shell
source <(env-alias awesome-envvars ~/projects/awesome/env-awesome-vars.yml)
```

Defines the alias `awesome-envvars`. An explicit alias name may be followed by **only one** definition file.

### Many projects — one line, one alias per file

If you have ~20 project definition files, don't launch 20 `env-alias` processes at shell startup. Pass them all at
once — env-alias emits **one alias per file**, each lazily loading only its own file:

```shell
source <(env-alias \
  ~/.config/env-alias/env-proj-a.yml \
  ~/.config/env-alias/env-proj-b.yml \
  ~/.config/env-alias/env-proj-c.yml)
```

You can also pass a file pattern (glob). **Quote it** so the shell hands the pattern to env-alias,
which expands it itself (with a warning and exit 0 when nothing matches):

```shell
source <(env-alias '~/.config/env-alias/env-*.yml')
```

One process at shell startup defines `env-proj-a`, `env-proj-b` and `env-proj-c` as independent lazily-loaded
aliases. This is the recommended pattern when you have many definitions.

### Tab-completion

Name your aliases with a common prefix such as `env-` so they group together for shell **tab-completion**.

### Fish shell

Pass `--shell fish` in `~/.config/fish/config.fish` to emit Fish `alias` and `set -gx` syntax:

```fish
env-alias --shell fish '~/.config/env-alias/env-*.yml' | source
```

### Ephemeral single-command execution (`--run`) & session teardown (`--unset`)

Inject resolved variables into a single child command without exporting them into your persistent shell (globs are supported; internal `name: null` values are never passed to the child):

```shell
env-alias --run '~/.config/env-alias/env-prod*.yml' -- terraform plan -out=tfplan
```

Generate shell `unset` (or Fish `set -e`) statements to clear variables loaded from a definition file:

```shell
source <(env-alias --unset ~/.config/env-alias/env-prod.yml)
```

### Safe exit-code propagation (`--safe-alias`)

In Bash/Zsh, `source <(env-alias --generator ...)` masks non-zero exit codes from `env-alias`. Pass `--safe-alias` to wrap the emitted alias so failures return non-zero without polluting your shell:

```shell
source <(env-alias --safe-alias --no-exec '~/.config/env-alias/env-*.yml')
```

### Validate and inspect definitions (`--check` / `--list`)

Validate YAML, schemas, and `env:` ordering — or inspect defined variables and source types — without prompting, fetching secrets, or executing `exec:` commands:

```shell
env-alias --check '~/.config/env-alias/env-*.yml'
env-alias --list ~/.config/env-alias/env-prod.yml
```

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

## Definition attributes

Each definition uses a small set of attributes to describe how its value is generated. See
[the documentation](https://threatpatrols.github.io/env-alias/) for full detail:

| Attribute | Purpose |
|-----------|---------|
| `source` | Read a local file or HTTP(S) URL; `<getpass>`, `<stdin>`, and `env:VAR` are special sources |
| `parser` | Explicitly use `yaml`/`yml`, `json`, `toml`, `dotenv`, `ini`, `text`, or `none`; omitted content types are inferred |
| `selector` | Select a scalar from structured content (dot/slash/bracket, escaped, or list form), or a one-based line number from plaintext |
| `name` | Override the exported env-var name; `null` suppresses export to the calling shell |
| `value` | Set a direct literal value (scalars coerced to string) or a whole-value `env:VAR` reference |
| `default` | Fallback value (literal, scalar, or `env:VAR`) used if resolution fails |
| `optional` | Skip a failing definition with a warning instead of aborting the run (default `false`) |
| `template` | Compose a string from `{VAR}` placeholders (single-pass; `{{`/`}}` for literal braces) |
| `exec` | Run a command (string with `shell=True` or argv list with `shell=False`); use its stdout as content |
| `exec_timeout` | Override the default 60-second timeout for an `exec` definition |
| `override` | Whether to overwrite an existing env value (default `true`) |
| `keepass_password` | Password to open a Keepass `.kdbx` source |
| `ansible_vault_password` | Password for an Ansible Vault file |
| `ansible_vault_password_file` | Render an Ansible Vault password file |
| `sops` | Decrypt a SOPS-encrypted local `source` file via `sops --decrypt` |
| `value_to` | Also write a resolved value to `<stderr>`; combine with `name: null` for a terminal-only message |

## Debugging

Add `--debug` to see verbose diagnostics on STDERR:

```shell
source <(env-alias --debug env-awesome-vars.yml)
```

Note: `--debug` output can contain secret material — treat it as sensitive.

## Common issues & troubleshooting

* **Aliases not defined?** You must `source` (or `eval`) the output — a bare command only prints it.
* **`Empty or malformed definitions root 'env-alias'`** — your file's `env-alias:` key is empty/null. Add entries.
* **`keepassxc-cli` / `ansible-vault` not found** — install the respective binary and add it to `PATH`.
* See [Troubleshooting](https://threatpatrols.github.io/env-alias/troubleshooting/) for more.

## Security

**The `exec` attribute runs arbitrary shell commands (`shell=True`).** A malicious definition file can run any
command on your machine. Only use definition files you wrote or audited. See
[the security documentation](https://threatpatrols.github.io/env-alias/security/) for the full threat model.

## Project

* Docs — [threatpatrols.github.io/env-alias](https://threatpatrols.github.io/env-alias)
* PyPI — [pypi.org/project/env-alias](https://pypi.org/project/env-alias/)
* GitHub — [github.com/threatpatrols/env-alias](https://github.com/threatpatrols/env-alias)

This project is maintained by Threat Patrols Pty Ltd at `github.com/threatpatrols/env-alias` (originally `github.com/ndejong/env-alias`).
