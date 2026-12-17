//! The removal of an awaited assumption whose pinned tests all pass (ADR-081 decision 3, `Verdict::Remove` of
//! `awaiting.rs`). Deleting the entry alone is not safe: a gate on `assume(...)` may admit shapes the pin does not
//! measure, and those must refuse after the bump (recurring finding 24).
//!
//! `plan` decides. The bump tool removes the entry by itself (`Plan::Auto`, applied by `apply` under
//! `--apply-removals`) only when all of these hold: the entry sets `awaited_cover_gates: true` (the reviewed statement
//! that its awaited cases measure every shape its gates run); every line outside the entry file that names its registry
//! variant is a one-line mark statement (`assume(...Assumption::<Variant>);`) that is not the only statement of its
//! block and whose deletion leaves no unused import; and every other line that names the entry id or its corpus pull
//! request is a citation token the pin makes pinned (`corpus-pr<N>:` to `corpus:`), outside other entry files and the
//! generated table of `docs/probes-needed.md` (the bump regenerates it). Otherwise `Plan::Manual` names each line,
//! `--awaiting-assumptions` prints the edits (`edits`) and the bump fails until a person applies them.
//! Entry points: `Staged` (reads the repository, plans, stages, commits), `plan` and `edits` (pure), `texts`.

use crate::awaiting::{self, Awaited, Entry};
use crate::citation::{self, Citation, Status};
use std::path::{Path, PathBuf};

/// The folder of the registry's entry files, one `<id>.rs` each.
pub const ENTRY_DIR: &str = "crates/al-builtins/src/assumptions";
/// The folders whose texts may name an assumption or cite its probe.
const SEARCHED: &[&str] = &["crates", "docs", "tests/neighbors"];
/// The generated file whose table names every entry; the bump rewrites it from the registry (`--assumptions-doc`).
const GENERATED: &str = "docs/probes-needed.md";

/// Replaces the file `path` with `text`: the one write of the combined command (`--awaiting-assumptions` with
/// `--update-awaiting-pending` and `--apply-removals`; the list, the rewritten sources, the generated table). It writes
/// a temporary file in the same folder, syncs it and renames it over `path`, so a reader or a retry sees the old file or
/// the new one, never a truncated one. A failed write leaves `path` as it was and removes the temporary file.
pub fn replace_file(path: &Path, text: &str) -> Result<(), String> {
    replace_file_with(path, |f| std::io::Write::write_all(f, text.as_bytes()))
}

/// `replace_file` with the filling of the temporary file given, so a test can fail it after a prefix.
fn replace_file_with(path: &Path, fill: impl FnOnce(&mut std::fs::File) -> std::io::Result<()>) -> Result<(), String> {
    let target = resolve(path).map_err(|e| format!("{}: {e}", path.display()))?;
    let tmp = temp_path(&target);
    let result = std::fs::File::create(&tmp).and_then(|mut f| {
        fill(&mut f)?;
        f.sync_all()?;
        std::fs::rename(&tmp, &target)
    });
    if result.is_err() {
        let _ = std::fs::remove_file(&tmp);
    }
    result.map_err(|e| format!("{}: {e}", path.display()))
}

/// The file a write to `path` lands on: `path` with its symlinks followed, so a link is written through, not replaced.
/// A path that does not exist yet keeps its file name under its canonical folder.
fn resolve(path: &Path) -> std::io::Result<PathBuf> {
    if path.exists() {
        return std::fs::canonicalize(path);
    }
    let name = path.file_name().ok_or_else(|| std::io::Error::other("no file name"))?;
    let dir = match path.parent() {
        Some(d) if !d.as_os_str().is_empty() => d,
        _ => Path::new("."),
    };
    Ok(std::fs::canonicalize(dir)?.join(name))
}

/// A temporary name beside `path`, unique per call (process id and a counter), so overlapping writers never share a file
/// and each renames a complete one; the last rename wins.
fn temp_path(path: &Path) -> PathBuf {
    static NEXT: std::sync::atomic::AtomicU64 = std::sync::atomic::AtomicU64::new(0);
    let n = NEXT.fetch_add(1, std::sync::atomic::Ordering::Relaxed);
    let name = path
        .file_name()
        .map(|n| n.to_string_lossy().into_owned())
        .unwrap_or_default();
    path.with_file_name(format!(".{name}.{}.{n}.tmp", std::process::id()))
}

/// The registry variant an entry file declares: the name before ` =>` on its first line.
pub fn variant(entry_file: &str) -> Option<&str> {
    let first = entry_file.lines().find(|l| !l.trim().is_empty())?;
    let v = first.split(" =>").next()?.trim();
    (!v.is_empty() && v.chars().all(|c| c.is_ascii_alphanumeric())).then_some(v)
}

/// The corpus pull requests of `e`'s awaited citations.
fn prs(e: &Entry) -> Vec<u32> {
    let mut v: Vec<u32> = e
        .awaiting
        .cases
        .iter()
        .filter_map(|c| match awaiting::parse(c) {
            Ok(Awaited::Citation(Citation {
                status: Status::Pending(n),
                ..
            })) => Some(n),
            _ => None,
        })
        .collect();
    v.sort();
    v.dedup();
    v
}

/// The edits that remove `e` (registry variant `variant`), over the repository texts `texts` (path, text).
pub fn edits(e: &Entry, variant: &str, texts: &[(PathBuf, String)]) -> Vec<String> {
    let mut out = vec![format!("delete {ENTRY_DIR}/{}.rs (registry variant {variant})", e.id)];
    for &case in e.awaiting.cases {
        if let Ok(Awaited::Citation(c)) = awaiting::parse(case) {
            let pinned = Citation {
                status: Status::Pinned,
                ..c
            };
            out.push(format!("cite `{pinned}` where the code cites `{case}`"));
        }
    }
    let named = format!("Assumption::{variant}");
    let prs = prs(e);
    for (path, text) in texts {
        if path.ends_with(format!("{}.rs", e.id)) {
            continue;
        }
        for (i, l) in text.lines().enumerate() {
            let names = ends_word(l, &named, |c| c.is_ascii_alphanumeric());
            let what = match (names, cites_probe(&prs, l)) {
                (true, _) => "names the assumption: remove the gate or keep its unmeasured clauses refused",
                (false, true) => "cites the probe: cite the pin",
                (false, false) => continue,
            };
            out.push(format!("{}:{}: {what}: {}", path.display(), i + 1, l.trim()));
        }
    }
    out.push(
        "then: every shape the entry lists beyond the pin refuses (recurring finding 24); `al-test-cli --assumptions-doc`"
            .into(),
    );
    out
}

/// Whether line `l` cites one of the corpus pull requests `prs` (a pending token `-pr<N>` or prose `PR <N>`).
fn cites_probe(prs: &[u32], l: &str) -> bool {
    let low = l.to_lowercase();
    let number = |pat: String| ends_word(&low, &pat, |c| c.is_ascii_digit());
    prs.iter()
        .any(|n| number(format!("-pr{n}")) || number(format!("pr {n}")))
}

/// One file change of an automatic removal (paths relative to the repository root).
#[derive(Debug, PartialEq, Eq)]
pub enum FileEdit {
    Delete(PathBuf),
    Write(PathBuf, String),
}

/// What the bump does with a `Verdict::Remove` entry.
#[derive(Debug, PartialEq, Eq)]
pub enum Plan {
    /// The bump tool applies these edits itself.
    Auto(Vec<FileEdit>),
    /// Why it cannot (`path:line: reason: text`, or a reason about the entry); a person applies `edits`.
    Manual(Vec<String>),
}

/// The removal plan of `e` (registry variant `variant`) over the repository texts `texts` (path, text): the rules of
/// this file's header.
pub fn plan(e: &Entry, variant: &str, texts: &[(PathBuf, String)]) -> Plan {
    let mut why = Vec::new();
    if !e.cover_gates {
        why.push(format!(
            "{}: the entry does not set `awaited_cover_gates: true`, so its gates may run shapes the pin does not measure (recurring finding 24)",
            e.id
        ));
    }
    let prs = prs(e);
    let own = Path::new(ENTRY_DIR).join(format!("{}.rs", e.id));
    let mut out = vec![FileEdit::Delete(own.clone())];
    for (path, text) in texts {
        if *path == own || path == Path::new(GENERATED) {
            continue;
        }
        let pinned = pin_tokens(text, &prs);
        if path.starts_with(ENTRY_DIR) && pinned != *text {
            why.push(format!(
                "{}: another entry awaits the same corpus pull request: remove both together",
                path.display()
            ));
            continue;
        }
        let (kept, problems) = drop_marks(&pinned, variant, e.id, &prs);
        why.extend(problems.into_iter().map(|p| format!("{}:{p}", path.display())));
        if kept != *text {
            out.push(FileEdit::Write(path.clone(), kept));
        }
    }
    match why.is_empty() {
        true => Plan::Auto(out),
        false => Plan::Manual(why),
    }
}

/// `text` with every pending citation token of a pull request of `prs` written as pinned.
fn pin_tokens(text: &str, prs: &[u32]) -> String {
    citation::replace(text, |c| {
        matches!(c.status, Status::Pending(n) if prs.contains(&n)).then(|| Citation {
            status: Status::Pinned,
            ..c.clone()
        })
    })
}

/// A one-line mark statement of `variant`: whether its call and its argument are bare names (they need an import).
struct Mark {
    bare_call: bool,
    bare_arg: bool,
}

/// `t` (a trimmed line) as `[self.|path::]assume([path::]Assumption::<variant>);`.
fn mark(t: &str, variant: &str) -> Option<Mark> {
    let call = t.strip_suffix(';')?;
    let (call, bare_call) = match call.strip_prefix("self.") {
        Some(c) => (c, false),
        None => {
            let c = strip_path(call);
            (c, c.len() == call.len())
        }
    };
    let arg = call.strip_prefix("assume(")?.strip_suffix(')')?;
    let bare = strip_path(arg);
    (bare.strip_prefix("Assumption::")? == variant).then_some(Mark {
        bare_call,
        bare_arg: bare.len() == arg.len(),
    })
}

/// `s` without a leading module path (`crate::assumptions::`, `al_builtins::assumptions::`).
fn strip_path(mut s: &str) -> &str {
    while let Some((seg, rest)) = s.split_once("::") {
        if seg.is_empty() || !seg.bytes().all(|b| b.is_ascii_lowercase() || b == b'_') {
            break;
        }
        s = rest;
    }
    s
}

/// The first line before (`back`) or after line `i` of `lines` that is neither blank nor a comment, trimmed.
fn code_near<'a>(lines: &[&'a str], i: usize, back: bool) -> Option<&'a str> {
    let code = |l: &&&'a str| !l.trim().is_empty() && !l.trim().starts_with("//");
    match back {
        true => lines[..i].iter().rev().find(code),
        false => lines[i + 1..].iter().find(code),
    }
    .map(|l| l.trim())
}

/// `text` without the mark statements of `variant`, and the `line: reason: text` of each line the tool cannot rewrite:
/// a line that names the variant but is no deletable mark, or one that names entry `id` or a pull request of `prs`.
fn drop_marks(text: &str, variant: &str, id: &str, prs: &[u32]) -> (String, Vec<String>) {
    let lines: Vec<&str> = text.split_inclusive('\n').collect();
    let named = format!("Assumption::{variant}");
    let (mut problems, mut marks) = (Vec::new(), Vec::new());
    for (i, l) in lines.iter().enumerate() {
        let what = if ends_word(l, &named, |c| c.is_ascii_alphanumeric()) {
            match mark(l.trim(), variant) {
                None => "names the assumption outside a one-line mark statement",
                Some(_)
                    if code_near(&lines, i, true).is_some_and(|p| p.ends_with('{'))
                        && code_near(&lines, i, false).is_some_and(|n| n.starts_with('}')) =>
                {
                    "the mark is the only statement of its block"
                }
                Some(m) => {
                    marks.push((i, m));
                    continue;
                }
            }
        } else if names_id(l, id) || cites_probe(prs, l) {
            "names the entry or its probe in text the tool does not rewrite"
        } else {
            continue;
        };
        problems.push(format!("{}: {what}: {}", i + 1, l.trim()));
    }
    let kept: String = lines
        .iter()
        .enumerate()
        .filter(|(i, _)| !marks.iter().any(|(m, _)| m == i))
        .map(|(_, l)| *l)
        .collect();
    for (i, m) in &marks {
        if (m.bare_call && !kept.contains("assume(")) || (m.bare_arg && !kept.contains("Assumption::")) {
            problems.push(format!(
                "{}: deleting the mark leaves its import unused: {}",
                i + 1,
                lines[*i].trim()
            ));
        }
    }
    (kept, problems)
}

/// Whether `l` names entry id `id` as a whole word (no letter, digit or hyphen next to it).
fn names_id(l: &str, id: &str) -> bool {
    let word = |c: char| c.is_ascii_alphanumeric() || c == '-';
    l.match_indices(id)
        .any(|(at, _)| !l[..at].ends_with(word) && !l[at + id.len()..].starts_with(word))
}

/// The automatic removals of one run, staged in memory and committed once (review of PR 10785, round 9: a failure at any
/// write point must leave a state the complete retry finishes). The texts are read once; each staged removal changes
/// them, so the next entry's plan sees what the earlier one rewrote (`apply` writes whole files). `commit` runs after the
/// list is replaced, in an order the retry survives: the rewritten files first, the entry files last. The retry makes the
/// same plan (the registry is in the binary, not in the files), finds the finished rewrites unchanged and a deleted
/// entry file already gone, so each step is idempotent and the list at the new pin is already right.
pub struct Staged {
    texts: Vec<(PathBuf, String)>,
    writes: std::collections::BTreeMap<PathBuf, String>,
    deletes: std::collections::BTreeSet<PathBuf>,
}

impl Staged {
    /// The texts of `root` as they are now.
    pub fn read(root: &Path) -> Result<Staged, String> {
        Ok(Staged {
            texts: texts(root)?,
            writes: Default::default(),
            deletes: Default::default(),
        })
    }

    /// The removal of `e` over the staged texts, and its edits. The registry variant is the one its entry file declares;
    /// an entry without a file (`AL_AWAITING_EXTRA`, or one a failed earlier run deleted) names its id.
    pub fn plan(&self, e: &Entry) -> (Plan, Vec<String>) {
        let own = Path::new(ENTRY_DIR).join(format!("{}.rs", e.id));
        let text = self
            .texts
            .iter()
            .find(|(p, _)| *p == own)
            .map_or("", |(_, t)| t.as_str());
        let variant = variant(text).unwrap_or(e.id);
        (plan(e, variant, &self.texts), edits(e, variant, &self.texts))
    }

    /// Stages the edits of an automatic plan; nothing is written.
    pub fn stage(&mut self, edits: Vec<FileEdit>) {
        for e in edits {
            match e {
                FileEdit::Delete(p) => {
                    self.texts.retain(|(t, _)| *t != p);
                    self.writes.remove(&p);
                    self.deletes.insert(p);
                }
                FileEdit::Write(p, text) => {
                    match self.texts.iter_mut().find(|(t, _)| *t == p) {
                        Some((_, old)) => old.clone_from(&text),
                        None => self.texts.push((p.clone(), text.clone())),
                    }
                    self.writes.insert(p, text);
                }
            }
        }
    }

    /// Writes the staged files under `root`: the rewrites, then the deletions (a file already gone is done); the paths
    /// changed.
    pub fn commit(self, root: &Path) -> Result<Vec<PathBuf>, String> {
        let mut done = Vec::new();
        for (path, text) in &self.writes {
            replace_file(&root.join(path), text)?;
            done.push(path.clone());
        }
        for path in &self.deletes {
            match std::fs::remove_file(root.join(path)) {
                Err(e) if e.kind() != std::io::ErrorKind::NotFound => {
                    return Err(format!("{}: {e}", path.display()));
                }
                _ => done.push(path.clone()),
            }
        }
        Ok(done)
    }
}

/// Whether `pat` occurs in `l` with no `more` character right after it (`Assumption::Logo` is not
/// `Assumption::LogoSizes`, PR 1594 is not PR 15940).
fn ends_word(l: &str, pat: &str, more: fn(char) -> bool) -> bool {
    l.match_indices(pat)
        .any(|(at, _)| !l[at + pat.len()..].starts_with(more))
}

/// The UTF-8 files of `SEARCHED` under `root` (paths relative to `root`).
pub fn texts(root: &Path) -> Result<Vec<(PathBuf, String)>, String> {
    let mut files = Vec::new();
    for dir in SEARCHED {
        let d = root.join(dir);
        if d.is_dir() {
            crate::citation_scan::walk(&d, &mut files)?;
        }
    }
    // The strict-order list names its codeunits by citation token.
    files.extend(Some(root.join(crate::strict_order::LIST)).filter(|f| f.is_file()));
    Ok(files
        .into_iter()
        .filter_map(|f| {
            let text = std::fs::read_to_string(&f).ok()?;
            Some((f.strip_prefix(root).unwrap_or(&f).to_path_buf(), text))
        })
        .collect())
}

#[cfg(test)]
mod tests {
    use super::*;
    use al_testrun::assumptions::Awaiting;

    #[test]
    fn the_variant_is_the_name_before_the_arrow() {
        assert_eq!(
            variant("AppLogoJpegSizes => {\n    id: \"x\",\n"),
            Some("AppLogoJpegSizes")
        );
        assert_eq!(variant("// no\n"), None);
    }

    #[test]
    fn the_edits_name_the_file_the_gates_and_the_citations() {
        let e = Entry {
            id: "logo-sizes",
            awaiting: Awaiting {
                issues: &[1],
                cases: &[concat!("corpus", r#"-pr1594:"LT Logo""#)],
                since: "2026-11-28",
            },
            cover_gates: false,
        };
        let texts = vec![
            (
                PathBuf::from("crates/a.rs"),
                "x\n  if assume(Assumption::Logo) {\nAssumption::LogoSizes2\n".into(),
            ),
            (
                PathBuf::from("docs/b.md"),
                "open corpus PR 1594 (Us.al)\nPR 15940\n".into(),
            ),
            (
                PathBuf::from("crates/al-builtins/src/assumptions/logo-sizes.rs"),
                "Logo => {\n".into(),
            ),
        ];
        let got = edits(&e, "Logo", &texts);
        assert_eq!(
            got[..5],
            [
                "delete crates/al-builtins/src/assumptions/logo-sizes.rs (registry variant Logo)".to_string(),
                concat!("cite `", "corpus", r#":"LT Logo"` where the code cites `"#, "corpus", r#"-pr1594:"LT Logo"`"#)
                    .to_string(),
                "crates/a.rs:2: names the assumption: remove the gate or keep its unmeasured clauses refused: if assume(Assumption::Logo) {"
                    .to_string(),
                "docs/b.md:1: cites the probe: cite the pin: open corpus PR 1594 (Us.al)".to_string(),
                "then: every shape the entry lists beyond the pin refuses (recurring finding 24); `al-test-cli --assumptions-doc`"
                    .to_string(),
            ]
        );
        assert_eq!(got.len(), 5);
    }

    /// An entry `logo-sizes` (variant `Logo`) awaiting `corpus-pr1594:"LT Logo"`, declared covering or not.
    fn logo(cover_gates: bool) -> Entry {
        Entry {
            id: "logo-sizes",
            awaiting: Awaiting {
                issues: &[1],
                cases: &[concat!("corpus", r#"-pr1594:"LT Logo""#)],
                since: "2026-11-28",
            },
            cover_gates,
        }
    }

    fn t(path: &str, text: &str) -> (PathBuf, String) {
        (PathBuf::from(path), text.to_string())
    }

    const OWN: &str = "crates/al-builtins/src/assumptions/logo-sizes.rs";

    /// A gate that refuses the other shapes and then marks the entry, with the probe's pending citation.
    fn gate() -> String {
        concat!(
            "fn logo(s: Shape) -> R {\n",
            "    // ",
            "corpus",
            "-pr1594:\"LT Logo\" pins the size.\n",
            "    if !s.measured() {\n",
            "        return refuse();\n",
            "    }\n",
            "    crate::assumptions::assume(crate::assumptions::Assumption::Logo);\n",
            "    size(s)\n",
            "}\n"
        )
        .to_string()
    }

    #[test]
    fn a_covering_entry_with_mark_statements_only_is_removed_by_the_tool() {
        let texts = vec![
            t(OWN, "Logo => {\n"),
            t("crates/a.rs", &gate()),
            t("docs/probes-needed.md", "| `logo-sizes` | open corpus PR 1594 |\n"),
        ];
        let want = concat!(
            "fn logo(s: Shape) -> R {\n",
            "    // ",
            "corpus",
            ":\"LT Logo\" pins the size.\n",
            "    if !s.measured() {\n",
            "        return refuse();\n",
            "    }\n",
            "    size(s)\n",
            "}\n"
        );
        assert_eq!(
            plan(&logo(true), "Logo", &texts),
            Plan::Auto(vec![
                FileEdit::Delete(PathBuf::from(OWN)),
                FileEdit::Write(PathBuf::from("crates/a.rs"), want.to_string()),
            ])
        );
    }

    #[test]
    fn an_entry_that_does_not_declare_cover_is_left_to_a_person() {
        let texts = vec![t(OWN, "Logo => {\n"), t("crates/a.rs", &gate())];
        let Plan::Manual(why) = plan(&logo(false), "Logo", &texts) else {
            panic!("removed an entry that does not declare cover")
        };
        assert_eq!(why.len(), 1);
        assert!(why[0].contains("awaited_cover_gates"), "{why:?}");
    }

    /// Two eligible entries whose marks sit in one file: the second removal is planned from the file the first one
    /// wrote, so it does not put back the first one's mark.
    #[test]
    fn two_removals_in_one_file_both_stay_removed() {
        let d = tempfile::tempdir().unwrap();
        let put = |p: &str, text: &str| {
            let f = d.path().join(p);
            std::fs::create_dir_all(f.parent().unwrap()).unwrap();
            std::fs::write(f, text).unwrap();
        };
        let entry = |id, cases| Entry {
            id,
            awaiting: Awaiting {
                issues: &[1],
                cases,
                since: "2026-11-28",
            },
            cover_gates: true,
        };
        let a = entry("aa-sizes", &[concat!("corpus", r#"-pr11:"LT A""#)]);
        let b = entry("bb-sizes", &[concat!("corpus", r#"-pr12:"LT B""#)]);
        put("crates/al-builtins/src/assumptions/aa-sizes.rs", "Aa => {\n");
        put("crates/al-builtins/src/assumptions/bb-sizes.rs", "Bb => {\n");
        put(
            "crates/a.rs",
            "fn f() {\n    let x = 1;\n    crate::assumptions::assume(crate::assumptions::Assumption::Aa);\n    \
             crate::assumptions::assume(crate::assumptions::Assumption::Bb);\n    g(x)\n}\n",
        );
        let mut staged = Staged::read(d.path()).unwrap();
        for e in [&a, &b] {
            let (Plan::Auto(edits), _) = staged.plan(e) else {
                panic!("{} is not removed by the tool", e.id)
            };
            staged.stage(edits);
        }
        staged.commit(d.path()).unwrap();
        let left = std::fs::read_to_string(d.path().join("crates/a.rs")).unwrap();
        assert_eq!(left, "fn f() {\n    let x = 1;\n    g(x)\n}\n");
    }

    /// Review of PR 10785 round 9, HIGH 1: a write that fails after a prefix leaves the old file whole and no temporary file.
    #[test]
    fn a_write_that_fails_after_a_prefix_leaves_the_old_file_whole() {
        let d = tempfile::tempdir().unwrap();
        let file = d.path().join("a.rs");
        std::fs::write(&file, "old whole text\n").unwrap();
        let err = replace_file_with(&file, |f| {
            std::io::Write::write_all(f, b"new pre")?;
            Err(std::io::Error::other("no space left"))
        });
        assert!(err.is_err());
        assert_eq!(std::fs::read_to_string(&file).unwrap(), "old whole text\n");
        assert_eq!(
            std::fs::read_dir(d.path()).unwrap().count(),
            1,
            "a temporary file stayed"
        );
        replace_file(&file, "new text\n").unwrap();
        assert_eq!(std::fs::read_to_string(&file).unwrap(), "new text\n");
    }

    /// Review of PR 10785 round 10, HIGH 1: each write has its own temporary name, so overlapping writers never share a file.
    #[test]
    fn each_write_has_its_own_temporary_file() {
        let d = tempfile::tempdir().unwrap();
        let file = d.path().join("a.rs");
        assert_ne!(temp_path(&file), temp_path(&file));
        // A temporary file a crashed writer left behind does not break the next write.
        std::fs::write(d.path().join(".a.rs.tmp"), "half").unwrap();
        std::fs::write(&file, "old\n").unwrap();
        replace_file(&file, "new\n").unwrap();
        assert_eq!(std::fs::read_to_string(&file).unwrap(), "new\n");
    }

    /// Review of PR 10785 round 10, HIGH 2: a path that is a symlink is written through; the link stays.
    #[cfg(unix)]
    #[test]
    fn a_symlinked_path_is_written_through() {
        let d = tempfile::tempdir().unwrap();
        let real = d.path().join("real.xml");
        let link = d.path().join("link.xml");
        std::fs::write(&real, "old\n").unwrap();
        std::os::unix::fs::symlink(&real, &link).unwrap();
        replace_file(&link, "new\n").unwrap();
        assert!(std::fs::symlink_metadata(&link).unwrap().file_type().is_symlink());
        assert_eq!(std::fs::read_to_string(&real).unwrap(), "new\n");
    }

    #[test]
    fn every_text_the_tool_cannot_rewrite_is_named() {
        let texts = vec![
            t(OWN, "Logo => {\n"),
            // Not a mark statement: an array of marks.
            t("crates/b.rs", "    hits: [crate::assumptions::Assumption::Logo],\n"),
            // The only statement of its block: deleting it leaves an empty `if`.
            t(
                "crates/c.rs",
                "    if ok {\n        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::Logo);\n    }\n",
            ),
            // A bare call: its file would keep an unused import.
            t(
                "crates/d.rs",
                "use crate::assumptions::{assume, Assumption};\nfn f() {\n    let x = 1;\n    assume(Assumption::Logo);\n    g(x)\n}\n",
            ),
            // Prose that cites the probe, and a neighbor row that names the entry.
            t("docs/e.md", "open corpus PR 1594 (Us.al)\n"),
            t("tests/neighbors/x/differences.tsv", "ASSUMED\tlogo-sizes\n"),
            // Another entry that awaits the same probe.
            t(
                "crates/al-builtins/src/assumptions/other.rs",
                concat!("cases: &[r#\"", "corpus", "-pr1594:\"LT Other\"\"#],\n"),
            ),
        ];
        let Plan::Manual(why) = plan(&logo(true), "Logo", &texts) else {
            panic!("removed an entry with texts the tool cannot rewrite")
        };
        let files: Vec<&str> = why.iter().map(|w| w.split(':').next().unwrap()).collect();
        assert_eq!(
            files,
            [
                "crates/b.rs",
                "crates/c.rs",
                "crates/d.rs",
                "docs/e.md",
                "tests/neighbors/x/differences.tsv",
                "crates/al-builtins/src/assumptions/other.rs"
            ],
            "{why:#?}"
        );
    }
}
