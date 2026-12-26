//! The name rule and the parameter types of `check`. What a call answers is tested with AL code in
//! `crates/al-vm/tests/language/error_info_add_action.rs`.

use super::{Answer, names, types};
use crate::native::DeclaredParameter;

/// corpus PR 2753: ErrorInfo_AddAction_MethodNameAgainstLongerNames_Matches,
/// ErrorInfo_AddAction_LongerOwnName_CountsAfterSpaceOrUnderscore.
#[test]
fn a_longer_name_counts_after_a_space_an_underscore_or_a_quote() {
    for (declared, method) in [
        ("Run", "rUN"),
        ("Run it", "Run"),
        ("Run_It", "Run"),
        ("Run ", "Run"),
        ("Hoo\"Bar", "Hoo"),
        ("Foo Bar", "Foo_Bar"),
        ("Foo Bar", "foo_bar"),
        ("Foo_Bar", "Foo"),
        ("_Koo", "_Koo"),
        ("Größe", "größe"),
        ("Öl", "öl"),
    ] {
        assert!(names(declared, method), "{declared} by {method}");
    }
    for (declared, method) in [
        ("RunIt", "Run"),
        ("Run2", "Run"),
        ("DoRun", "Run"),
        ("Run-it", "Run"),
        ("Run%", "Run"),
        ("Run", "Run "),
        ("Foo Bar", "Foo Bar"),
        ("Foo Bar", "Foo Ba"),
        ("Foo Bar", "Fo"),
        ("Ioo-Bar", "Ioo-Bar"),
        ("1Loo", "1Loo"),
        ("_Koo", ""),
        ("Foo", ""),
        ("Foo", "Foo_"),
    ] {
        assert!(!names(declared, method), "{declared} by {method}");
    }
}

fn of(type_name: &str, array: bool) -> Option<Answer> {
    types::answer(&DeclaredParameter {
        type_name: type_name.into(),
        array,
    })
}

#[test]
fn the_declared_type_decides_in_any_letter_case() {
    let raises = |ty: &str| Some(Answer::Raises(format!("Microsoft.Dynamics.Nav.{ty}")));
    assert_eq!(of("errorinfo", false), Some(Answer::Handles));
    assert_eq!(of("DotNet", false), Some(Answer::Handles));
    assert_eq!(of("ACTION", false), raises("Types.FormResult"));
    assert_eq!(of("Option", false), Some(Answer::PassedOver));
    assert_eq!(of("List", false), Some(Answer::PassedOver));
    assert_eq!(
        of("Record", true),
        raises("Runtime.NavArray`1[Microsoft.Dynamics.Nav.Runtime.INavRecordHandle]")
    );
}

/// A type the compiler gets later has no row, and no answer is made up for it.
#[test]
fn a_type_without_a_row_has_no_answer() {
    assert_eq!(of("NoSuchType", false), None);
    assert_eq!(of("NoSuchType", true), None);
    assert_eq!(of("List", true), None);
}
