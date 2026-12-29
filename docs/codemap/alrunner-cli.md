Code map of the crate `alrunner-cli`, one part of `docs/codemap.md`.
Line format and rules: the head of `docs/codemap.md`.

### alrunner-cli

- `affected.rs`: `al-runner test --affected` and serve `affectedOnly`. Entry: `Affected::prepare`.
- `apps.rs`: Reads the APPs given on the command line and builds… Entry: `load`.
- `args.rs`: Command-line parsing and the `--help` text of `al-runner`. Entry: `parse`.
- `demotool.rs`: `--company-data demotool`. Entry: `resolve`.
- `bcapps.rs`: Where the Microsoft recipe files come from. Entry: `resolve`.
- `path_note.rs`: Note about another `al-runner` on PATH. Entry: `maybe_note`.
- `service_tier.rs`: .NET sidecar's probe folders and fetch of a run. Entry: `dotnet_dirs`.
- `bcapps_apps.rs`: Test apps from BCApps. Entry: `project_folders`.
- `recipe.rs`: BCApps' settings as lanes. Entry: `Recipe::load`.
- `recipe_run.rs`: `al-runner test --recipe microsoft`. Entry: `test`.
- `sources.rs`: Test sources (ADR-052). Entry: `test_microsoft`.
- `matrix.rs`: Matrix runs: `cells`, `stability_cells`.
- `sources_report.rs`: Exit code shared by runs of several parts (`worst`.
- `stability.rs`: `al-runner test --stability`. Entry: `plan`.
- `stability_si.rs`: Order dependence part of a stability report.
- `memory_budget.rs`: `--max-memory` and serve `maxMemory`: `parse_size`. Entry: `budget`.
- `test_suites.rs`: `--test-suites FILE` and serve `testSuites`. Entry: `load`.
- `testdata.rs`: Which demo backup a run restores: disk, cache. Entry: `locate`.
- `debug/mod.rs`: `debug/wire.rs`, `debug/breakpoints.rs`. Entry: `debug::run`.
- `impact.rs`: `al-runner test --impact-of APP`.
- `impact_index.rs`: Impact index: format, cache key and path. Entry: `Index`.
- `run_inputs.rs`: Inputs of a run, classified once.
- `workspace_layer.rs`: Workspace layer's options and report. Entry: `options`.
- `main.rs`: `al-runner` binary: runs on a thread…
- `profile.rs`: `--profile PATH`, `--profile-mode`. Entry: `Flags`.
- `output.rs`: Counts, exit codes, the summary line. Entry: `exit_code`.
- `run.rs`: `al-runner test`: load APPs, select test codeunits. Entry: `open_backup`.
- `request_timings.rs`: Where a server request spent its time, by phase. Entry: `RequestTimings::of`.
- `setup_timings.rs`: Parts of a run's setup before the compile: `Part`. Entry: `Laps::start`.
- `installed_apps.rs`: `--installed-app NAME` (ADR-076). Entry: `name_of`, `declarations`.
- `kept_apps.rs`: What a warm server keeps. Entry: `load`.
