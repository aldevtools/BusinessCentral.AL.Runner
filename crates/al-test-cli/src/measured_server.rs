//! `metrics/measured-server.txt`: what the server that the pinned corpus was measured on answers to
//! `Session.ApplicationIdentifier()`, so a corpus run is compared with that server. al-runner does not read it and
//! answers 'NAV' (al-runner issue 12168; deleted with it, issue 12171).

use std::path::Path;

/// The file, relative to the repository root.
pub const FILE: &str = "metrics/measured-server.txt";

/// The corpus commit and the identifier that `text` names: one line `<commit> <identifier>`; `#` starts a comment line.
pub fn parse(text: &str) -> Result<(&str, &str), String> {
    let mut lines = text
        .lines()
        .map(str::trim)
        .filter(|l| !l.is_empty() && !l.starts_with('#'));
    match (
        lines.next().map(|l| l.split_whitespace().collect::<Vec<_>>()),
        lines.next(),
    ) {
        (Some(words), None) if words.len() == 2 && words[0].len() == 40 => Ok((words[0], words[1])),
        _ => Err(format!(
            "{FILE}: one line `<40-digit corpus commit> <identifier>` is expected"
        )),
    }
}

/// The line of the run's report when the measured value is not al-runner's answer (al-runner issue 12168): a test that
/// reads it is compared with the server, not with what al-runner answers.
pub fn report_line(identifier: &str) -> Option<String> {
    let runner = al_builtins::native::DEFAULT_APPLICATION_IDENTIFIER;
    (identifier != runner)
        .then(|| format!("measured server value {identifier}, al-runner answers {runner} (issue 12168)"))
}

/// The identifier for the repository at `root`; `None` where there is no file.
pub fn identifier(root: &Path) -> Result<Option<String>, String> {
    let path = root.join(FILE);
    match std::fs::read_to_string(&path) {
        Ok(text) => parse(&text).map(|(_, identifier)| Some(identifier.to_string())),
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => Ok(None),
        Err(e) => Err(format!("{}: {e}", path.display())),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// A corpus bump cannot keep the line unseen: it names the commit of the `corpus` submodule it was read for.
    #[test]
    fn the_measured_identifier_belongs_to_the_corpus_pin() {
        let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../..");
        let text = std::fs::read_to_string(root.join(FILE)).unwrap();
        let (commit, _) = parse(&text).unwrap();
        let out = std::process::Command::new("git")
            .arg("-C")
            .arg(&root)
            .args(["ls-files", "--stage", "corpus"])
            .output()
            .unwrap();
        let staged = String::from_utf8(out.stdout).unwrap();
        let pinned = staged.split_whitespace().nth(1).expect("the corpus submodule");
        assert_eq!(
            commit, pinned,
            "the corpus pin moved: state in {FILE} what the new pin's server answers"
        );
    }

    #[test]
    fn the_report_names_a_measured_value_that_al_runner_does_not_answer() {
        assert_eq!(
            report_line("FIN").as_deref(),
            Some("measured server value FIN, al-runner answers NAV (issue 12168)")
        );
        assert_eq!(report_line("NAV"), None);
    }

    #[test]
    fn anything_but_one_commit_and_identifier_is_an_error() {
        let commit = "0".repeat(40);
        assert_eq!(parse(&format!("# c\n\n{commit} NAV\n")), Ok((commit.as_str(), "NAV")));
        for bad in ["", "NAV\n", "abc NAV\n", &format!("{commit} NAV\n{commit} FIN\n")] {
            assert!(parse(bad).is_err(), "{bad:?}");
        }
    }
}
