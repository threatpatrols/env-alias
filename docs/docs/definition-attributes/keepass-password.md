# keepass_password

Use `keepass_password` with a KeePass `.kdbx` file source. Env Alias requires `keepassxc-cli` on
`PATH` and passes the database password to it through STDIN without invoking a shell.

For KeePass sources, `selector` has the form `<entry-path>:<attribute>`. Standard attributes
(`Username`, `Title`, `Password`, `URL`, `Notes`) are matched case-insensitively in batch mode,
while custom entry attributes are case-sensitive. When two or more definitions in a file read from
the same `.kdbx` database, Env Alias unlocks it once via `keepassxc-cli export --format xml` and
caches live entries in memory for the run (falling back to `keepassxc-cli show` for `{REF:...}`
references).

## Example

```yaml
env-alias:

  MYPROJECT_KEEPASS_PASSPHRASE:
    name: null
    source: "<getpass>"

  MYPROJECT_SECRET_VALUE:
    source: "~/.config/myproject/secrets.kdbx"
    selector: "team/ci:Username"
    keepass_password: "env:MYPROJECT_KEEPASS_PASSPHRASE"
```

`MYPROJECT_KEEPASS_PASSPHRASE` is internal to the generator run, while
`MYPROJECT_SECRET_VALUE` is exported with the selected KeePass attribute.
