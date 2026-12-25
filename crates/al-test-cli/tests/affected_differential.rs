//! The safety check of `--affected` (ADR-050 decision 12): for a set of edits of the corpus app, the affected
//! selection plus the stored outcomes of the codeunits it skips must equal a full run, test by test. Any difference is
//! a selection miss: `--affected` would have skipped a test whose result changed.
//!
//! Per edit the app runs twice: once narrowed as `--affected` narrows it (the rule against the stored result of the
//! unedited app), once in full. A selected codeunit must end in the narrowed run as in the full run; a skipped one
//! must have its stored outcomes in the full run.
//!
//! The edits are a deterministic sample of the corpus app's routines (an `Error` call at the start of the body, a
//! changed integer literal, a statement that changes nothing when it runs, a blank line above the object) and one
//! blank line above the first object of each object kind. `AL_AFFECTED_DIFF_EDITS` sets the number of routine edits
//! (default 8). `AL_AFFECTED_DIFF_PART=i/n` takes every n-th edit, so n CI jobs cover them all. The corpus test runs
//! in release only (`--ignored`); the small test next to it checks that the harness finds a miss.
//!
//! Each job adds its own three edits ([`shape_edits`]): an object rename and a caption change, of an object whose name or
//! caption a test file spells out, and an `Error` call in a test. A job that skipped no codeunit, changed no outcome or
//! had no rename or caption edit checked nothing and fails. The first job also makes the fixed edit of
//! `fixtures/affected-install-helper`: a helper that only install code calls, and a test that reads what it wrote.
//!
//! A codeunit that reached .NET is selected in every narrowed run (ADR-050 decision 4), so it is only checked for the
//! narrowed run's own result. Such codeunits must stay a minority.

use al_sema::workspace::AppSource;
use al_test_cli::deps::{self, Dependencies};
use al_test_cli::main_apps::MainApps;
use al_test_cli::runtime::{self, CorpusRuntime, Narrow, NarrowInput, RunOptions, SuiteRun};
use al_test_cli::target;
use al_testrun::Outcome;
use al_testrun::affected::{Current, Header, Selection, Stored, TestCodeunits, facts, ran_codeunits};
use std::collections::{BTreeMap, BTreeSet};
use std::ops::Range;
use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex};

type Key = (String, u32);
type Outcomes = BTreeMap<Key, Vec<(String, Outcome)>>;
/// The rule under test: the stored result and the current compile's facts and codeunits to a selection.
type Rule = dyn Fn(&Stored, &Current) -> Selection + Send + Sync;
/// What a narrow callback saw, for the test to read after the run.
type Seen<T> = Arc<Mutex<Option<T>>>;

fn root() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR"))
        .join("../..")
        .canonicalize()
        .unwrap()
}

/// The apps of one differential: the workspace apps, then their dependencies, all their manifests, and the caller's
/// indexes of the apps whose test codeunits run and whose routines are edited.
struct Apps {
    apps: Vec<AppSource>,
    /// The first `workspace` of `apps` are of kind `Workspace`, the others of kind `Dependency`.
    workspace: usize,
    manifests: Vec<runtime::Manifest>,
    symbols: BTreeSet<String>,
    target: Option<al_version::Target>,
    tested: Range<usize>,
    dotnet: al_vm::dotnet::DotNetConfig,
}

/// One run of `apps`; with `narrow`, the callback decides which test codeunits run.
fn run(a: &Apps, apps: Vec<AppSource>, narrow: Option<Narrow>) -> CorpusRuntime {
    let opts = RunOptions {
        object_hashes: true,
        impact_trace: true,
        narrow,
        stop_on_compile_errors: false,
        ..Default::default()
    };
    let mut kinds = vec![al_sema::AppKind::Workspace; a.workspace];
    kinds.resize(apps.len(), al_sema::AppKind::Dependency);
    CorpusRuntime::run_suites_with(
        apps,
        kinds,
        &a.manifests,
        &a.symbols,
        a.target.as_ref(),
        a.dotnet.clone(),
        &[SuiteRun {
            name: String::new(),
            apps: Some(a.tested.clone().collect()),
            runner: None,
            driver: None,
        }],
        &opts,
    )
}

fn outcomes(rt: &CorpusRuntime, ids: &[String]) -> Outcomes {
    let mut out = Outcomes::new();
    for r in rt.results() {
        out.entry((ids[r.app].clone(), r.codeunit))
            .or_default()
            .push((r.test.clone(), r.outcome.clone()));
    }
    out
}

/// The stored result of a full run of the unedited apps, as `--affected` writes it.
fn stored_of(rt: &CorpusRuntime, objects: Vec<al_testrun::affected::ObjectFacts>, ids: &[String]) -> Stored {
    let (ran, _) = ran_codeunits(rt.results(), rt.impact_keys(), |app| ids.get(app).cloned());
    let existing: Vec<Key> = ran.iter().map(|c| c.id_key()).collect();
    Stored::default().merge(Header::default(), objects, &existing, ran, true)
}

/// An edit of the tested apps, `files` numbered through all of them in turn ([`joined`]): the new texts of the files it changes, and the file and line it is about.
#[derive(Debug, Clone)]
struct Edit {
    place: (usize, usize),
    what: String,
    files: Vec<(usize, String)>,
    shape: Shape,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Shape {
    Rename,
    Caption,
    Other,
}

impl Edit {
    fn one(file: usize, line: usize, what: String, text: String) -> Self {
        Edit {
            place: (file, line),
            what,
            files: vec![(file, text)],
            shape: Shape::Other,
        }
    }

    fn apply(&self, tested: &mut [AppSource]) {
        for (file, text) in &self.files {
            let mut at = *file;
            for app in tested.iter_mut() {
                if at < app.files.len() {
                    app.files[at].1 = text.clone();
                    break;
                }
                at -= app.files.len();
            }
        }
    }
}

/// The tested apps as one list of files, which the edits are taken from: as many edits for several apps as for one.
fn joined(tested: &[AppSource]) -> AppSource {
    let mut all = tested[0].clone();
    all.files = tested.iter().flat_map(|a| a.files.clone()).collect();
    all
}

/// The files of an app in path order.
fn by_path(app: &AppSource) -> Vec<usize> {
    let mut files: Vec<usize> = (0..app.files.len()).collect();
    files.sort_by(|&a, &b| app.files[a].0.cmp(&app.files[b].0));
    files
}

/// An `Error` call at the start of the first `[Test]` procedure of a file.
fn test_flip(app: &AppSource, f: usize) -> Option<Edit> {
    let (name, text) = &app.files[f];
    let lines: Vec<&str> = text.lines().collect();
    let (header, begin, _) = routines(text)
        .into_iter()
        .find(|&(header, _, _)| header > 0 && lines[header - 1].trim().eq_ignore_ascii_case("[Test]"))?;
    let pad = " ".repeat(indent(lines[begin]) + 4);
    Some(Edit::one(
        f,
        header,
        format!("an Error call at the start of the test in {name}:{}", header + 1),
        with_line(text, begin + 1, &format!("{pad}Error('affected differential edit');")),
    ))
}

fn indent(line: &str) -> usize {
    line.len() - line.trim_start().len()
}

/// The routines of a file as (header line, `begin` line, `end;` line), by their indentation.
fn routines(text: &str) -> Vec<(usize, usize, usize)> {
    let lines: Vec<&str> = text.lines().collect();
    let mut out = Vec::new();
    for (i, l) in lines.iter().enumerate() {
        let t = l.trim_start().to_ascii_lowercase();
        let header = ["procedure ", "local procedure ", "internal procedure ", "trigger "]
            .iter()
            .any(|p| t.starts_with(p));
        if !header {
            continue;
        }
        let ind = indent(l);
        let Some(begin) = (i + 1..lines.len()).find_map(|j| {
            let t = lines[j].trim();
            if t.eq_ignore_ascii_case("begin") && indent(lines[j]) == ind {
                return Some(Some(j));
            }
            let stop = !t.is_empty()
                && indent(lines[j]) <= ind
                && !t.eq_ignore_ascii_case("var")
                && !t.to_ascii_lowercase().starts_with("var ");
            stop.then_some(None)
        }) else {
            continue;
        };
        let Some(begin) = begin else { continue };
        let Some(end) = (begin + 1..lines.len())
            .find(|&j| indent(lines[j]) == ind && lines[j].trim().to_ascii_lowercase().starts_with("end;"))
        else {
            continue;
        };
        out.push((i, begin, end));
    }
    out
}

fn with_line(text: &str, at: usize, insert: &str) -> String {
    let mut lines: Vec<&str> = text.lines().collect();
    lines.insert(at, insert);
    lines.join("\n") + "\n"
}

/// `exit(N)` or `:= N;` in the line, with N one larger.
fn bump_literal(line: &str) -> Option<String> {
    for (open, close) in [("exit(", ")"), (":= ", ";")] {
        let Some(at) = line.find(open) else { continue };
        let rest = &line[at + open.len()..];
        let digits: String = rest.chars().take_while(char::is_ascii_digit).collect();
        if digits.is_empty() || !rest[digits.len()..].starts_with(close) || digits.len() > 9 {
            continue;
        }
        let n: u64 = digits.parse().ok()?;
        return Some(format!(
            "{}{}{}",
            &line[..at + open.len()],
            n + 1,
            &rest[digits.len()..]
        ));
    }
    None
}

/// The first line of the first object declaration of a file, with its kind.
fn first_object(text: &str) -> Option<(usize, String)> {
    const KINDS: &[&str] = &[
        "codeunit",
        "table",
        "tableextension",
        "page",
        "pageextension",
        "report",
        "reportextension",
        "enum",
        "enumextension",
        "query",
        "xmlport",
        "interface",
        "permissionset",
        "permissionsetextension",
        "profile",
        "controladdin",
        "entitlement",
    ];
    text.lines().enumerate().find_map(|(i, l)| {
        let first = l.split_whitespace().next()?.to_ascii_lowercase();
        KINDS.contains(&first.as_str()).then_some((i, first))
    })
}

/// The edits of the tested app: `routine_edits` routines spread evenly over all of them, and one blank line above the
/// first object of each kind.
fn edits(app: &AppSource, routine_edits: usize) -> Vec<Edit> {
    let files = by_path(app);
    let all: Vec<(usize, (usize, usize, usize))> = files
        .iter()
        .flat_map(|&f| routines(&app.files[f].1).into_iter().map(move |r| (f, r)))
        .collect();
    let mut out = Vec::new();
    let step = (all.len() / routine_edits.max(1)).max(1);
    for (n, &(f, (header, begin, end))) in all.iter().step_by(step).take(routine_edits).enumerate() {
        let (name, text) = &app.files[f];
        let lines: Vec<&str> = text.lines().collect();
        let pad = " ".repeat(indent(lines[begin]) + 4);
        let routine = lines[header].trim();
        let insert = |what: &str, stmt: &str| {
            Edit::one(
                f,
                header,
                format!("{what} in {name}:{} `{routine}`", header + 1),
                with_line(text, begin + 1, &format!("{pad}{stmt}")),
            )
        };
        let edit = match n % 4 {
            0 => insert("an Error call", "Error('affected differential edit');"),
            1 => (begin + 1..end)
                .find_map(|j| bump_literal(lines[j]).map(|l| (j, l)))
                .map(|(j, l)| {
                    let mut lines = lines.clone();
                    lines[j] = &l;
                    let what = format!("a changed literal in {name}:{} `{routine}`", j + 1);
                    Edit::one(f, j, what, lines.join("\n") + "\n")
                })
                .unwrap_or_else(|| insert("an Error call", "Error('affected differential edit');")),
            2 => insert("a statement that changes nothing", "if 1 = 0 then Error('');"),
            _ => match first_object(text) {
                Some((at, _)) => Edit::one(
                    f,
                    at,
                    format!("a blank line above the object of {name}"),
                    with_line(text, at, ""),
                ),
                None => continue,
            },
        };
        out.push(edit);
    }
    // Edits that must flip an outcome, so the sensitivity check below has something to see whatever the corpus holds:
    // an `Error` call at the start of the first `[Test]` procedure of a few files. The even sample above reaches a
    // tested routine only by luck, and it stopped doing so when the corpus grew.
    out.extend(files.iter().filter_map(|&f| test_flip(app, f)).take(3));
    let mut kinds = BTreeSet::new();
    for &f in &files {
        let (name, text) = &app.files[f];
        if let Some((at, kind)) = first_object(text) {
            if kinds.insert(kind.clone()) {
                out.push(Edit::one(
                    f,
                    at,
                    format!("a blank line above the {kind} of {name}"),
                    with_line(text, at, ""),
                ));
            }
        }
    }
    out
}

/// The name in quotes of an object declaration line.
fn object_name(line: &str) -> Option<&str> {
    line.split('"').nth(1)
}

/// The object-level `Caption = '...';` line of a file and its text.
fn object_caption(text: &str) -> Option<(usize, &str)> {
    text.lines().enumerate().find_map(|(i, l)| {
        let value = l.strip_prefix("    Caption = '")?;
        Some((i, &value[..value.find('\'')?]))
    })
}

/// Object renames that keep the app compiling: every quoted reference of the name is renamed too. The name is of one
/// object, has a space (so every reference is quoted), leaves room in BC's 30 characters, and a test file spells it out,
/// so a test can see the change.
fn renames(app: &AppSource, spelled: &str) -> Vec<Edit> {
    let declared: Vec<(usize, usize, &str)> = by_path(app)
        .into_iter()
        .filter_map(|f| {
            let (at, _) = first_object(&app.files[f].1)?;
            Some((f, at, object_name(app.files[f].1.lines().nth(at)?)?))
        })
        .collect();
    declared
        .iter()
        .filter(|(_, _, name)| {
            name.contains(' ')
                && name.len() <= 28
                && declared.iter().filter(|d| d.2.eq_ignore_ascii_case(name)).count() == 1
                && spelled.contains(&format!("'{name}'"))
        })
        .map(|&(f, at, name)| {
            let (old, new) = (format!("\"{name}\""), format!("\"{name} R\""));
            Edit {
                place: (f, at),
                what: format!("a rename of the object {old} of {}", app.files[f].0),
                files: (0..app.files.len())
                    .filter(|&i| app.files[i].1.contains(&old))
                    .map(|i| (i, app.files[i].1.replace(&old, &new)))
                    .collect(),
                shape: Shape::Rename,
            }
        })
        .collect()
}

/// Changes of an object caption that a test file spells out, and that no other object has.
fn captions(app: &AppSource, spelled: &str) -> Vec<Edit> {
    let all: Vec<(usize, usize, &str)> = by_path(app)
        .into_iter()
        .filter_map(|f| object_caption(&app.files[f].1).map(|(at, c)| (f, at, c)))
        .collect();
    all.iter()
        .filter(|(_, _, c)| {
            c.len() >= 8
                && c.contains(' ')
                && all.iter().filter(|o| o.2 == *c).count() == 1
                && spelled.contains(&format!("'{c}'"))
        })
        .map(|&(f, at, caption)| {
            let (name, text) = &app.files[f];
            let mut lines: Vec<String> = text.lines().map(str::to_owned).collect();
            lines[at] = lines[at].replacen(&format!("'{caption}'"), &format!("'{caption} edited'"), 1);
            Edit {
                shape: Shape::Caption,
                ..Edit::one(
                    f,
                    at,
                    format!("a changed caption '{caption}' of the object of {name}"),
                    lines.join("\n") + "\n",
                )
            }
        })
        .collect()
}

/// The three edits each of `n` jobs makes whatever the sample holds, for job `i` from 0: a rename, a caption change and
/// an `Error` call in a test. The jobs take candidates spread evenly over the app.
fn shape_edits(app: &AppSource, i: usize, n: usize) -> Vec<Edit> {
    let spelled: String = app
        .files
        .iter()
        .filter(|(_, text)| text.contains("[Test]"))
        .map(|(_, text)| text.as_str())
        .collect();
    let flips: Vec<Edit> = by_path(app)
        .into_iter()
        .filter_map(|f| test_flip(app, f))
        .skip(3)
        .collect();
    [renames(app, &spelled), captions(app, &spelled), flips]
        .into_iter()
        .filter_map(|mut of| {
            let at = i * of.len() / n;
            (at < of.len()).then(|| of.swap_remove(at))
        })
        .collect()
}

/// The edits of one job, and how many of their places the sample of [`edits`] does not have.
fn sample(app: &AppSource, routine_edits: usize, spec: Option<&str>) -> (Vec<Edit>, usize) {
    let routine = edits(app, routine_edits);
    let earlier: BTreeSet<(usize, usize)> = routine.iter().map(|e| e.place).collect();
    let (i, n) = part_of(spec);
    let mut out = part(routine, spec);
    out.extend(shape_edits(app, i - 1, n));
    let new = out.iter().filter(|e| !earlier.contains(&e.place)).count();
    (out, new)
}

/// What a differential found.
#[derive(Debug, Default)]
struct Found {
    /// One line per selection miss: edit, codeunit, test, the outcome kept or narrowed, the full run's.
    misses: Vec<String>,
    /// Test codeunits of the unedited run, and those of them that reached .NET.
    codeunits: usize,
    dotnet: usize,
    edits: usize,
    /// Edits whose selection was not a full run, and the codeunits they skipped in all.
    narrowed: usize,
    skipped: usize,
    /// Tests whose outcome in the full run after a narrowed edit differs from the unedited run: what the edits broke.
    changed: usize,
    /// Tests whose outcome differs between two runs of the unedited apps; they are not compared.
    unstable: usize,
    /// The object renames and the caption changes among the edits.
    renames: usize,
    captions: usize,
}

impl Found {
    /// What the differential did not see at all, each a reason why it checked nothing.
    fn unchecked(&self) -> Vec<&'static str> {
        [
            (self.skipped, "no codeunit was skipped"),
            (self.changed, "no edit changed an outcome"),
            (self.renames, "no edit renamed an object"),
            (self.captions, "no edit changed a caption"),
        ]
        .into_iter()
        .filter_map(|(n, why)| (n == 0).then_some(why))
        .collect()
    }
}

fn differential(a: &Apps, edits: &[Edit], rule: Arc<Rule>) -> Found {
    let ids: Vec<String> = a.apps.iter().map(|s| s.id.to_lowercase()).collect();
    let seen: Seen<Vec<al_testrun::affected::ObjectFacts>> = Arc::default();
    let out = seen.clone();
    let record = Narrow(Arc::new(move |input: &NarrowInput| {
        *out.lock().unwrap() = Some(facts(input.lowered, input.engine));
        None
    }));
    let first = run(a, a.apps.clone(), Some(record));
    let objects = seen.lock().unwrap().take().expect("the narrow callback ran");
    let stored = stored_of(&first, objects, &ids);
    let recorded = stored.codeunits.len();
    let dotnet = stored.codeunits.iter().filter(|c| c.dotnet).count();
    let stored = Arc::new(stored);
    let base = outcomes(&first, &ids);
    let again = outcomes(&run(a, a.apps.clone(), None), &ids);
    let mut unstable: BTreeSet<(Key, String)> = BTreeSet::new();
    for (k, tests) in &base {
        for (t, o) in tests {
            let other = again
                .get(k)
                .and_then(|v| v.iter().find(|(n, _)| n == t))
                .map(|(_, o)| o);
            if other != Some(o) {
                unstable.insert((k.clone(), t.clone()));
            }
        }
    }
    let mut found = Found {
        unstable: unstable.len(),
        codeunits: recorded,
        dotnet,
        ..Default::default()
    };
    let workspace = a.workspace;
    for e in edits {
        let mut apps = a.apps.clone();
        e.apply(&mut apps[a.tested.clone()]);
        let decided: Seen<(Selection, Vec<Key>)> = Arc::default();
        let (d, s, r) = (decided.clone(), stored.clone(), rule.clone());
        let narrow = Narrow(Arc::new(move |input: &NarrowInput| {
            let tc = TestCodeunits::of(input, workspace);
            let objects = facts(input.lowered, input.engine);
            let header = Header::default();
            let selection = r(
                &s,
                &Current {
                    header: &header,
                    objects: &objects,
                    codeunits: &tc.codeunits,
                    include_failing: false,
                    stubbed: &[],
                    baseline: al_testrun::affected::Baseline {
                        keys: input.baseline.unwrap_or_default(),
                        entered: input.baseline_entered,
                    },
                },
            );
            let only = tc.narrow(&selection);
            *d.lock().unwrap() = Some((selection, tc.codeunits));
            only
        }));
        let narrowed = outcomes(&run(a, apps.clone(), Some(narrow)), &ids);
        let (selection, codeunits) = decided.lock().unwrap().take().expect("the narrow callback ran");
        found.edits += 1;
        found.renames += usize::from(e.shape == Shape::Rename);
        found.captions += usize::from(e.shape == Shape::Caption);
        if let Some(why) = &selection.full {
            println!("full run ({why}): {}", e.what);
            continue;
        }
        found.narrowed += 1;
        let full = outcomes(&run(a, apps, None), &ids);
        let kept: BTreeMap<Key, &Vec<(String, Outcome)>> =
            stored.codeunits.iter().map(|c| (c.id_key(), &c.tests)).collect();
        let (skipped, changed) = (found.skipped, found.changed);
        for k in &codeunits {
            let ran = selection.run.contains(k);
            found.skipped += usize::from(!ran);
            let ours: Vec<(String, Outcome)> = if ran {
                narrowed.get(k).cloned().unwrap_or_default()
            } else {
                kept.get(k).map(|v| (*v).clone()).unwrap_or_default()
            };
            let theirs = full.get(k).cloned().unwrap_or_default();
            found.changed += theirs
                .iter()
                .filter(|(n, o)| base.get(k).and_then(|v| v.iter().find(|(b, _)| b == n)).map(|(_, b)| b) != Some(o))
                .count();
            let names: BTreeSet<&String> = ours.iter().chain(&theirs).map(|(n, _)| n).collect();
            for n in names {
                if unstable.contains(&(k.clone(), n.clone())) {
                    continue;
                }
                let get = |v: &[(String, Outcome)]| v.iter().find(|(t, _)| t == n).map(|(_, o)| format!("{o:?}"));
                let (o, t) = (get(&ours), get(&theirs));
                if o != t {
                    found.misses.push(format!(
                        "{}: codeunit {} test {n}: {} {}, full run {}",
                        e.what,
                        k.1,
                        if ran { "narrowed run" } else { "kept" },
                        o.unwrap_or_else(|| "absent".into()),
                        t.unwrap_or_else(|| "absent".into()),
                    ));
                }
            }
        }
        println!(
            "skipped {} of {} codeunits, {} outcomes changed: {}",
            found.skipped - skipped,
            codeunits.len(),
            found.changed - changed,
            e.what
        );
    }
    found
}

/// `i` and `n` of a part `i/n`, `i` from 1; without a part 1 of 1.
fn part_of(spec: Option<&str>) -> (usize, usize) {
    let Some(spec) = spec else { return (1, 1) };
    spec.split_once('/')
        .and_then(|(i, n)| Some((i.parse::<usize>().ok()?, n.parse::<usize>().ok()?)))
        .filter(|&(i, n)| 1 <= i && i <= n)
        .unwrap_or_else(|| panic!("AL_AFFECTED_DIFF_PART is i/n with 1 <= i <= n, not {spec:?}"))
}

/// Every n-th item from the i-th one of a part.
fn part<T>(items: Vec<T>, spec: Option<&str>) -> Vec<T> {
    let (i, n) = part_of(spec);
    items.into_iter().skip(i - 1).step_by(n).collect()
}

#[test]
fn the_parts_cover_every_item_once() {
    let items: Vec<usize> = (0..10).collect();
    let mut of_parts: Vec<usize> = ["1/3", "2/3", "3/3"]
        .iter()
        .flat_map(|p| part(items.clone(), Some(p)))
        .collect();
    of_parts.sort();
    assert_eq!(of_parts, items);
    assert_eq!(part(items.clone(), None), items);
}

const SHAPES: &str = r#"
codeunit 50500 "Aa Tests"
{
    Subtype = Test;
    [Test]
    procedure Reads()
    begin
        if Txt <> 'Some Row' then Error('name');
        if Txt <> 'Some Table Caption' then Error('caption');
    end;
}
"#;

#[test]
fn every_job_gets_a_rename_a_caption_change_and_a_flip() {
    let test_file = |i: usize| {
        let text = SHAPES.replace("50500 \"Aa Tests", &format!("5050{i} \"T{i} Tests"));
        (format!("t{i}.al"), text)
    };
    let table = "table 50510 \"Some Row\"\n{\n    Caption = 'Some Table Caption';\n}\n";
    let user = "codeunit 50511 \"Uses It\"\n{\n    var\n        R: Record \"Some Row\";\n}\n";
    let mut app = small().apps.remove(0);
    app.files = (0..5).map(test_file).collect();
    app.files.push(("row.al".into(), table.into()));
    app.files.push(("user.al".into(), user.into()));
    for spec in ["1/2", "2/2"] {
        let (edits, _) = sample(&app, 2, Some(spec));
        let shapes: Vec<Shape> = edits.iter().map(|e| e.shape).collect();
        assert!(
            shapes.contains(&Shape::Rename) && shapes.contains(&Shape::Caption),
            "{edits:#?}"
        );
    }
    let (all, new) = sample(&app, 2, None);
    let rename = all.iter().find(|e| e.shape == Shape::Rename).unwrap();
    let mut edited = app.clone();
    rename.apply(std::slice::from_mut(&mut edited));
    assert!(
        edited.files[5].1.starts_with("table 50510 \"Some Row R\""),
        "{rename:#?}"
    );
    assert!(edited.files[6].1.contains("Record \"Some Row R\""), "{rename:#?}");
    assert!(
        edited.files[0].1.contains("'Some Row'"),
        "the literal stays, so a test can see the change"
    );
    // The fourth test file is the flip no other job and no earlier sample has.
    assert!(all.iter().any(|e| e.place.0 == 3), "{all:#?}");
    assert!(new >= 2, "{new}");
}

#[test]
fn a_differential_that_saw_nothing_says_each_thing_it_did_not_see() {
    assert_eq!(Found::default().unchecked().len(), 4);
    let all = Found {
        skipped: 1,
        changed: 1,
        renames: 1,
        captions: 1,
        ..Default::default()
    };
    assert!(all.unchecked().is_empty());
}

/// The DotNet host of the corpus run: the sidecar, on the .NET major of the BC major. Company initialization of the
/// Microsoft apps calls .NET.
fn corpus_dotnet(major: u16) -> al_vm::dotnet::DotNetConfig {
    let host = al_test_cli::dotnet::SidecarHost::new(al_test_cli::dotnet::SidecarConfig {
        source_root: Some(root()),
        bc_major: Some(u32::from(major)),
        ..Default::default()
    });
    al_test_cli::dotnet::sidecar_config(al_host::inproc::wrap(Arc::new(host)))
}

/// What the corpus run of the newest BC major of the oracle compiles and runs with (`main.rs`, `run_version`): its
/// target, its symbols and the Microsoft apps of the corpus app, from the artifact cache. Without the target the
/// Windows Language table is not the pinned one, and without the Microsoft apps objects are outside the workspace: the
/// corpus' company-open subscribers then refuse, so no test runs and no edit can change an outcome.
fn corpus_environment(main: &MainApps, published: &[PathBuf]) -> (al_version::Target, BTreeSet<String>, Dependencies) {
    let text = std::fs::read_to_string(root().join("oracle/oracle.toml")).unwrap();
    let cfg = al_test_cli::config::OracleFile::parse(&text).unwrap();
    let version = cfg.select(None).unwrap();
    let leg = version.bc();
    let app_versions = version
        .app_versions_for_leg(main.app_versions().unwrap())
        .unwrap();
    let chosen = al_version::choose_target(Some(&leg), &app_versions, &leg).unwrap();
    let provision = deps::Provision {
        cache_dir: None,
        download: false,
        query: target::build_query(Some(&leg.to_string()), &chosen, &app_versions),
        local_artifacts: None,
        country: String::new(),
    };
    let deps = main.load_dependencies(published, &[], Some(&provision), &[]).unwrap();
    deps::require_platform(&deps).unwrap();
    // ADR-046 decision 2: the companies of the oracle's database, which install code of the corpus lists.
    al_test_cli::host::set_companies(cfg.companies_of(version).unwrap());
    let symbols = al_version::corpus_symbols(&chosen.target.bc, &cfg.released());
    (chosen.target, symbols, deps)
}

fn the_rule() -> Arc<Rule> {
    Arc::new(|s: &Stored, c: &Current| s.select(c))
}

const SMALL: &str = r#"
codeunit 50500 "Helper"
{
    procedure Two(): Integer
    begin
        exit(2);
    end;
}
codeunit 50501 "Other"
{
    procedure Three(): Integer
    begin
        exit(3);
    end;
}
codeunit 50502 "Helper Tests"
{
    Subtype = Test;
    [Test]
    procedure UsesHelper()
    var
        H: Codeunit "Helper";
    begin
        if H.Two() <> 2 then Error('two');
    end;
}
codeunit 50503 "Other Tests"
{
    Subtype = Test;
    [Test]
    procedure UsesOther()
    var
        O: Codeunit "Other";
    begin
        if O.Three() <> 3 then Error('three');
    end;
}
"#;

fn small() -> Apps {
    Apps {
        apps: vec![AppSource {
            id: "A5".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), SMALL.into())],
        }],
        workspace: 1,
        manifests: vec![runtime::Manifest::default()],
        symbols: BTreeSet::new(),
        target: None,
        tested: 0..1,
        dotnet: Default::default(),
    }
}

#[test]
fn the_harness_finds_a_miss_and_the_rule_has_none_on_a_small_app() {
    let a = small();
    let edits = edits(&a.apps[0], 8);
    assert!(edits.iter().any(|e| e.what.starts_with("an Error call")), "{edits:#?}");
    // A rule that runs nothing after any change misses every test the change breaks.
    let none: Arc<Rule> = Arc::new(|_: &Stored, _: &Current| Selection::default());
    let broken = differential(&a, &edits, none);
    assert!(!broken.misses.is_empty(), "{broken:#?}");
    let found = differential(&a, &edits, the_rule());
    assert!(found.misses.is_empty(), "{:#?}", found.misses);
    assert!(found.narrowed > 0 && found.skipped > 0, "{found:#?}");
}

#[test]
#[ignore = "release: runs the corpus app twice per edit"]
fn the_affected_selection_misses_no_test_on_the_corpus_app() {
    // The compile of the corpus app needs the stack `al-test-cli` gives its main thread.
    std::thread::Builder::new()
        .stack_size(512 << 20)
        .spawn(corpus_differential)
        .unwrap()
        .join()
        .unwrap();
}

/// The folders the corpus differential loads, and the positions among them of the apps it tests: every main app.
fn differential_dirs(main: &MainApps) -> (Vec<PathBuf>, Range<usize>) {
    let dirs = main.compile_dirs().unwrap();
    let tested = dirs.len() - 1..dirs.len();
    (dirs, tested)
}

/// A second main app is tested and edited as the first is.
#[test]
fn every_main_app_is_tested_and_edited() {
    let root = tempfile::tempdir().unwrap();
    for (at, app) in ["one", "two"].iter().enumerate() {
        let dir = root.path().join(app);
        std::fs::create_dir_all(&dir).unwrap();
        let json = format!(r#"{{"id":"{app}","name":"{app}","publisher":"p","version":"1.0.0.0"}}"#);
        std::fs::write(dir.join("app.json"), json).unwrap();
        std::fs::write(dir.join("A.al"), format!("codeunit {} A{at} {{ }}", 50000 + at)).unwrap();
    }
    let oracle = "corpus_repo = \"c\"\ncorpus_app = [\"one\", \"two\"]\ncorpus_commit = \"0\"\n\n[[version]]\n\
                  major = 27\nbc_version = \"27.5\"\njunit = \"j\"\nbaseline = \"b\"\n";
    let main = MainApps::of(root.path(), &al_test_cli::config::OracleFile::parse(oracle).unwrap());
    let (dirs, tested) = differential_dirs(&main);
    assert_eq!(&dirs[tested.clone()], main.dirs());
    let mut apps: Vec<AppSource> = dirs.iter().map(|d| runtime::load_app(d).unwrap()).collect();
    Edit::one(1, 1, "second".into(), "changed".into()).apply(&mut apps[tested]);
    assert_eq!(apps.last().unwrap().files[0].1, "changed");
}

fn corpus_differential() {
    let spec = std::env::var("AL_AFFECTED_DIFF_PART").ok();
    // Before the long part, in the first job only.
    if part_of(spec.as_deref()).0 == 1 {
        install_helper_differential();
    }
    let main = MainApps::pinned(&root()).unwrap();
    assert!(
        main.dirs().iter().all(|d| d.join("app.json").exists()),
        "corpus submodule not checked out"
    );
    let (dirs, tested) = differential_dirs(&main);
    let (target, symbols, deps) = corpus_environment(&main, &dirs[..tested.start]);
    let mut apps: Vec<AppSource> = dirs.iter().map(|d| runtime::load_app(d).unwrap()).collect();
    let mut manifests: Vec<runtime::Manifest> = dirs.iter().map(|d| runtime::load_manifest(d).unwrap()).collect();
    // A corpus app with only floors sees what they imply (al-runner issue 10028).
    runtime::Manifest::set_implied_dependencies(&mut manifests, deps.add_implied_to_folders(&mut apps, &dirs).unwrap());
    apps.extend(deps.apps);
    manifests.extend(deps.manifests);
    let a = Apps {
        dotnet: corpus_dotnet(target.bc.major),
        apps,
        workspace: dirs.len(),
        manifests,
        symbols,
        target: Some(target),
        tested: tested.clone(),
    };
    let n = std::env::var("AL_AFFECTED_DIFF_EDITS")
        .ok()
        .and_then(|v| v.parse().ok())
        .unwrap_or(8);
    // The edits come from the tested apps themselves, the last of `dirs`. Its dependencies come first, and since the
    // multi-app fixtures (corpus 3c0336c) there are several of them, so a fixed index named a fixture app: its file
    // texts were written over the tested app's files, every edit broke the compile, and every selection was a full run.
    let (edits, new_places) = sample(&joined(&a.apps[tested]), n, spec.as_deref());
    let started = std::time::Instant::now();
    let found = differential(&a, &edits, the_rule());
    println!(
        "affected differential, part {}: {} of {} test codeunits reached .NET; {} edits, {} narrowed, {} codeunits skipped in all, {} test outcomes changed by the edits, {} unstable tests not compared, {} rename edits, {} caption edits, {new_places} edited places new against the earlier sample, {} misses, {:.0} s",
        spec.as_deref().unwrap_or("1/1"),
        found.dotnet,
        found.codeunits,
        found.edits,
        found.narrowed,
        found.skipped,
        found.changed,
        found.unstable,
        found.renames,
        found.captions,
        found.misses.len(),
        started.elapsed().as_secs_f64()
    );
    assert!(
        found.misses.is_empty(),
        "selection misses:\n{}",
        found.misses.join("\n")
    );
    assert!(
        found.dotnet * 2 < found.codeunits,
        "{} of {} test codeunits reached .NET: too few are left to check the selection",
        found.dotnet,
        found.codeunits
    );
    assert!(found.narrowed > 0, "no edit was narrowed: the check checked nothing");
    assert!(
        found.unchecked().is_empty(),
        "the check checked nothing: {}",
        found.unchecked().join(", ")
    );
}

/// The fixed edit of `fixtures/affected-install-helper`: only install code calls the changed helper, and a test reads
/// the row it wrote. The install baseline runs with the Microsoft apps only, so `--affected` must do a full run or
/// select the reader here, and no small app without them can check it.
fn install_helper_differential() {
    let dir = root().join("crates/al-test-cli/tests/fixtures/affected-install-helper");
    let (target, symbols, deps) = corpus_environment(&MainApps::only(dir.clone()), &[]);
    let mut apps = vec![runtime::load_app(&dir).unwrap()];
    let mut manifests = vec![runtime::load_manifest(&dir).unwrap()];
    runtime::Manifest::set_implied_dependencies(
        &mut manifests,
        deps.add_implied_to_folders(&mut apps, std::slice::from_ref(&dir))
            .unwrap(),
    );
    apps.extend(deps.apps);
    manifests.extend(deps.manifests);
    let a = Apps {
        dotnet: corpus_dotnet(target.bc.major),
        apps,
        workspace: 1,
        manifests,
        symbols,
        target: Some(target),
        tested: 0..1,
    };
    let (file, (_, text)) = (a.apps[0].files.iter().enumerate())
        .find(|(_, (_, text))| text.contains("'init-one';"))
        .expect("the fixture writes 'init-one'");
    let text = text.replacen("'init-one';", "'init-two';", 1);
    let edit = Edit::one(file, 0, "a changed helper of install code".into(), text);
    let mut edited = a.apps.clone();
    edit.apply(&mut edited[..1]);
    let broken = run(&a, edited, None);
    assert!(
        broken
            .results()
            .iter()
            .any(|r| r.test == "SeesInitRow" && r.outcome != Outcome::Pass),
        "the edit breaks no test, so it checks nothing: {:#?}",
        broken.results()
    );
    let found = differential(&a, &[edit], the_rule());
    assert!(
        found.misses.is_empty(),
        "selection misses:\n{}",
        found.misses.join("\n")
    );
}
