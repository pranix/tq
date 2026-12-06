# tq

Print a value from a TOML file by dotted path. A small zero-capability
Crush CLI on the `toml` library.

```sh
tq capsule.toml capsule.version   # 0.1.0
tq capsule.toml capsule           # the table, as key = value lines
tq capsule.toml                   # the whole document
```

Under construction — see the `pheobe/tq` branch.
