# Unreleased notes

Changes a user or a tool must know about, for the next numbered release. Each item is a "- " line under its heading.
The Release workflow (`release-tag.yml`) adds this file, at the tag, to the release notes when it lists an item. After
the release, a pull request empties the lists (`docs/releasing.md`, section 2).

## Behavior changes under protocol v2

`al-runner serve` keeps `protocolVersion` 2. The `capabilities` command names each change (ADR-028, amendment
2026-12-04).

- `cancel`, `shutdown` and the end of input stop the running test of a `runTests`, not only the run. The stopped test
  gets a `test` line with `status: error`, `notRun: true` and the message `NotRun: out-of-scope: cancelled`
  (`cancelStopsRunningTest`, issue 10247).
- `file` in `compilationErrors` is an absolute path with forward slashes, in `serve` answers and in `--output-json`. It
  was relative to the working folder of the runner (`absoluteCompilationErrorFiles`, issue 10251).
- Exit code 6 (the selection matches no test) is decided after the setup and the compile. A setup error answers as for
  any run (exit 2), and code that does not compile answers exit 3 with its compile errors. A selection that matches
  nothing now provisions the dependencies and compiles (`compileErrorsBeforeNoTest`, issue 10252).
