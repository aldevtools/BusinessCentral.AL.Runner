//! The files of the corpus citation check (ADR-065 amendment 2): the corpus sources at the checkout or at a revision,
//! the repository texts that cite them (`crates/`, `docs/`, the strict-order list, the `differences.tsv` of each
//! neighbor folder), and the corpus pull requests the assumption registry names. `citation.rs` owns what a citation
//! means. Entry points: `check` (`--check-citations`), `rewrite_all` (`--rewrite-citations REV`, run by the corpus
//! bump).

use crate::citation::{self, Corpus};
use crate::config::OracleFile;
use std::collections::BTreeSet;
use std::io::Write;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};

/// The folders whose texts may cite the corpus.
const CITING: &[&str] = &["crates", "docs"];
/// The single files outside them that cite the corpus: the strict-order list names its codeunits by token.
const CITING_FILES: &[&str] = &[crate::strict_order::LIST];
/// The folder of the neighbor apps (`tests/neighbors/README.md`), and the file of each that cites the corpus: its
/// PINNED entries name their cases by token.
const NEIGHBORS: &str = "tests/neighbors";
const NEIGHBOR_ENTRIES: &str = "differences.tsv";
/// The folder of `tests/` that holds no app: the must-not-compile cases (`mnc.rs`), each compiled alone, keyed by
/// their file stem, not by a codeunit.
const NOT_AN_APP: &str = "must-not-compile";

/// The corpus sources of the checkout `corpus` (`tests/<app>/**/*.al`).
pub fn corpus_at_checkout(corpus: &Path) -> Result<Corpus, String> {
    let tests = corpus.join("tests");
    let mut files = Vec::new();
    crate::corpus::walk(&tests, &mut files).map_err(|e| format!("{}: {e}", tests.display()))?;
    files.sort();
    let mut sources = Vec::with_capacity(files.len());
    for f in files {
        let rel = f.strip_prefix(&tests).unwrap_or(&f);
        let app = rel
            .components()
            .next()
            .map(|c| c.as_os_str().to_string_lossy().into_owned());
        if app.as_deref() == Some(NOT_AN_APP) {
            continue;
        }
        let text = std::fs::read_to_string(&f).map_err(|e| format!("{}: {e}", f.display()))?;
        sources.push((app.unwrap_or_default(), text));
    }
    Corpus::from_sources(sources)
}

/// The corpus sources at revision `rev` of the corpus repository `corpus`, read with git.
pub fn corpus_at_rev(corpus: &Path, rev: &str) -> Result<Corpus, String> {
    let ls = crate::base_oracle::git(corpus, &["ls-tree", "-r", "-z", "--name-only", rev, "--", "tests"])?;
    if !ls.status.success() {
        return Err(format!(
            "`{rev}` is not a revision of {}: {}",
            corpus.display(),
            String::from_utf8_lossy(&ls.stderr)
        ));
    }
    let paths: Vec<String> = String::from_utf8_lossy(&ls.stdout)
        .split('\0')
        .filter(|p| p.ends_with(".al") && !p.starts_with(&format!("tests/{NOT_AN_APP}/")))
        .map(str::to_string)
        .collect();
    let request: Vec<String> = paths.iter().map(|p| format!("{rev}:{p}")).collect();
    let texts = cat_files(corpus, &request)?;
    let sources = paths
        .iter()
        .zip(texts)
        .map(|(p, text)| {
            let app = p
                .strip_prefix("tests/")
                .and_then(|r| r.split('/').next())
                .unwrap_or_default();
            (app.to_string(), text)
        })
        .collect::<Vec<_>>();
    Corpus::from_sources(sources)
}

/// The texts of the blobs `<rev>:<path>` of `requests` in the repository `repo`, in order, read with one
/// `git cat-file --batch`. A request that names no blob is an error.
pub(crate) fn cat_files(repo: &Path, requests: &[String]) -> Result<Vec<String>, String> {
    let mut child = Command::new("git")
        .arg("-C")
        .arg(repo)
        .args(["cat-file", "--batch"])
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .spawn()
        .map_err(|e| format!("git cat-file: {e}"))?;
    let mut stdin = child.stdin.take().ok_or("git cat-file: no stdin")?;
    let request: String = requests.iter().map(|r| format!("{r}\n")).collect();
    let writer = std::thread::spawn(move || stdin.write_all(request.as_bytes()));
    let out = child.wait_with_output().map_err(|e| format!("git cat-file: {e}"))?;
    writer
        .join()
        .map_err(|_| "git cat-file: writer panicked")?
        .map_err(|e| format!("git cat-file: {e}"))?;
    // Each object: `<sha> blob <size>\n<bytes>\n`; a missing one: `<request> missing\n`.
    let (mut texts, mut at, b) = (Vec::with_capacity(requests.len()), 0, &out.stdout);
    for r in requests {
        let nl = b[at..]
            .iter()
            .position(|&c| c == b'\n')
            .ok_or("git cat-file: short output")?
            + at;
        let head = String::from_utf8_lossy(&b[at..nl]);
        let size: usize = match head.rsplit_once(' ') {
            Some((kind, size)) if kind.ends_with(" blob") => size.parse().ok(),
            _ => None,
        }
        .ok_or(format!("git cat-file {r}: {head}"))?;
        texts.push(String::from_utf8_lossy(&b[nl + 1..nl + 1 + size]).into_owned());
        at = nl + 1 + size + 1;
    }
    Ok(texts)
}

/// The corpus pull requests the assumption registry names, in its texts or as the pull request of an awaited case
/// (`awaiting.rs`): a pending citation must cite one of them.
pub fn registry_prs() -> BTreeSet<u32> {
    let mut prs = BTreeSet::new();
    for a in al_builtins::assumptions::Assumption::ALL {
        let i = a.info();
        for text in [i.assumed, i.tests, i.probe] {
            prs.extend(corpus_prs(text));
        }
        for case in i.awaiting.iter().flat_map(|w| w.cases) {
            if let Ok(crate::awaiting::Awaited::Citation(c)) = crate::awaiting::parse(case)
                && let citation::Status::Pending(n) = c.status
            {
                prs.insert(n);
            }
        }
    }
    prs
}

/// The corpus pull requests `text` names: `corpus PR <n>`, `corpus PR #<n>` or `corpus pull request <n>`, any case,
/// with `corpus` right before. A bare `PR <n>` is not read: the registry also names runner pull requests (review r1 of
/// PR 9432, M1).
fn corpus_prs(text: &str) -> Vec<u32> {
    let lower = text.to_ascii_lowercase();
    let mut out = Vec::new();
    for form in ["corpus pr ", "corpus pull request "] {
        for (k, _) in lower.match_indices(form) {
            let rest = lower[k + form.len()..].trim_start_matches('#');
            let n = rest.bytes().take_while(u8::is_ascii_digit).count();
            if let Ok(pr) = rest[..n].parse() {
                out.push(pr);
            }
        }
    }
    out
}

/// Whether the citation at `at` of `text` stands in a generated block of a markdown file and cites the corpus pull request
/// of no entry in `prs`: the row of an assumption this branch removes. A pull request leaves the tables of
/// `docs/probes-needed.md` alone, the merge train rewrites them (al-builtins `check_probes_table_unchanged`), and there
/// `check_probes_table` fails on a row without its entry.
fn row_of_a_removed_entry(text: &str, at: usize, c: &citation::Citation, prs: &BTreeSet<u32>) -> bool {
    matches!(c.status, citation::Status::Pending(n) if !prs.contains(&n))
        && !crate::citation_old::outside_generated(text)
            .iter()
            .any(|kept| kept.contains(&at))
}

/// Every citation in the citing texts of `root` (`citing_texts`) that does not resolve at the checkout
/// `corpus`, as `path:line: token: reason`, and the number of citations read. The row of a removed assumption is no error
/// (`row_of_a_removed_entry`).
pub fn check(root: &Path, corpus: &Path) -> Result<(Vec<String>, usize), String> {
    let pinned = corpus_at_checkout(corpus)?;
    let prs = registry_prs();
    let (mut errors, mut read) = (Vec::new(), 0);
    for (path, text) in citing_texts(root)? {
        for f in citation::find(&text) {
            read += 1;
            let line = text[..f.at.start].matches('\n').count() + 1;
            let token = &text[f.at.clone()];
            if matches!(&f.citation, Ok(c) if row_of_a_removed_entry(&text, f.at.start, c, &prs)) {
                continue;
            }
            // A token resolves and is written as it prints (reviews r1 L2 and r2 C2 of PR 9432), so a search for it
            // finds it.
            let r = f.citation.and_then(|c| {
                let k = citation::canonical(&c, &pinned, &prs)?;
                match k.to_string() == token {
                    true => Ok(()),
                    false => Err(format!("write it as {k}")),
                }
            });
            if let Err(e) = r {
                errors.push(format!("{}:{line}: {token}: {e}", path.display()));
            }
        }
    }
    Ok((errors, read))
}

/// Rewrites the citations of the citing texts (`citing_texts`) from the corpus at revision `old_rev` to the
/// checkout `corpus` (`citation::rewrite`, the rename map of the checkout). Returns the files it wrote and the notes.
pub fn rewrite_all(root: &Path, cfg: &OracleFile, old_rev: &str) -> Result<(Vec<PathBuf>, Vec<String>), String> {
    let corpus = root.join(&cfg.corpus_repo);
    let old = corpus_at_rev(&corpus, old_rev)?;
    let new = corpus_at_checkout(&corpus)?;
    let map = crate::base_oracle::rename_map_at_head(root, cfg)?;
    let (mut written, mut notes) = (Vec::new(), Vec::new());
    for (path, text) in citing_texts(root)? {
        let (out, n) = citation::rewrite(&text, &old, &new, &map);
        notes.extend(n.into_iter().map(|n| format!("{}: {n}", path.display())));
        if out != text {
            std::fs::write(root.join(&path), out).map_err(|e| format!("{}: {e}", path.display()))?;
            written.push(path);
        }
    }
    Ok((written, notes))
}

/// The UTF-8 files under `crates/` and `docs/` of `root`, the `CITING_FILES` that exist and the `differences.tsv` of
/// each neighbor folder, that hold `corpus` (paths relative to `root`), build output and hidden folders skipped.
fn citing_texts(root: &Path) -> Result<Vec<(PathBuf, String)>, String> {
    let mut files = Vec::new();
    for dir in CITING {
        walk(&root.join(dir), &mut files)?;
    }
    files.extend(CITING_FILES.iter().map(|f| root.join(f)).filter(|f| f.is_file()));
    if let Ok(folders) = std::fs::read_dir(root.join(NEIGHBORS)) {
        let mut entries: Vec<_> = folders
            .filter_map(|e| Some(e.ok()?.path().join(NEIGHBOR_ENTRIES)))
            .collect();
        entries.sort();
        files.extend(entries.into_iter().filter(|f| f.is_file()));
    }
    let mut out = Vec::new();
    for f in files {
        // A file that is not UTF-8 (an app package, an image) holds no citation.
        if let Ok(text) = std::fs::read_to_string(&f)
            && text.contains(citation::PREFIX)
        {
            out.push((f.strip_prefix(root).unwrap_or(&f).to_path_buf(), text));
        }
    }
    Ok(out)
}

/// Every file under `dir`, sorted; `target` and hidden folders skipped.
pub fn walk(dir: &Path, out: &mut Vec<PathBuf>) -> Result<(), String> {
    let mut entries: Vec<_> = std::fs::read_dir(dir)
        .map_err(|e| format!("{}: {e}", dir.display()))?
        .filter_map(Result::ok)
        .map(|e| e.path())
        .collect();
    entries.sort();
    for p in entries {
        let name = p
            .file_name()
            .map(|n| n.to_string_lossy().into_owned())
            .unwrap_or_default();
        if p.is_dir() {
            if name != "target" && !name.starts_with('.') {
                walk(&p, out)?;
            }
        } else {
            out.push(p);
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Corpus-detach step 4: the strict-order list names codeunits by token, so the check resolves it and a bump
    /// rewrites it like a citation of `crates/` or `docs/`.
    #[test]
    fn the_strict_order_list_is_a_citing_text() {
        let d = tempfile::tempdir().unwrap();
        for dir in ["crates", "docs", "metrics"] {
            std::fs::create_dir_all(d.path().join(dir)).unwrap();
        }
        let list = format!("{}:\"CU P7 B Reader\"\n", citation::PREFIX);
        std::fs::write(d.path().join(crate::strict_order::LIST), &list).unwrap();
        let texts = citing_texts(d.path()).unwrap();
        assert_eq!(texts, vec![(PathBuf::from(crate::strict_order::LIST), list)]);
    }

    /// Corpus-detach step 4: a neighbor folder's `differences.tsv` names its PINNED cases by token, so the check
    /// resolves them and a bump rewrites them. The apps of the folders are not read.
    #[test]
    fn the_neighbor_differences_files_are_citing_texts() {
        let d = tempfile::tempdir().unwrap();
        for dir in ["crates", "docs"] {
            std::fs::create_dir_all(d.path().join(dir)).unwrap();
        }
        let folder = d.path().join(NEIGHBORS).join("topic");
        std::fs::create_dir_all(folder.join("src")).unwrap();
        let row = format!("P::A\tPINNED {}:\"CU P7 B Reader\"/ReadsTheFlag\n", citation::PREFIX);
        std::fs::write(folder.join(NEIGHBOR_ENTRIES), &row).unwrap();
        std::fs::write(folder.join("src/Test.al"), "// see corpus:\"Other\"\n").unwrap();
        let texts = citing_texts(d.path()).unwrap();
        assert_eq!(
            texts,
            vec![(PathBuf::from("tests/neighbors/topic/differences.tsv"), row)]
        );
    }

    #[test]
    fn only_a_pull_request_named_as_a_corpus_one_is_read() {
        assert_eq!(corpus_prs("runner PR 7870; see PR 8541"), Vec::<u32>::new());
        assert_eq!(
            corpus_prs("Corpus PR 1594 (x), corpus PR #1600, Corpus pull request 1633"),
            vec![1594, 1600, 1633]
        );
    }

    /// A pull request that removes an assumption leaves its generated row in `docs/probes-needed.md` to the merge train.
    /// The same citation outside the table, or a pinned one in it, is still checked.
    #[test]
    fn the_generated_row_of_a_removed_assumption_is_no_error() {
        let d = tempfile::tempdir().unwrap();
        for dir in ["crates", "docs", "corpus/tests"] {
            std::fs::create_dir_all(d.path().join(dir)).unwrap();
        }
        let pending = format!("{}-pr4000000:\"CU Gone\"/A", citation::PREFIX);
        let pinned = format!("{}:\"CU Gone\"/B", citation::PREFIX);
        let doc = format!("<!-- t:begin (generated by x) -->\n| {pending} | {pinned} |\n<!-- t:end -->\n{pending}\n");
        std::fs::write(d.path().join("docs/p.md"), doc).unwrap();
        let (errors, read) = check(d.path(), &d.path().join("corpus")).unwrap();
        assert_eq!(read, 3);
        let places: Vec<_> = errors.iter().map(|e| &e[..12]).collect();
        assert_eq!(places, ["docs/p.md:2:", "docs/p.md:4:"], "{errors:?}");
    }
}
