# Common Issues

## Aliases are not defined when the shell starts

`source <(env-alias file.yml)` must be executed in a **sourced** context (`.bash_aliases`, `.bashrc`, or a terminal).
If you run it as a plain command the aliases are only printed, not installed. Use either form:

```shell
# Bash / Zsh
source <(env-alias env-awesome.yml)
# or
eval "$(env-alias env-awesome.yml)"

# Fish
env-alias --shell fish env-awesome.yml | source
```

Remember: the `source <( ... )` / `eval "$( ... )"` (or `| source` in Fish) wrapper is **required** —
a child process cannot define aliases or set env vars in your current shell. If you only need the
variables for one command, use `env-alias --run env-awesome.yml -- <command>` instead.

## "Empty or malformed definitions root 'env-alias'"

Your definition file's `env-alias:` key has no entries, or resolves to an empty/null value. For example a file that
contains only:

```yaml
env-alias:
```

parses with a null root and is rejected. Add at least one definition. A truly empty file (no `env-alias:` key at
all) reports "Unable to locate top-level definitions root 'env-alias'".

## "Unable to locate required binary 'keepassxc-cli'" / "'ansible-vault'" / "'sops'"

KeePass, Ansible Vault, and SOPS sources require the `keepassxc-cli`, `ansible-vault`, and `sops`
executables respectively. Install them and ensure they are on `PATH`.

## Remote (`http` / `https`) sources fail

* The URL scheme must be `http://` or `https://`. Other schemes — as well as redirects to disallowed schemes or `https://` → `http://` downgrades — are rejected outright.
* Pass `--https-only` to reject cleartext `http://` sources, or `--block-private-ips` to reject loopback, private, and link-local (cloud metadata) addresses.
* Responses are limited to a **10 MB** maximum.
* The HTTP (GET) timeout is **30 seconds**.
* A non-UTF-8 body may fail to decode.

## "Invalid alias name …"

Alias names (unlike environment variable names) may contain hyphens, e.g. `env-awesome-vars`. The name must still
start with a letter or underscore and contain only letters, digits, underscores and hyphens. When an explicit alias
name is given, only **one** definition file may follow it — pass multiple files without an explicit alias so each
file's name is inferred:

```shell
# valid: one alias per file, inferred names
source <(env-alias env-a.yml env-b.yml env-c.yml)

# error: explicit alias + multiple files is ambiguous
source <(env-alias myalias env-a.yml env-b.yml)
```

## `source <(...)` exits 0 even when `env-alias` fails

In Bash/Zsh, `source <(env-alias --generator file.yml)` ignores the exit status of the command inside
process substitution. Generate your alias with `--safe-alias`:

```shell
source <(env-alias --safe-alias env-awesome.yml)
```

`--safe-alias` captures output first, checks the exit code, and returns non-zero without evaluating
anything on failure.

## `--debug` shows unexpected/redacted output

`--debug` (or `ENVALIAS_DEBUG=true`) writes verbose diagnostics to **stderr**, including source paths, selectors
and rendered command lines. Known secret values are shown as `<redacted>`, but very short secrets (2 chars or less)
are not, and an `exec:` command line may embed a literal secret or shell-expanded `$VAR` that was not registered for
redaction. Treat `--debug` output as sensitive — see [Security](security.md).

## A structured source says a selector is required

`json`, `yaml`, `toml`, `dotenv`, and `ini` content must use a `selector`. JSON/YAML/TOML selectors
use dot, slash, or bracket paths; dotenv selectors use the exact key name; INI selectors use
`<section>.<option>`. If you need the complete raw file instead, set `parser: none` and omit the
selector.

## Checking a definition file before running it

Run `env-alias --check <file.yml>` to catch schema errors, invalid variable names, forward `env:` or
`template` references, missing/malformed selectors, missing local source files, or missing
`keepassxc-cli`/`ansible-vault`/`sops` binaries without prompting or executing `exec:` commands. Run
`env-alias --list <file.yml>` to inspect which variables a file exports.

## `value_to: <stdout>` fails with a "removed" error

`value_to: <stdout>` was **removed in 0.7.0**. env-alias's stdout is always sourced by your shell
(`source <(env-alias ...)`), so writing a raw value there meant it was executed as shell code — broken output, and
a command-execution risk if the value contained shell syntax. A definition using `<stdout>` / `<STDOUT>` now fails
with an error that tells you to use `value_to: <stderr>` instead. Change:

```yaml
value_to: "<stdout>"   # removed
```
to
```yaml
value_to: "<stderr>"   # writes the same content to the terminal, safely
```

`value_to: <stderr>` works under `source <(...)` because stderr is never consumed by the shell.

## An `exec:` command fails with a nonzero exit

String `exec:` commands run via the shell (`shell=True`), while argv-list `exec: ["cmd", ...]` commands run directly
with `shell=False`. A nonzero exit code aborts the run and prints the captured stdout/stderr (truncated) unless
`default:` or `optional: true` is set on the definition (policy errors from `--no-exec` always abort). Use `--debug`
to see exactly which command ran. Remember `exec` runs **arbitrary commands** — only run definition files you trust
(see [Security](security.md)).

## Tests need network or external binaries

`make test` excludes tests marked `network` and `slow`. Use `make test-all` to include them. The
KeePass, Ansible Vault, and SOPS integrations need `keepassxc-cli`, `ansible-vault`, and `sops` on
`PATH`; install those tools when you need to exercise the integrations locally.
