# Security

## Threat Model

Env Alias is a **local developer tool** — it runs on your machine, in your shell session, to load
environment variables. The primary security consideration is that definition files (YAML) can
instruct env-alias to execute arbitrary shell commands.

### Trust Boundary

| Input | Trusted? | Risk |
|-------|----------|------|
| Definition file you authored | ✅ Yes | None — you wrote it |
| Definition file from team repo | ⚠️ Conditional | Any contributor can inject `exec` commands |
| Definition file from external source | ❌ No | **Arbitrary code execution** |

### Attack Vectors

1. **Malicious `exec` attribute** — String `exec` values run `subprocess.Popen(cmd, shell=True)`
   (argv-list `exec` values run with `shell=False`, and `--no-exec` disables `exec` entirely).
   A malicious definition file can execute arbitrary commands on your machine.

2. **Secrets in environment variables** — Values are available in Env Alias's process while generation
   runs. Normal definitions are then exported into the calling shell and inherited by child processes.
   `name: null` avoids that normal caller-shell export, but does not stop Env Alias or a child `exec`
   process from using the value during the run.

3. **Ansible Vault password-file helper** — `ansible_vault_password_file: true` creates or reuses an
   executable script inside a user-private `0700` subdirectory of the system temporary directory
   (e.g. `/tmp/env-alias-<uid>/...`) with `0o700` permissions and ownership checks. Its path is derived
   from the password, it is not removed automatically, and a generated environment variable containing
   the password is exported so the script can supply it to Ansible.

4. **Debug output can reveal secrets** — Running env-alias with `--debug` (or the `ENVALIAS_DEBUG`
   env var) writes verbose diagnostics to **stderr**, including source paths, selectors and, in some
   paths, command lines. Known secret values are replaced with `<redacted>`, and URL userinfo, query
   strings, and fragments are masked automatically before logging or error reporting. However:
   - very short secrets (`len(value) <= 2`) are **not** redacted, and
   - an `exec:` command line containing a secret substituted via shell syntax or an unregistered
     `env:` value may be logged before that secret has been registered for redaction.
   Treat `--debug` output as sensitive — do not paste it into issue trackers or chat.

## Mitigations

* **Never use untrusted definition files.** Do not pipe remote content into env-alias.
* **Use `--no-exec` for shared or semi-trusted files.** `--no-exec` refuses all `exec:` definitions
  in `--generator`, `--run`, `--check`, and emitted aliases; `optional: true` and `default:` cannot
  bypass it.
* **Prefer argv-list `exec:`** (`exec: ["cmd", "arg1"]`, `shell=False`) over string `exec:` when
  invoking a single executable without shell features.
* **Use `--https-only` and `--block-private-ips`** when loading remote HTTP(S) sources in sensitive
  environments to block cleartext HTTP and private/loopback/link-local targets (such as `169.254.169.254`).
* **Use `--safe-alias` in Bash/Zsh** so failed loads return non-zero instead of being masked by
  `source <(...)`.
* **Review definition files in code review** — treat `exec:` lines with the same scrutiny as
  shell scripts.
* **Prefer ordinary local or HTTP(S) `source` values over `exec`** when you only need data. They do
  not run a user-supplied command.
* **Set restrictive file permissions** on definition files containing sensitive commands.
* **Prefer `--run` for high-privilege commands** (`env-alias --run prod.yml -- terraform plan`) so
  secrets are injected only into the child command and never exported to your interactive shell.
* **Use `--check` / `--list` to inspect unfamiliar files** before running them — neither executes
  `exec:` commands nor fetches secrets.
* **Use `name: null`** for sensitive intermediate values to suppress a normal export to the calling
  shell.
* **Do not use `value_to: <stderr>` for secrets.** STDERR may be captured by terminals, CI, or logs.
* **Be careful with `--debug` / `ENVALIAS_DEBUG`** on shared or captured terminals — stderr may
  contain secret material (see attack vector 4).

## Reporting Security Issues

Do not report vulnerabilities in a public issue. Email
[contact@threatpatrols.com](mailto:contact@threatpatrols.com) with `security: env-alias` in the subject
and enough detail to reproduce the problem safely.
