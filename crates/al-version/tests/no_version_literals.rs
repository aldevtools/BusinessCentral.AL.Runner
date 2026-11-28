//! All version logic is data or a gate (ADR-015 3.4 point 6). Outside `al-version`, library
//! code must not spell a BC version: no `BC27`-style symbol, no `27.5`, and no comparison of a
//! `major` with a number. Comments, `#[cfg(test)]` modules (at the end of a file) and files that are test code (the
//! rule of `al-test-cli/tests/rust_scan/test_code.rs`) are skipped.

// The one owner of "which files are test code"; std only, so this crate can include it without a dependency.
#[path = "../../al-test-cli/tests/rust_scan/test_code.rs"]
mod test_code;

use std::collections::BTreeMap;
use std::path::{Path, PathBuf};
use test_code::test_code_files;

fn rust_files(dir: &Path, out: &mut Vec<PathBuf>) {
    for e in std::fs::read_dir(dir).unwrap() {
        let p = e.unwrap().path();
        if p.is_dir() {
            rust_files(&p, out);
        } else if p.extension().is_some_and(|x| x == "rs") {
            out.push(p);
        }
    }
}

/// Why `line` spells a version, if it does.
fn offence(line: &str) -> Option<&'static str> {
    let b = line.as_bytes();
    let mut i = 0;
    while let Some(at) = line[i..].find("BC") {
        let rest = line[i + at + 2..].trim_start_matches(' ');
        let digits = rest.bytes().take_while(u8::is_ascii_digit).count();
        if digits >= 2 && !line[..i + at].ends_with(|c: char| c.is_ascii_alphanumeric() || c == '_') {
            return Some("a BC version name");
        }
        i += at + 2;
        if i >= b.len() {
            break;
        }
    }
    if line.contains("27.5") {
        return Some("27.5");
    }
    let mut i = 0;
    while let Some(at) = line[i..].find("major") {
        let rest = line[i + at + 5..].trim_start();
        for op in ["==", ">=", "<=", "!=", "<", ">"] {
            if let Some(r) = rest.strip_prefix(op) {
                if r.trim_start().starts_with(|c: char| c.is_ascii_digit()) {
                    return Some("a major compared with a number");
                }
            }
        }
        i += at + 5;
    }
    None
}

#[test]
fn no_crate_outside_al_version_spells_a_bc_version() {
    let crates = Path::new(env!("CARGO_MANIFEST_DIR")).join("..");
    let mut bad = Vec::new();
    for c in std::fs::read_dir(&crates).unwrap() {
        let c = c.unwrap().path();
        if c.file_name().is_some_and(|n| n == "al-version") || !c.join("src").is_dir() {
            continue;
        }
        let src = c.join("src");
        let mut paths = Vec::new();
        rust_files(&src, &mut paths);
        let files: BTreeMap<PathBuf, String> = paths
            .into_iter()
            .map(|f| {
                let t = std::fs::read_to_string(&f).unwrap();
                (f, t)
            })
            .collect();
        let tests = test_code_files(&src, &files);
        for (f, text) in files.iter().filter(|(f, _)| !tests.contains(*f)) {
            let live = text.split("#[cfg(test)]").next().unwrap();
            for (n, line) in live.lines().enumerate() {
                if line.trim_start().starts_with("//") {
                    continue;
                }
                if let Some(why) = offence(line) {
                    bad.push(format!("{}:{}: {why}: {}", f.display(), n + 1, line.trim()));
                }
            }
        }
    }
    assert!(
        bad.is_empty(),
        "version literals outside al-version:\n{}",
        bad.join("\n")
    );
}

#[test]
fn the_scanner_finds_what_it_should() {
    assert!(offence("let s = \"BC27PLUS\";").is_some());
    // A minor symbol (ADR-078 point 3) spells a version too.
    assert!(offence("let s = \"BC29_1PLUS\";").is_some());
    assert!(offence("x == \"BC 29\"").is_some());
    assert!(offence("if v.major >= 29 {").is_some());
    assert!(offence("let v = \"27.5\";").is_some());
    assert!(offence("let a = v.major;").is_none());
    assert!(offence("wanted.major < al_version::MIN_BC_MAJOR").is_none());
    assert!(offence("fn abc12() {}").is_none());
}

/// `(path, text)` pairs as a file map under `src`.
fn tree(files: &[(&str, &str)]) -> BTreeMap<PathBuf, String> {
    files
        .iter()
        .map(|(p, t)| (Path::new("src").join(p), t.to_string()))
        .collect()
}

fn skipped(files: &[(&str, &str)]) -> Vec<String> {
    test_code_files(Path::new("src"), &tree(files))
        .iter()
        .map(|p| p.strip_prefix("src").unwrap().display().to_string())
        .collect()
}

// Issue 8565: a file is skipped because its parent declares it under `#[cfg(test)]`, not because of its name.
#[test]
fn a_file_named_like_a_test_but_declared_without_cfg_test_is_scanned() {
    let files = [
        ("lib.rs", "mod tests;\nmod foo_tests;\n"),
        ("tests.rs", ""),
        ("foo_tests.rs", ""),
    ];
    assert!(skipped(&files).is_empty());
}

#[test]
fn a_file_declared_under_cfg_test_is_skipped_whatever_its_name() {
    let files = [
        ("lib.rs", "pub mod a;\n#[cfg(test)]\nmod checks;\n"),
        (
            "a.rs",
            "#[cfg(test)]\n#[path = \"a_cases.rs\"]\nmod cases;\nmod live;\n",
        ),
        ("a/live.rs", ""),
        ("a_cases.rs", ""),
        ("checks.rs", ""),
    ];
    assert_eq!(skipped(&files), ["a_cases.rs", "checks.rs"]);
}

// A module file below a test module is test code too, at any depth, in a `mod.rs` folder or a `name.rs` one.
#[test]
fn a_file_below_a_test_module_is_skipped() {
    let files = [
        ("main.rs", "mod m;\n"),
        ("m/mod.rs", "#[cfg(test)]\nmod tests;\n"),
        ("m/tests.rs", "mod deep;\n"),
        ("m/tests/deep.rs", "mod deeper;\n"),
        ("m/tests/deep/deeper.rs", ""),
    ];
    assert_eq!(
        skipped(&files),
        ["m/tests/deep/deeper.rs", "m/tests/deep.rs", "m/tests.rs"]
    );
}

#[test]
fn a_file_no_module_declares_is_scanned() {
    assert!(skipped(&[("lib.rs", ""), ("stray_tests.rs", "")]).is_empty());
}

// A file declared twice is test code only when every declaration is: a `#[cfg(test)]` `#[path]` declaration of a
// production file (as `alrunner-cli/src/version.rs` has) does not hide it from the scan, whichever file sorts last.
#[test]
fn a_production_file_also_declared_under_cfg_test_is_scanned_in_either_file_order() {
    let later = [
        ("lib.rs", "mod b;\nmod z;\n"),
        ("b.rs", ""),
        ("z.rs", "#[cfg(test)]\n#[path = \"b.rs\"]\nmod b2;\n"),
    ];
    assert!(skipped(&later).is_empty(), "{:?}", skipped(&later));
    let earlier = [
        ("a.rs", "#[cfg(test)]\n#[path = \"b.rs\"]\nmod b2;\n"),
        ("b.rs", ""),
        ("lib.rs", "mod a;\nmod b;\n"),
    ];
    assert!(skipped(&earlier).is_empty(), "{:?}", skipped(&earlier));
}

// A file that says `#![cfg(test)]` is test code wherever it is declared.
#[test]
fn a_file_that_says_cfg_test_inside_is_skipped() {
    let files = [("lib.rs", "mod checks;\n"), ("checks.rs", "#![cfg(test)]\n")];
    assert_eq!(skipped(&files), ["checks.rs"]);
}
