Code map of the crate `al-test-cli`, one part of `docs/codemap.md`.
Line format and rules: the head of `docs/codemap.md`.

### al-test-cli

- `args.rs`: Command-line parsing and the --help text. Entry: `parse`.
- `awaiting.rs`: `--awaiting-assumptions [--summary]`. Entry: `entries_or_injected`.
- `awaiting_contradicted.rs`: its contradicted rows, one per assumption and per wrong case (ADR-081 amendment 2); CI checks issues and added cases with `tools/contradicted_assumptions.py`. Entry: `parse`.
- `awaiting_pending.rs`: `metrics/awaiting-pending.txt` ids (ADR-081). Entry: `check`.
- `awaiting_pending_removal.rs`: its removal rows (ADR-081). Entry: `update`.
- `awaiting_remove.rs`: Removing a landed assumption (ADR-081). Entry: `plan`.
- `pass_loss.rs`: Passes a corpus bump loses (ADR-081). Entry: `table`.
- `config.rs`: Oracle/oracle.toml: versions, suites, corpus pin. Entry: `OracleFile`.
- `corpus.rs`: Corpus discovery: test codeunits, their area folder and file. Entry: `discover`.
- `job_order.rs` (bin): The publish order of the CI job a corpus pass follows, read from the corpus `ci.yml`. Entry: `apply`.
- `main_apps.rs`: The corpus main apps (`corpus_app`, a folder or a list): publish order, dependencies, index. Entry: `MainApps`.
- `coverage.rs`: Corpus coverage map. Entry: `collect_calls`.
- `behavior_coverage.rs`: Behavior coverage map: triggers, properties. Entry: `collect`.
- `cell_report.rs`: Cell report of observer tests. Entry: `build`.
- `language_catalog.rs`: AL language catalog `docs/language-catalog.json`.
- `drift.rs`: Comparing case sets across BC versions (ADR-015 3.6). Entry: `differences`.
- `mnc.rs`: Must-not-compile corpus: parse a case header. Entry: `parse_case`.
- `insight.rs`: --top-refusals (folded reason ranking). Entry: `top_refusals`.
- `refusal_keys.rs`: Refusal key lists of every crate that refuses. Entry: `LISTS`.
- `not_passing.rs`: Not-passing lists (ADR-065). Entry: `check`.
- `base_oracle.rs`: Base branch's oracle and lists. Entry: `Base`.
- `rename_map.rs`: Case keys through the corpus rename map (ADR-065 am. 1). Entry: `carry`.
- `citation.rs`: Corpus citations by name (ADR-065 am. 2). Entry: `resolve`.
- `citation_scan.rs`: Its files. Entry: `check`.
- `citation_old.rs`: Old `File.al:line` form. Entry: `find`.
- `lib.rs`: Runs the corpus's `[Test]` codeunits.
- `main.rs`: Binary: run each oracle version, report.
- `oracle.rs`: Oracle: JUnit and xUnit cases of real BC, identified by. Entry: `CaseId`.
- `output.rs`: Renders a report as Markdown and the runtime's… Entry: `markdown`.
- `pass.rs`: Passes of a version's corpus run. Entry: `passes`.
- `measured_server.rs`: What the server the pinned corpus was measured on answers to ApplicationIdentifier. Entry: `identifier`.
- `pin.rs`: Per-version corpus pin check. Entry: `check`.
- `report.rs`: Pass-rate report. Entry: `Outcome`.
- `runner.rs`: Seam between the harness and the runtime.
- `select.rs`: Test selection: --codeunit, --test, --area, --file. Entry: `Selection`.
- `strict_not_run.rs`: Whole-corpus lists in BC's order (ADR-070 decision 5). Entry: `check`.
- `strict_order.rs`: Corpus order probes…
- `workspace_leg.rs`: Workspace layer's outcomes leg. Entry: `say`.
