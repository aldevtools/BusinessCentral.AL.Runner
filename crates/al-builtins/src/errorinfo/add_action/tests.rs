//! The name rule and the parameter types of `check`. What a call answers is tested with AL code in
//! `crates/al-vm/tests/language/error_info_add_action.rs`.

use super::{Parameter, REFUSED_OPTION_TYPES, names, parameter};
use crate::sysenum;
use crate::value::RtType;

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

/// corpus PR 2753: the 20 option types of ErrorInfo_AddAction_OptionTypeParameter_*, and the option types of codeunit
/// "ERR AddAct Run Others".
#[test]
fn the_platform_option_types_bc_refuses_are_told_from_the_ones_it_passes_over() {
    let of = |name: &str| sysenum::option_members(name).map(|m| parameter(&RtType::Option(m.into())));
    for name in REFUSED_OPTION_TYPES {
        // PromptMode has no list under its name: a parameter of it is `LibraryKind::Other`.
        let of_name = of(name).unwrap_or_else(|| parameter(&RtType::Library(name.into())));
        assert_eq!(of_name, Parameter::Refused, "{name}");
    }
    for name in [
        "DataClassification",
        "DataScope",
        "ErrorType",
        "IsolationLevel",
        "PageBackgroundTaskErrorLevel",
        "ReportLayoutType",
        "TestPermissions",
        "WebServiceActionResultCode",
    ] {
        assert_eq!(of(name), Some(Parameter::PassedOver), "{name}");
    }
    assert_eq!(parameter(&RtType::Library("NoSuchType".into())), Parameter::NotMeasured);
    assert_eq!(parameter(&RtType::DotNet(0)), Parameter::NotMeasured);
}
