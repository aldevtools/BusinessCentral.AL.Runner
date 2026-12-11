//! al-runner issue 10185: AL0112 for `[Scope(@'Cloud')]` (must-not-compile 4010-verbatim-literal-scope-attribute of corpus pull
//! request 1892). Plain `[Scope('Cloud')]` compiles; another verbatim argument is not judged.

use super::*;

fn al0112(arg: &str) -> Vec<String> {
    let src = format!("codeunit 50000 C {{ [Scope({arg})] procedure P() begin end; }}");
    let ws = load(&[&src]);
    check_workspace(&ws)
        .into_iter()
        .filter(|d| d.code == "AL0112")
        .map(|d| d.message)
        .collect()
}

#[test]
fn scope_cloud_written_verbatim_is_al0112() {
    assert_eq!(
        al0112("@'Cloud'"),
        vec!["'@''Cloud''' is not a valid attribute".to_string()]
    );
}

#[test]
fn scope_cloud_written_plain_and_unmeasured_verbatim_arguments_are_not_judged() {
    assert!(al0112("'Cloud'").is_empty());
    assert!(al0112("@'OnPrem'").is_empty());
}

// The must-not-compile harness checks AL0112 only for the text this front end reports; the other invalid attributes of
// cases 0221, 0968, 0971 and 0987 stay not checked.
#[test]
fn al0112_is_checked_only_for_scope_cloud_written_verbatim() {
    assert_eq!(
        not_checked_reason_for("AL0112", "'@''Cloud''' is not a valid attribute"),
        None
    );
    assert!(not_checked_reason_for("AL0112", "RequiredPending is not a valid attribute").is_some());
}
