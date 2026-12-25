//! Corpus discovery: which test codeunits exist, which area folder each lives
//! in, and which `[Test]` procedures it declares.
//!
//! This is a deliberately shallow text scan, good enough to attribute oracle
//! cases to areas before the real parser exists. It is replaced by `al-syntax`
//! once the parser covers the corpus.
//!
//! Corpus discovery: test codeunits, their area folder and file. Entry points: `discover`,
//! `CorpusIndex`, `TestCodeunit`.

use rayon::prelude::*;
use std::collections::BTreeMap;
use std::path::{Path, PathBuf};

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TestCodeunit {
    pub id: u32,
    /// As declared (the strict-order list names codeunits, `strict_order.rs`).
    pub name: String,
    pub area: String,
    pub file: PathBuf,
    /// The position of its main app (`MainApps::discover`); 0 in the index of one app.
    pub app: usize,
    pub tests: Vec<String>,
}

#[derive(Debug, Default)]
pub struct CorpusIndex {
    pub codeunits: BTreeMap<u32, TestCodeunit>,
    /// Every `.al` file under the app root, sorted.
    pub files: Vec<PathBuf>,
}

impl CorpusIndex {
    /// The position of the main app that declares `codeunit` (`MainApps::discover`); 0 when none does.
    pub fn app_of(&self, codeunit: u32) -> usize {
        self.codeunits.get(&codeunit).map_or(0, |c| c.app)
    }

    pub fn area_of(&self, codeunit: u32) -> Option<&str> {
        self.codeunits.get(&codeunit).map(|c| c.area.as_str())
    }
}

pub fn discover(app_root: &Path) -> std::io::Result<CorpusIndex> {
    let mut ix = CorpusIndex::default();
    walk(app_root, &mut ix.files)?;
    ix.files.sort();
    // Reading and scanning every file is the bulk of the work; the files are independent, so
    // they go on all cores. The merge below stays in file order (the later file wins an id) and
    // reports the first error in file order.
    let scanned: Vec<std::io::Result<Vec<_>>> = ix
        .files
        .par_iter()
        .map(|file| {
            Ok(al_testrun::discover::test_codeunits_named(&std::fs::read_to_string(
                file,
            )?))
        })
        .collect();
    for (file, found) in ix.files.iter().zip(scanned) {
        let rel = file.strip_prefix(app_root).unwrap_or(file);
        let area = match rel.components().next() {
            Some(c) if rel.components().count() > 1 => c.as_os_str().to_string_lossy().into_owned(),
            _ => String::new(),
        };
        for (id, name, tests) in found? {
            ix.codeunits.insert(
                id,
                TestCodeunit {
                    id,
                    name,
                    area: area.clone(),
                    file: file.clone(),
                    app: 0,
                    tests,
                },
            );
        }
    }
    Ok(ix)
}

/// The `.al` files under `dir`, in the order the folder lists them.
pub(crate) fn walk(dir: &Path, out: &mut Vec<PathBuf>) -> std::io::Result<()> {
    for entry in std::fs::read_dir(dir)? {
        let p = entry?.path();
        if p.is_dir() {
            walk(&p, out)?;
        } else if p.extension().is_some_and(|e| e.eq_ignore_ascii_case("al")) {
            out.push(p);
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs;

    fn write(root: &Path, rel: &str, src: &str) {
        let p = root.join(rel);
        fs::create_dir_all(p.parent().unwrap()).unwrap();
        fs::write(p, src).unwrap();
    }

    fn corpus() -> tempfile::TempDir {
        let d = tempfile::tempdir().unwrap();
        write(
            d.path(),
            "text/TestText.al",
            "codeunit 60100 \"Test Text\"\n{\n    Subtype = Test;\n\n    [Test]\n    procedure Text_A_Works()\n    begin\n    end;\n\n    [Test]\n    [HandlerFunctions('H')]\n    procedure Text_B_Works()\n    begin\n    end;\n\n    procedure Helper()\n    begin\n    end;\n}\n",
        );
        write(
            d.path(),
            "record/deep/TestRec.al",
            "// [Test] in a comment is not a test\ncodeunit 60200 TestRec\n{\n    Subtype=Test;\n    [Test]\n    procedure Rec_A()\n    begin\n    end;\n}\n",
        );
        write(
            d.path(),
            "_fixtures/Helper.al",
            "codeunit 60021 Assert\n{\n    procedure IsTrue()\n    begin\n    end;\n}\n",
        );
        d
    }

    #[test]
    fn finds_test_codeunits_and_their_area_folder() {
        let d = corpus();
        let ix = discover(d.path()).unwrap();
        assert_eq!(ix.codeunits.keys().copied().collect::<Vec<_>>(), vec![60100, 60200]);
        assert_eq!(ix.area_of(60100), Some("text"));
        assert_eq!(ix.area_of(60200), Some("record"));
        assert_eq!(
            (ix.codeunits[&60100].name.as_str(), ix.codeunits[&60200].name.as_str()),
            ("Test Text", "TestRec")
        );
    }

    #[test]
    fn non_test_codeunits_are_not_indexed() {
        let d = corpus();
        assert_eq!(discover(d.path()).unwrap().area_of(60021), None);
    }

    #[test]
    fn lists_test_procedures_including_ones_with_more_attributes() {
        let d = corpus();
        let ix = discover(d.path()).unwrap();
        assert_eq!(ix.codeunits[&60100].tests, vec!["Text_A_Works", "Text_B_Works"]);
        assert_eq!(ix.codeunits[&60200].tests, vec!["Rec_A"]);
    }

    #[test]
    fn lists_every_al_file() {
        let d = corpus();
        assert_eq!(discover(d.path()).unwrap().files.len(), 3);
    }

    #[test]
    fn the_later_file_wins_when_two_files_declare_the_same_codeunit_id() {
        let d = corpus();
        write(
            d.path(),
            "zeta/Dup.al",
            "codeunit 60100 Dup\n{\n    Subtype = Test;\n    [Test]\n    procedure Only_Z()\n    begin\n    end;\n}\n",
        );
        let ix = discover(d.path()).unwrap();
        assert_eq!(ix.area_of(60100), Some("zeta"));
        assert_eq!(ix.codeunits[&60100].tests, vec!["Only_Z"]);
    }

    #[test]
    fn an_unreadable_file_is_an_error() {
        let d = corpus();
        std::fs::write(d.path().join("text/Bad.al"), [0xff, 0xfe, 0xfd]).unwrap();
        assert!(discover(d.path()).is_err());
    }
}
