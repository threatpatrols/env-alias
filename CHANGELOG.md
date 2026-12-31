# Changelog

All notable changes to Env Alias are documented here, generated from `.changelog/*.toml`.

## [0.11.2] - 2026-12-31

### Changed
- Migrated package metadata, docs, license, and reusable GitHub Actions workflows (`docs.yml`, `publish.yml`, `security.yml`) to Threat Patrols Pty Ltd (`threatpatrols/github-workflows-public` pinned to `v1.0.0` 40-char SHA).
- Hardened `.github/workflows/project-tests.yml` with top-level `permissions: {}` and `persist-credentials: false`, added `make check` and `--locked` docs sync to `Makefile`, and updated repo-local `.agents/` docs.

### Fixed
- Audited and aligned documentation and assets: removed legacy footer logo asset/CSS and unused icon, added missing example badge CSS classes (`.f-sops`, `.f-template`, `.f-default`, `.f-optional`), fixed `project.md` migration note, synced `LICENSE`/`license.md` and `CHANGELOG.md`/`changelog.md`, and updated `source.md`, `exec.md`, `security.md`, `development.md`, and `troubleshooting.md`.

## [0.11.1] - 2026-12-21

### Fixed
- Guarded `tomllib` imports with `sys.version_info >= (3, 11)` and a scoped `reportMissingImports` ignore on the Python 3.10 `tomli` fallback so `basedpyright` passes cleanly on Python 3.10–3.14.
- Replaced hardcoded `/home/runner` venv path in `project-tests.yml` with `${HOME}/.local/venvs/env-alias` for `macos-latest` compatibility, and updated `test_exec_source.py` (`base64` / `command not found`) and `test_ansible_vault_password_file.py` (`tempfile.gettempdir()`) for macOS BSD portability.

## [0.11.0] - 2026-12-21

### Added
- Per-run KeePass batching via `keepassxc-cli export --format xml` when >=2 entries reference KeePass (excluding Recycle Bin and `<History>`, falling back to `show` for `{REF:...}` or missing entries).
- Added `--safe-alias` (preserves non-zero exit codes in Bash/Zsh/Fish aliases without leaking helpers), `--unset` (emits `unset` / `set -e` teardown commands), `--no-exec` (policy flag refusing `exec` that `optional`/`default` cannot bypass), `--https-only`, and `--block-private-ips`.
- Added escaped and list-form selectors (for keys/sections containing `.`, `/`, `[`, `]`), explicit `parser: text`, `default` and `optional` attributes, YAML scalar coercion for `value` and `default`, argv-list `exec` (`shell=False`), and `exec_timeout`.

### Fixed
- Made `update_env_replacement_attributes()` immutable via `model_copy(update=...)` and scoped secret redaction per `EnvAliasGenerator` instance with `contextvars` for thread-safe library embedding.

### Changed
- Removed heavy `hatch` dev dependency (shrinking `uv.lock` from 68 to 22 packages) with a stdlib `Makefile` bump helper, removed all 7 `basedpyright` `report* = "none"` overrides, added `.github/workflows/security.yml` (OSV-Scanner, CodeQL, OSSF Scorecard) and macOS CI job, added root `CHANGELOG.md` and `docs/docs/changelog.md`, added `Copyright 2026 Threat Patrols Pty Ltd` to `LICENSE`, and added comprehensive tests.

## [0.10.4] - 2026-12-21

### Fixed
- Added per-run in-memory caching for repeatable `local`, `remote`, `sops`, and `ansible_vault` sources with `exec` invalidation and `finally:` cleanup; added glob expansion parity to `--generator` and `--run` (failing safely on zero matches in `--run`); fixed dotenv trailing-quote validation, `KEY= # comment`, and leading UTF-8 BOM handling; rejected NUL bytes (`\x00`) and explicit empty `name: ""`; strengthened `--check` offline validation (set self-references, `is not None` password checks, and structured/INI/KeePass/plaintext selector rules).

### Security
- Added `_sanitize_url()` to mask URL userinfo, query strings, and fragments in logs/errors even when unregistered; redacted filenames and KeePass selectors across `source.py`; moved `ansible_vault()` ephemeral helper scripts into the private `0700` vault directory; added cleanup on initial write failure in `ansible_vault_password_file()`.

### Changed
- Extracted stdlib-only shell quoting helper (`src/env_alias/lib/quoting.py`), added 15 audit regression tests, deduplicated tag triggers in `project-tests.yml` (installing `ansible-core` and `fish` and running `tests/test_wheel_packaging.py -m slow`), upgraded `publish.yml` with `SHA256SUMS.txt`, CycloneDX SBOM, and SLSA/SBOM attestations, and aligned docs and repo-local context.

## [0.10.3] - 2026-12-20

### Fixed
- Fixed `ENVALIAS_DEBUG=true` initialization, eliminated raw secret logging in `build_export()` and remote URLs, added longest-first secret redaction, restored `os.environ` in `generate()`, tightened `SOURCE_STRATEGIES` ordering and post-`env:` validation, added `--` option terminators and subprocess timeouts, fixed presigned URL content-type sniffing and `HTTPException` handling, verified/atomically rewrote existing vault password files, fixed `sha256_shaker()` salt propagation, and stopped double-logging `EnvAliasException` in structured selectors.

### Changed
- Tightened `basedpyright` checks, added `ruff format --check` to `make lint`, refreshed `uv.lock` (0 OSV vulnerabilities), hardened CI workflows, and migrated documentation from MkDocs-Material to Zensical using shared `docs-zensical*.yml` v1.1.0 reusable workflows.

## [0.10.2] - 2026-11-26

### Changed
- Refreshed all locked dependencies in `uv.lock` and `docs/uv.lock` via `uv lock --upgrade`.

## [0.10.1] - 2026-11-26

### Changed
- Updated `uv.lock` (`uv`, `httpx2`, `virtualenv`, `urllib3`) and `docs/uv.lock` (`pymdown-extensions`, `certifi`, `mkdocs-material`) to supersede Dependabot PRs #3-#9.

## [0.10.0] - 2026-11-26

### Added
- Ephemeral command execution (`--run <files>... -- <cmd>`): resolves definitions all-or-nothing, injects only exported (non-internal) variables into the child process, restores parent `os.environ`, and propagates the child exit code.
- Static validation and inspection (`--check` / `--list`): validates YAML, schemas, variable names, and `env:`/`template` ordering without prompting or executing `exec:`; lists defined variables and source metadata to stderr.
- Added `toml` (`tomllib` on Python 3.11+, `tomli` fallback on 3.10) and `dotenv` (`.env`) parsers with automatic filename/MIME sniffing.
- Alternative shell targets (`--shell bash|zsh|fish`): emits Fish `set -gx` exports and `| source` aliases with Fish-safe single-quoting while preserving Bash/Zsh output.
- SOPS source strategy (`sops: true`) invoking `sops --decrypt` as an argv list with `.enc`/`.sops` format inference, and explicit single-pass string composition via `template:` (`{NAME}` placeholders with `{{`/`}}` literal braces).

### Fixed
- Security and reliability hardening: argv-list `ansible_vault()` with isolated child env, user-private `0700` vault script dir with atomic `O_EXCL|O_NOFOLLOW` creation and `printf`, multi-file all-or-nothing stdout buffering, selector trailing-bracket and numeric dict-key fixes, pre-redirect URL validation, exception wrapping, and alias-emitter/parser/logger fixes.

## [0.8.0] - 2026-08-21

### Added
- Pattern-based definition matching: a glob such as `env-alias '~/.config/env-alias/env-*.yml'` emits one lazily-loaded alias per matched file. Patterns must end in `.yml`/`.yaml`, each matched filename must yield a valid alias name, non-file matches are skipped with a warning, and zero matches warn and exit 0.

## [0.7.1] - 2026-08-11

### Refactor
- Build/toolchain migration: `pdm`/`slap-cli` removed; the project now uses `hatchling` + `uv` + `Makefile` with isolated venv/cache paths, `hatch version` bump targets, and a wheel smoke-test target.

### Fixed
- Shell-quoting and injection fixes in generated output: export values are POSIX single-quoted, and the alias RHS is escaped against `$`, backticks, and quotes before embedding in the double-quoted `alias` statement.
- KeePass source hardened against shell injection: `keepassxc-cli` is invoked as an argv list with the database password delivered via stdin instead of a shell command line.
- `value_to: <stdout>` removed (stderr only); a null `env-alias:` root raises a clean error instead of an unhandled traceback; multi-file alias invocation added.

### Added
- Strategy tables: `SOURCE_STRATEGIES` and `PARSER_STRATEGIES` replace if/elif chains, backed by typed constants; pydantic v2 models with `extra="forbid"` validate definitions at load time; PEP 604 typing throughout.

### Changed
- Test and CI hardening: pytest-cov with an 80% coverage floor, marker registration (network/slow/requires_keepassxc/requires_ansible_vault), local HTTP test server, and a `project-tests` matrix across Python 3.10-3.14 plus a tag-driven publish workflow.

## [0.7.0] - 2026-08-09

### Added
- Multi-file definition support: a single invocation such as `env-alias a.yml b.yml c.yml` now emits one alias per file (name inferred from each file's own basename), each lazily loading only its own file. This collapses many `env-alias` process startups into one.
- Alias names may now contain hyphens (e.g. `env-awesome-vars`); an explicit alias name is restricted to a single following definition file (multi-file with an explicit name is rejected as ambiguous).

### Fixed
- A definition file with an empty/null `env-alias:` root now raises a clean error instead of an unhandled AttributeError traceback.

### Refactor
- Documentation overhaul: README and docs pages rewritten for two-phase (alias-definition vs invocation) model, all usage patterns, an attribute reference and a new Troubleshooting page; development docs moved to the Makefile/uv toolchain; security doc notes that `--debug` can surface secret material.

### Changed
- Tooling: `make typecheck` now also covers tests (cleaned annotations, enabled reportGeneralTypeIssues); `make smoke-wheel` cleans stale wheels and aborts on failure instead of reporting false success; Makefile help no longer claims tests run offline.
- Test toolchain hardening: remote-source tests now run against a local http.server fixture instead of live URLs (one opt-in network smoke test remains); the suite registers pytest markers (network/slow/requires_keepassxc/requires_ansible_vault) and skips keepass/vault tests when the external binary is absent; `make test` runs the fast offline set while new `make test-all` covers the full suite (used by CI); a `--cov-fail-under=80` floor prevents coverage regressions; unreachable `LoggerNone` removed.
- Release tooling: version bumping moved from unreadable inline Makefile Python to `hatch version` via `make bump-patch` / `make bump-minor` / `make bump-major`; new release-metadata tests assert `importlib.metadata.version` matches `__version__` and that every user-facing model attribute has a documented and nav-listed definition-attributes page.

## [0.5.1] - 2024-09-21

### Refactor
- Large upgrade and improvements to env-alias

## [0.4.0] - 2022-03-29

### Fixed
- Adds minor feature to check which version of env-alias is installed

## [0.3.8] - 2022-03-29

### Fixed
- Fixes bug with an early return preventing more than one env-alias setting; changes the old Logger class out for something a little more standard; move the readdocs-custom-steps file out of the way

## [0.3.7] - 2022-03-29

### Fixed
- Black code cleanup; Add pylint; fix various pylint warnings

## [0.3.6] - 2021-06-05

### Fixed
- migration from TravisCI to Github actions

## [0.3.5] - 2020-12-14

### Fixed
- fixes broken merge

## [0.3.4] - 2020-12-14

### Fixed
- Fixes bug with null/none return types from exec and re-arranges test input data files

## [0.3.3] - 2020-12-13

### Fixed
- Fix typo in package entrypoint

## [0.3.1] - 2020-12-13

### Added
- Major project rearrangement, with full documentation
