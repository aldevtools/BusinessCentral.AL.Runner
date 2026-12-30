A small root for `tests/suite/awaiting_assumptions.rs`: its own `oracle.toml`, oracle records for BC 27, 28 and 29 (one
suite recorded on BC 28 only), and test codeunits that run on the platform layer only. The mechanics tests of
`--awaiting-assumptions` run against a copy of it, so they do not depend on the real corpus pin. The test turns
`corpus/` into a git checkout and writes its commit into `oracle/oracle.toml` (`corpus_commit`).
