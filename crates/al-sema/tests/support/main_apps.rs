//! `corpus_app` of `oracle/oracle.toml` for the tests of the crates below `al-test-cli`, whose `MainApps` owns the list
//! and which they cannot depend on. `al-test-cli/tests/suite/two_main_apps.rs` compares this reader with that owner.

use std::path::{Path, PathBuf};

/// The corpus main app folders of the repository at `root`, in the order `corpus_app` lists them.
pub fn main_app_folders(root: &Path) -> Vec<PathBuf> {
    let path = root.join("oracle/oracle.toml");
    let text = std::fs::read_to_string(&path).unwrap_or_else(|e| panic!("{}: {e}", path.display()));
    let oracle: toml::Table = toml::from_str(&text).unwrap_or_else(|e| panic!("{}: {e}", path.display()));
    let apps = match &oracle["corpus_app"] {
        toml::Value::Array(list) => list.clone(),
        one => vec![one.clone()],
    };
    apps.iter()
        .map(|a| root.join(a.as_str().expect("corpus_app names folders")))
        .collect()
}
