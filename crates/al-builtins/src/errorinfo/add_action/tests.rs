//! The name rule and the parameter types of `check`. What a call answers is tested with AL code in
//! `crates/al-vm/tests/language/error_info_add_action.rs`.

use super::{Parameter, UNKNOWN_OPTION_TYPES, names, parameter};
use crate::library_kind::LibraryKind;
use crate::native::DeclaredParameter;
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

/// The option types this module names are ones the front end knows as platform types, and a user Option with the members of one
/// is none of them.
#[test]
fn a_platform_option_type_is_known_by_its_name_and_not_by_its_members() {
    let of = |ty: RtType, name: Option<&str>| {
        parameter(&DeclaredParameter {
            ty,
            platform_option: name.map(Into::into),
        })
    };
    for (name, ty) in UNKNOWN_OPTION_TYPES {
        let unknown = Parameter::Unknown(ty.into());
        if let Some(members) = sysenum::option_members(name) {
            let option = RtType::Option(members.into());
            assert_eq!(of(option.clone(), Some(name)), unknown, "{name}");
            assert_eq!(of(option, None), Parameter::PassedOver, "{name}");
        } else {
            assert_eq!(of(RtType::Library(name.into()), None), unknown, "{name}");
        }
    }
    let option = |name: &str| RtType::Option(sysenum::option_members(name).unwrap().into());
    assert_eq!(of(option("ErrorType"), Some("ErrorType")), Parameter::PassedOver);
    assert_eq!(of(option("ErrorType"), Some("NoSuchType")), Parameter::NotMeasured);
    assert_eq!(of(RtType::Library("NoSuchType".into()), None), Parameter::NotMeasured);
    assert_eq!(
        of(RtType::Library(LibraryKind::NumberSequence), None),
        Parameter::NotMeasured
    );
    assert_eq!(of(RtType::DotNet(0), None), Parameter::NotMeasured);
}
