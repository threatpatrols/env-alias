# SOPS, Templates, Ephemeral Run & Session Teardown

Combine `sops: true`, `template`, `default`, `optional`, `--run`, `--safe-alias`, and `--unset` for a
clean, low-exposure production workflow.

## Example — `~/.config/env-alias/env-prod.yml`

[source](../definition-attributes/source.md){: .feat .f-src}
[name](../definition-attributes/name.md){: .feat .f-name}
[selector](../definition-attributes/selector.md){: .feat .f-selector}
[sops](../definition-attributes/sops.md){: .feat .f-sops}
[template](../definition-attributes/template.md){: .feat .f-template}
[default](../definition-attributes/default.md){: .feat .f-default}
[optional](../definition-attributes/optional.md){: .feat .f-optional}

```yaml
env-alias:
  DB_USER:
    name: null
    source: "~/secrets/prod.enc.yaml"
    sops: true
    selector: "database.user"

  DB_PASS:
    name: null
    source: "~/secrets/prod.enc.yaml"
    sops: true
    selector: "database.password"

  DB_HOST:
    name: null
    source: "~/secrets/prod.enc.yaml"
    sops: true
    selector: "database.host"

  DATABASE_URL:
    template: "postgres://{DB_USER}:{DB_PASS}@{DB_HOST}:5432/app"

  LOG_LEVEL:
    source: "~/secrets/prod.enc.yaml"
    sops: true
    selector: "logging.level"
    default: "info"

  SENTRY_DSN:
    source: "~/secrets/prod.enc.yaml"
    sops: true
    selector: "monitoring.sentry_dsn"
    optional: true
```

Note that `prod.enc.yaml` is decrypted **once** per run thanks to per-run source caching.

## Usage

```shell
# Ephemeral single-command execution (secrets never touch your interactive shell)
env-alias --run --no-exec ~/.config/env-alias/env-prod.yml -- psql -c "SELECT 1"

# Safe alias that preserves non-zero exit codes in Bash/Zsh
source <(env-alias --safe-alias --no-exec ~/.config/env-alias/env-prod.yml)

# Validate offline before use
env-alias --check --no-exec '~/.config/env-alias/env-*.yml'

# Tear down exported variables when finished
source <(env-alias --unset ~/.config/env-alias/env-prod.yml)
```
