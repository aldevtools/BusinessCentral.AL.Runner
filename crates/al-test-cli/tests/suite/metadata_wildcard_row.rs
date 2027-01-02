//! The rows of permission sets that grant whole object types (crates/al-vm/src/platform/whole_type_grants.rs): `page * = X` in
//! Metadata Permission (corpus:"LT CO Permission Leads"/WildcardPagePermission_MetadataPermissionRows_CO), the other measured
//! grants in all three tables (corpus:"PERM Wildcard Grant Rows"). A set of any other shape keeps the refusal.

use super::y48_platform_probes::outcomes_alone;
use al_test_cli::report::Outcome;

const SETS: &str = r#"
permissionset 50100 "W Page X" { Assignable = true; Permissions = page * = X; }
permissionset 50101 "W Table X" { Assignable = true; Permissions = table * = X; }
permissionset 50102 "W Page RX" { Assignable = true; Permissions = page * = RX; }
permissionset 50103 "W Page Mixed" { Assignable = true; Permissions = page * = X, codeunit T = X; }
permissionset 50104 "W Codeunit X" { Assignable = true; Permissions = codeunit * = X; }
permissionset 50105 "W Not Assignable" { Assignable = false; Permissions = page * = X; }
permissionset 50106 "W No Assignable" { Permissions = page * = X; }
permissionset 50107 "W Includes" { Assignable = true; IncludedPermissionSets = "W Page X"; Permissions = page * = X; }
permissionset 50108 "W Excludes" { Assignable = true; ExcludedPermissionSets = "W Page X"; Permissions = page * = X; }
permissionset 50109 "W Extended" { Assignable = true; Permissions = page * = X; }
permissionsetextension 50110 "W Ext" extends "W Extended" { Permissions = codeunit T = X; }
permissionset 50112 "W Table Mixed" { Assignable = true; Permissions = table * = X, codeunit * = X, codeunit T = x; }
permissionset 50111 "W Caption Upper" { Assignable = true; Caption = 'Wild caption'; Permissions = PAGE * = X; }
"#;

fn src() -> String {
    let test = |name: &str, role: &str| {
        format!(
            r#"  [Test] procedure {name}() var M: Record "Metadata Permission"; R: Text; begin
    M.SetRange("Role ID", '{role}'); if M.FindSet() then repeat
      R += Format(M."Object Type") + ' ' + Format(M."Object ID") + ' X=' + Format(M."Execute Permission") + ';';
    until M.Next() = 0; Error(R); end;
"#
        )
    };
    let expanded = |name: &str, read: &str| {
        format!(
            r#"  [Test] procedure {name}() var E: Record "Expanded Permission"; begin
    E.SetRange("Role ID", 'W TABLE MIXED'); E.SetRange("Object ID", Codeunit::T); E.FindFirst(); Error('%1', {read}); end;
"#
        )
    };
    format!(
        "{SETS}\ncodeunit 50000 T {{ Subtype = Test;\n{}{}{}{}{}{}{}{}{}{}{}{}{}}}\n",
        expanded("NamedCount", "E.Count()"),
        expanded("NamedLevel", r#"E."Execute Permission""#),
        test("PageX", "W PAGE X"),
        test("TableX", "W TABLE X"),
        test("PageRX", "W PAGE RX"),
        test("PageMixed", "W PAGE MIXED"),
        test("CodeunitX", "W CODEUNIT X"),
        test("NotAssignable", "W NOT ASSIGNABLE"),
        test("NoAssignable", "W NO ASSIGNABLE"),
        test("Includes", "W INCLUDES"),
        test("Excludes", "W EXCLUDES"),
        test("Extended", "W EXTENDED"),
        test("CaptionUpper", "W CAPTION UPPER"),
    )
}

#[test]
fn only_measured_whole_type_grants_give_rows() {
    let o = outcomes_alone(&src());
    let get = |name: &str| {
        &o.iter()
            .find(|(n, _)| n == name)
            .unwrap_or_else(|| panic!("{name} in {o:?}"))
            .1
    };
    assert_eq!(*get("PageX"), Outcome::Fail("Page 0 X=Yes;".into()));
    // A Caption on the set and an upper-case `PAGE` change nothing: the Role Name is the existing rule, AL is case-insensitive.
    assert_eq!(*get("CaptionUpper"), Outcome::Fail("Page 0 X=Yes;".into()));
    // corpus:"PERM Wildcard Grant Rows"/Rows_WTable, corpus:"PERM Wildcard Grant Rows"/Rows_WCu, and
    // corpus:"PERM Wildcard Grant Rows"/Rows_MixTable for a named grant of another type.
    assert_eq!(*get("TableX"), Outcome::Fail("Table 0 X=Yes;".into()));
    assert_eq!(*get("CodeunitX"), Outcome::Fail("Codeunit 0 X=Yes;".into()));
    assert_eq!(
        *get("PageMixed"),
        Outcome::Fail("Codeunit 50000 X=Yes;Page 0 X=Yes;".into())
    );
    // `x` beside `X`: corpus:"PERM Wildcard Grant Rows"/Rows_WMixCu counts the row, no test reads its level.
    assert_eq!(*get("NamedCount"), Outcome::Fail("1".into()));
    match get("NamedLevel") {
        Outcome::NotRun(why) => assert!(why.contains("in a combination of levels that is not pinned"), "{why}"),
        other => panic!("NamedLevel: {other:?}"),
    }
    for name in [
        "PageRX",
        "NotAssignable",
        "NoAssignable",
        "Includes",
        "Excludes",
        "Extended",
    ] {
        match get(name) {
            Outcome::NotRun(why) => assert!(why.contains("grants a whole object type"), "{name}: {why}"),
            other => panic!("{name}: {other:?}"),
        }
    }
}
