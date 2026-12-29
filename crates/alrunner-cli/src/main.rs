//! `al-runner`: the user command line of AL Runner v3 (ADR-016). Today: `al-runner test`.
//!
//! The `al-runner` binary: runs on a thread with a large stack, maps results to exit codes. Entry
//! points: `main`.

mod affected;
mod apps;
mod args;
mod bcapps;
mod bcapps_apps;
mod capture;
mod contoso;
mod coverage;
mod debug;
mod demotool;
mod dev_endpoint_ui;
mod impact;
mod impact_index;
mod installed_apps;
mod kept_apps;
mod matrix;
mod memory_budget;
mod order_mode;
mod output;
mod path_note;
mod profile;
mod recipe;
mod recipe_run;
mod request_timings;
mod run;
mod run_inputs;
#[cfg(test)]
mod run_writes_tests;
mod seed;
mod serve;
mod serve_stop;
mod service_tier;
mod setup_timings;
mod sources;
mod sources_report;
mod stability;
mod stability_si;
mod style;
mod test_suites;
mod testdata;
mod unpinned;
mod version;
mod workspace_layer;

use args::Command;
use std::process::ExitCode;

#[cfg(all(feature = "mimalloc", not(target_family = "wasm")))]
#[global_allocator]
static ALLOC: mimalloc::MiMalloc = mimalloc::MiMalloc;

/// `AL_PERMISSION_SHADOW=FILE` (ADR-062 stage 4, a diagnostic): check every access under the test runner's permission sets, grant it
/// anyway, and write what would be denied to FILE when the run ends.
fn write_permission_shadow(path: &std::ffi::OsStr) {
    let mut lines = al_builtins::permission_shadow::take_all();
    lines.sort();
    lines.dedup();
    if let Err(e) = std::fs::write(path, lines.join("\n") + "\n") {
        eprintln!("error: {}: {e}", std::path::Path::new(path).display());
    }
}

fn main() -> ExitCode {
    // Keep the executable open from the start: the build hash of the compile cache is made later (issue 8691).
    let _ = al_testrun::compile_cache::pin_running_executable();
    let code = run_command();
    // The workspace layer entries this process writes off the critical path (ADR-022 amendment 2026-11-15, decision 6):
    // after the results are printed and before the process ends.
    al_testrun::workspace_cache::wait_for_writes();
    code
}

fn run_command() -> ExitCode {
    let shadow = std::env::var_os("AL_PERMISSION_SHADOW");
    if shadow.is_some() {
        al_builtins::permission_shadow::enable();
    }
    // A crash (SIGSEGV and the like) names the test it hit instead of ending the run without a word.
    al_testrun::crash::install();
    // An AL call nests native frames of the bytecode loop; give the runner thread room.
    if al_testrun::profiling::start_from_env().is_some() {
        eprintln!("{}", al_testrun::profiling::LEGACY_NOTE);
    }
    let worker = std::thread::Builder::new()
        .stack_size(al_testrun::RUNNER_STACK)
        .spawn(real_main)
        .expect("spawn runner thread");
    let joined = worker.join();
    if let Some(path) = &shadow {
        write_permission_shadow(path);
    }
    // `AL_PROFILE` (deprecated): its files are written when the run ends (issue 6133).
    al_testrun::profiling::finish_legacy();
    if std::env::var_os("AL_EXEC_REPORT").is_some() {
        eprintln!("{}", al_vm::exec_report());
    }
    match joined {
        Ok(code) => code,
        Err(_) => {
            eprintln!("error: the runner thread panicked (a bug)");
            ExitCode::from(2)
        }
    }
}

fn real_main() -> ExitCode {
    let mut command = match args::parse(std::env::args().skip(1)) {
        Ok(c) => c,
        Err(e) => {
            eprintln!("error: {e}");
            return ExitCode::from(2);
        }
    };
    // The run seed (ADR-061), fixed once for the whole command line: both sides of an impact run and every matrix
    // cell use it. A bad `ALRUNNER_SEED` is a bad invocation.
    if let Command::Test(a)
    | Command::TestMicrosoft(a)
    | Command::Debug(a, _)
    | Command::ImpactIndexBuild(a)
    | Command::ImpactIndexCheckStatic(a) = &mut command
        && let Err(e) = seed::ensure(a)
    {
        eprintln!("error: {e}");
        return ExitCode::from(2);
    }
    // Another `al-runner` on PATH (AL Runner v2's dotnet tool): one line on stderr, at most once a day. `--version`
    // lists the copies instead; `serve` talks a protocol on stdout and stderr and gets no note.
    if !matches!(
        command,
        Command::Help | Command::CacheHelp | Command::Version | Command::Serve(_)
    ) {
        path_note::maybe_note();
    }
    let test_microsoft = matches!(command, Command::TestMicrosoft(_));
    if let Command::Test(a) | Command::TestMicrosoft(a) = &command
        && a.matrix_cell.is_some()
        && std::env::var("ALRUNNER_MATRIX_TEST_ABORT").ok() == a.bc_version
    {
        // The tests of matrix runs simulate a cell the system kills (ADR-052 test plan 23).
        std::process::abort();
    }
    match command {
        Command::Help => {
            print!("{}", args::HELP);
            ExitCode::SUCCESS
        }
        Command::CacheHelp => {
            print!("{}", args::cache_help());
            ExitCode::SUCCESS
        }
        Command::Version => {
            println!("{}", version::line());
            // A tool that reads only the first line may close the pipe before the list: not an error.
            use std::io::Write;
            let mut out = std::io::stdout();
            for l in path_note::version_lines() {
                if writeln!(out, "{l}").is_err() {
                    break;
                }
            }
            ExitCode::SUCCESS
        }
        Command::ListAssumptions(dir) => {
            let root = al_deps::cache::cache_root_from_env(dir.as_deref());
            print!("{}", al_testrun::flagged::list(&root));
            ExitCode::SUCCESS
        }
        Command::CacheClear(dir) => {
            let folder =
                al_testrun::compile_cache::CompileCache::under(&al_deps::cache::cache_root_from_env(dir.as_deref()));
            let (files, bytes) = al_testrun::compile_cache::clear(&folder);
            println!(
                "compile cache {}: removed {files} file(s), {:.1} MB",
                folder.display(),
                bytes as f64 / 1e6
            );
            ExitCode::SUCCESS
        }
        Command::CachePrune {
            dir,
            dry_run,
            all_other_builds,
        } => {
            let folder =
                al_testrun::compile_cache::CompileCache::under(&al_deps::cache::cache_root_from_env(dir.as_deref()));
            let mut o = al_testrun::cache_gc::Options::new(al_testrun::cache_gc::this_build());
            o.dry_run = dry_run;
            o.all_other_builds = all_other_builds;
            let r = al_testrun::cache_gc::prune(&folder, &o);
            use al_testrun::cache_gc::Why;
            println!(
                "compile cache {}: {} {} file(s), {:.1} MB",
                folder.display(),
                if dry_run { "would remove" } else { "removed" },
                r.count(),
                r.bytes() as f64 / 1e6
            );
            for (why, label) in [
                (
                    Why::OtherBuild,
                    "another build, unused for 7 days (or any age with --all-other-builds)",
                ),
                (Why::Unused, "unused for 30 days"),
                (Why::Temp, "leftover temporary file"),
                (
                    Why::OverLimit,
                    "a workspace layer entry beyond the newest 4 of its project",
                ),
            ] {
                let (n, b) = r.count_of(why);
                if n > 0 {
                    println!("  {n} file(s), {:.1} MB: {label}", b as f64 / 1e6);
                }
            }
            ExitCode::SUCCESS
        }
        Command::CacheInfo(dir) => {
            let folder =
                al_testrun::compile_cache::CompileCache::under(&al_deps::cache::cache_root_from_env(dir.as_deref()));
            let build = al_testrun::cache_gc::this_build();
            let i = al_testrun::cache_gc::info(&folder, &build);
            let mb = |b: u64| b as f64 / 1e6;
            println!(
                "compile cache {}: {} entries, {:.1} MB",
                folder.display(),
                i.entries,
                mb(i.bytes)
            );
            println!(
                "  this build ({build}): {} entries, {:.1} MB",
                i.this_build.0,
                mb(i.this_build.1)
            );
            let mut others: Vec<_> = i.other_builds.iter().collect();
            others.sort_by_key(|(_, (_, b))| std::cmp::Reverse(*b));
            let shown = 10;
            for (tag, (n, b)) in others.iter().take(shown) {
                println!("  build {tag}: {n} entries, {:.1} MB", mb(*b));
            }
            if others.len() > shown {
                let (n, b) = others[shown..]
                    .iter()
                    .fold((0, 0), |(n, b), (_, (cn, cb))| (n + cn, b + cb));
                println!("  {} more builds: {n} entries, {:.1} MB", others.len() - shown, mb(b));
            }
            if i.temp.0 > 0 {
                println!("  temporary files: {}, {:.1} MB", i.temp.0, mb(i.temp.1));
            }
            ExitCode::SUCCESS
        }
        Command::Warm(a) => match run::warm(&a) {
            Ok(()) => ExitCode::SUCCESS,
            Err(e) => {
                eprintln!("error: {e}");
                ExitCode::from(2)
            }
        },
        Command::Serve(daemon) => match serve::serve(&daemon) {
            Ok(()) => ExitCode::SUCCESS,
            Err(e) => {
                eprintln!("error: {e}");
                ExitCode::from(2)
            }
        },
        Command::ImpactIndexCheckStatic(a) => match impact_index::check_static(&a) {
            Ok(code) => ExitCode::from(code),
            Err(e) => {
                eprintln!("error: {e}");
                ExitCode::from(2)
            }
        },
        Command::ImpactIndexBuild(a) => match if a.affected_from.is_empty() {
            impact_index::build(&a)
        } else {
            sources::build_index(&a)
        } {
            Ok(code) => ExitCode::from(code),
            Err(e) => {
                eprintln!("error: {e}");
                ExitCode::from(2)
            }
        },
        Command::Debug(a, transport) => match debug::run(&a, transport) {
            Ok(code) => ExitCode::from(code),
            Err(e) => {
                eprintln!("error: {e}");
                ExitCode::from(2)
            }
        },
        Command::Test(a) | Command::TestMicrosoft(a) if a.matrix.is_some() => {
            let microsoft = test_microsoft || a.affected_from.iter().any(|s| s == "microsoft");
            match matrix::run(&a, a.matrix.as_deref().unwrap_or_default(), microsoft) {
                Ok(code) => ExitCode::from(code),
                Err(e) => {
                    eprintln!("error: {e}");
                    ExitCode::from(2)
                }
            }
        }
        Command::PrintText(t) => {
            print!("{t}");
            ExitCode::SUCCESS
        }
        Command::TestMicrosoft(a) => match sources::test_microsoft(&a) {
            Ok(code) => ExitCode::from(code),
            Err(e) => {
                eprintln!("error: {e}");
                ExitCode::from(2)
            }
        },
        Command::Test(a) => match if !a.affected_from.is_empty() {
            sources::affected(&a, false)
        } else if a.recipe {
            recipe_run::test(&a)
        } else {
            run::test(&a)
        } {
            Ok(code) => ExitCode::from(code),
            Err(e) => {
                eprintln!("error: {e}");
                ExitCode::from(2)
            }
        },
    }
}
