# AGENTS.md — env-alias

> Shared Threat Patrols engineering rules and skills live in `../agents-home/AGENTS.md` and `../agents-home/.agents/` (never create a local `.venv`; `_dev/` is off-limits).

## What this project is

`env-alias` (`threatpatrols/env-alias`) is a CLI utility that reads a YAML *definitions file* and emits shell `export` statements on **stdout**, intended to be consumed as:

```shell
alias "myenv"="source <(env-alias --generator ~/myenv.yml)"
```

Values are sourced from local files, HTTP(S) URLs, shell commands, stdin/getpass prompts, KeePass databases, Ansible Vault files, and SOPS files, then narrowed with a *parser* (`ini`/`json`/`yaml`/`toml`/`dotenv`/plaintext) and a *selector*.

## Non-Negotiable Invariants

1. **stdout is shell code that the user's interactive shell will execute.** In generator mode, only buffered export lines built by `EnvAliasGenerator.build_export()` (`lib/generator.py`) may reach stdout; in alias mode, only emitted `alias ...` lines. All usage/help and logging go to stderr (`value_to` targets stderr only).
2. **Plaintext secret handling:** Treat every code path in `lib/source.py` as security-sensitive; never leak secrets to logs or tracebacks.
3. **Isolated `uv` environment:** Always use `Makefile` targets (`make test`, `make lint`, `make typecheck`, `make docs-build`) — never create a local `.venv`.

## Repo-Local Context

- [`context/project_context.md`](context/project_context.md) — Stack, architecture, and testing conventions.

## Commands

```shell
make setup        # create isolated venv + sync dev deps
make check        # full local quality gate (lint + typecheck + test + docs-build)
make test         # pytest
make lint         # ruff check
make lint-fix     # ruff check --fix + ruff format
make typecheck    # basedpyright
make docs-build   # isolated uv Zensical --clean --strict build
make build        # wheel + sdist
```
