//! The rule of `Session::enter` (ADR-062 stage 3): a session writes the instance stamp from its own permissions as the first act of
//! every method that creates AL values or instances or runs AL code, because the stamp is a thread-local that `Value::default_for`
//! (no session) reads. A new method that makes an instance or runs AL code must call `enter()` first: add it to `ENTRY_POINTS`.

use std::path::{Path, PathBuf};

/// (file under `crates/al-vm/src`, the fn) that must call `self.enter()` before it makes a value, an instance or runs AL code.
const ENTRY_POINTS: &[(&str, &str)] = &[
    ("lib.rs", "default_value"),
    ("lib.rs", "instance"),
    ("lib.rs", "table_instance"),
    ("lib.rs", "call_with_facts"),
    ("lib.rs", "call_parameterless_subscriber"),
    ("lib.rs", "born_now"),
    ("raise_to.rs", "raise_to"),
    ("dispatch.rs", "static_instance"),
];

/// Files that read an instance's stamp from a frozen image (`born` is set explicitly) or only take an instance apart.
const EXEMPT: &[&str] = &["login_image/thaw.rs", "login_image/freeze.rs", "state_render.rs"];

fn src() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join("src")
}

fn rs_files(dir: &Path, out: &mut Vec<PathBuf>) {
    for e in std::fs::read_dir(dir).expect("src") {
        let p = e.expect("entry").path();
        if p.is_dir() {
            rs_files(&p, out);
        } else if p.extension().is_some_and(|x| x == "rs") {
            out.push(p);
        }
    }
}

/// The text of the fn whose name is `name` in `text`, from its signature to the next fn at the same indentation.
fn body_of<'a>(text: &'a str, name: &str) -> Option<&'a str> {
    let at = ["pub fn ", "pub(crate) fn ", "fn "]
        .iter()
        .filter_map(|k| text.find(&format!("{k}{name}(")))
        .min()?;
    let rest = &text[at..];
    let end = rest[1..]
        .find("\n    fn ")
        .or_else(|| rest[1..].find("\n    pub"))
        .map_or(rest.len(), |e| e + 1);
    Some(&rest[..end])
}

#[test]
fn every_entry_point_writes_the_stamp_first() {
    for (file, name) in ENTRY_POINTS {
        let text = std::fs::read_to_string(src().join(file)).expect("file");
        let body = body_of(&text, name).unwrap_or_else(|| panic!("{file}: no fn {name}"));
        let first = body
            .find("enter()")
            .unwrap_or_else(|| panic!("{file}: {name} does not call enter()"));
        let open = body.find('{').expect("a body");
        assert!(open < first, "{file}: {name} calls enter() outside its body");
        let before = &body[open..first];
        assert!(
            !before.contains("slot_default") && !before.contains("Instance {") && !before.contains("call_with_facts("),
            "{file}: {name} makes a value or runs code before enter()"
        );
    }
}

#[test]
fn every_instance_a_session_makes_comes_after_an_enter() {
    let mut files = Vec::new();
    rs_files(&src(), &mut files);
    for f in files {
        let rel = f
            .strip_prefix(src())
            .expect("under src")
            .to_string_lossy()
            .replace('\\', "/");
        if EXEMPT.contains(&rel.as_str()) || rel.contains("tests") {
            continue;
        }
        let text = std::fs::read_to_string(&f).expect("file");
        for (i, _) in text.match_indices("Instance {\n") {
            if text[..i].chars().next_back().is_some_and(|c| c.is_alphanumeric()) {
                continue;
            }
            let line_start = text[..i].rfind('\n').map_or(0, |n| n + 1);
            let head = &text[line_start..i + 9];
            if head.trim_start().starts_with("//")
                || head.contains("struct ")
                || head.contains("impl ")
                || head.contains("let Instance")
            {
                continue;
            }
            // The enclosing fn: the nearest signature above the literal.
            let fn_at = [
                "\n    pub fn ",
                "\n    pub(crate) fn ",
                "\n    fn ",
                "\npub fn ",
                "\nfn ",
            ]
            .iter()
            .filter_map(|k| text[..i].rfind(k))
            .max()
            .unwrap_or_else(|| panic!("{rel}: an Instance literal outside a fn"));
            let span = &text[fn_at..i];
            assert!(
                span.contains("enter()") || span.contains("born_now()"),
                "{rel}: an Instance made without a prior self.enter() or born_now():\n{}",
                &text[line_start..i + 40]
            );
        }
    }
}
