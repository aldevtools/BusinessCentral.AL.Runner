//! al-runner issue 11027: AL0383 (and AL0132 for a qualified enum value) for a `const(..)` or `filter(..)` that names an
//! option or enum value the field does not have, in every place that names one: a `SubPageLink`, a `CalcFormula`
//! where-condition and a `TableRelation` if-condition or where-condition. Every cell was measured with alc 30 on the symbols
//! of BC 27.5, 28.5 and 29.0 and with alc 16.2, 17.0 and 18.0 (own compiler of BC 27, 28, 29): same answer on all of them, table in the
//! pull request body; the corpus pins SubPageLink
//! (must-not-compile 2276, 2277), CalcFormula (3109) and TableRelation if (corpus pull request 2416, cases 5764 and 5765).
//! These tests pin where each shape is refused and which shapes stay accepted.

use super::*;

pub(super) const OPT: &str = "OptionMembers = A,B,C;";

/// `(code, text)` of the AL0383 and AL0132 diagnostics of `files`, sorted. The checker records a panic and goes on, so a
/// panic would read as "no diagnostic" here: it fails the test.
pub(super) fn findings(files: &[&str]) -> Vec<String> {
    let ws = load(files);
    let m = crate::members::build(&ws);
    let r = crate::check::check(&ws, &m, &Catalog::load());
    assert!(r.panicked.is_empty(), "the checker panicked: {:?}", r.panicked);
    let mut v: Vec<String> = r
        .diagnostics
        .iter()
        .filter(|d| d.code == "AL0383" || d.code == "AL0132" || d.code == "AL0204")
        .map(|d| format!("{}: {}", d.code, d.message))
        .collect();
    v.sort();
    v
}

pub(super) fn bad(member: &str) -> String {
    format!("AL0383: The option value '{member}' is not defined on field 'Kind'.")
}

/// The source table `T` (field `Kind` of type `ty` with `props`) and `host`, one object that names `Kind` with `rhs`.
pub(super) fn files(place: &str, ty: &str, props: &str, rhs: &str) -> Vec<String> {
    let t = format!(
        "table 50000 T {{ fields {{ field(1; Id; Integer) {{ }} field(2; Kind; {ty}) {{ {props} }} field(4; Amt; Decimal) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}"
    );
    let host = match place {
        "tr-if" => format!(
            "table 50001 H {{ fields {{ field(1; Id; Integer) {{ }} field(2; Kind; {ty}) {{ {props} }} field(3; Rel; Code[20]) {{ TableRelation = if (Kind = {rhs}) T.Id; }} }} keys {{ key(PK; Id) {{ }} }} }}"
        ),
        "tr-where" => format!(
            "table 50001 H {{ fields {{ field(1; Id; Integer) {{ }} field(3; Rel; Integer) {{ TableRelation = T.Id where (Kind = {rhs}); }} }} keys {{ key(PK; Id) {{ }} }} }}"
        ),
        "calc" => format!(
            "table 50001 H {{ fields {{ field(1; Id; Integer) {{ }} field(3; Rel; Decimal) {{ FieldClass = FlowField; CalcFormula = sum(T.Amt where (Kind = {rhs})); }} }} keys {{ key(PK; Id) {{ }} }} }}"
        ),
        "calc-exist" => format!(
            "table 50001 H {{ fields {{ field(1; Id; Integer) {{ }} field(3; Rel; Boolean) {{ FieldClass = FlowField; CalcFormula = exist(T where (Kind = {rhs})); }} }} keys {{ key(PK; Id) {{ }} }} }}"
        ),
        "subpage" => format!(
            "page 50002 Part {{ PageType = ListPart; SourceTable = T; layout {{ area(Content) {{ repeater(R) {{ field(IdCtl; Rec.Id) {{ }} }} }} }} }}\n\
             page 50003 Card {{ PageType = Card; SourceTable = T; layout {{ area(Content) {{ part(Lines; Part) {{ SubPageLink = Kind = {rhs}; }} }} }} }}"
        ),
        other => panic!("place {other}"),
    };
    vec![t, host]
}

pub(super) const PLACES: [&str; 5] = ["tr-if", "tr-where", "calc", "calc-exist", "subpage"];

pub(super) fn run(place: &str, ty: &str, props: &str, rhs: &str) -> Vec<String> {
    let f = files(place, ty, props, rhs);
    findings(&f.iter().map(String::as_str).collect::<Vec<_>>())
}

/// Every place gives `want` for `rhs` on the option field `OptionMembers = props`.
pub(super) fn all_places(ty: &str, props: &str, rhs: &str, want: &[String]) {
    for place in PLACES {
        assert_eq!(run(place, ty, props, rhs), want, "{place}: {rhs}");
    }
}

// Corpus must-not-compile 3109 and corpus pull request 2416 (5765): an option member the field does not define.
#[test]
fn an_option_member_the_field_lacks_is_al0383_in_every_place() {
    for rhs in [
        "const(Z)",
        "filter(A|Z)",
        "filter(<>Z)",
        "filter(Z..A)",
        "filter(<>A&<>Z)",
        "filter(Alpha)",
    ] {
        let member = if rhs.contains('Z') { "Z" } else { "Alpha" };
        all_places("Option", OPT, rhs, &[bad(member)]);
    }
}

// alc 30: ordinals count from 0 and stop at the last member; `-1` is no member.
#[test]
fn an_option_ordinal_is_judged_against_the_member_count() {
    all_places("Option", OPT, "const(2)", &[]);
    all_places("Option", OPT, "filter(0..2)", &[]);
    all_places("Option", OPT, "const(3)", &[bad("3")]);
    all_places("Option", OPT, "const(7)", &[bad("7")]);
    all_places("Option", OPT, "const(-1)", &[bad("-1")]);
    all_places("Option", OPT, "filter(0..3)", &[bad("3")]);
    all_places("Option", OPT, "filter(2|3)", &[bad("3")]);
}

// Corpus pull request 2416 (5764): `const(" ")` on a field without a blank member.
#[test]
fn a_blank_value_needs_a_blank_member_with_the_same_text() {
    all_places("Option", OPT, "const(\" \")", &[bad(" ")]);
    all_places("Option", OPT, "filter(\" \")", &[bad(" ")]);
    all_places("Option", "OptionMembers = \" \",A,B;", "const(\" \")", &[]);
    all_places("Option", "OptionMembers = \" \",A,B;", "filter(\" \"|A)", &[]);
    all_places("Option", "OptionMembers = \" \",A,B;", "filter(\" \"|Z)", &[bad("Z")]);
    // A nameless member (`,A,B`) is `""`, not `" "`.
    all_places("Option", "OptionMembers = ,A,B;", "const(\"\")", &[]);
    all_places("Option", "OptionMembers = ,A,B;", "const(\" \")", &[bad(" ")]);
    all_places("Option", "OptionMembers = \" \",A,B;", "const(\"\")", &[bad("")]);
}

#[test]
fn an_option_member_the_field_has_is_accepted_in_every_spelling() {
    for rhs in [
        "const(A)",
        "const(a)",
        "const(\"A\")",
        "const(1)",
        "filter(A|B)",
        "filter(A..B)",
        "filter(a)",
        "filter(<>A)",
        "filter(<>A&<>B)",
        "filter(1)",
    ] {
        all_places("Option", OPT, rhs, &[]);
    }
    all_places(
        "Option",
        "OptionMembers = \"In Progress\",Closed;",
        "const(\"In Progress\")",
        &[],
    );
    all_places(
        "Option",
        "OptionMembers = \"In Progress\",Closed;",
        "const(Closed)",
        &[],
    );
    all_places(
        "Option",
        "OptionMembers = \"In Progress\",Closed;",
        "const(\"In Progress2\")",
        &[bad("In Progress2")],
    );
}

// What no alc run measured keeps main's answer (no diagnostic): other filter operators and wildcards, a single-quoted
// literal, an empty `const()`, a bare name in a filter that is not an identifier.
#[test]
fn unmeasured_spellings_are_not_judged() {
    for rhs in [
        "filter(<Z)",
        "filter(>=Z)",
        "filter(Z*)",
        "filter('Z')",
        "filter(@z)",
        "const()",
        "filter(<>)",
    ] {
        for place in PLACES {
            let got = run(place, "Option", OPT, rhs);
            assert!(!got.iter().any(|m| m.contains("'Z'")), "{place}: {rhs}: {got:?}");
        }
    }
}

// Corpus must-not-compile 2277 and alc 30: a bare name an enum lacks is AL0383, a qualified one AL0132; an ordinal of an
// enum is never judged.
#[test]
fn an_enum_value_the_enum_lacks_is_refused_in_every_place() {
    let en = "enum 50100 \"My Enum\" { value(0; A) { } value(1; B) { } }";
    for place in PLACES {
        let mut f = files(place, "Enum \"My Enum\"", "", "const(Z)");
        f.push(en.into());
        assert_eq!(
            findings(&f.iter().map(String::as_str).collect::<Vec<_>>()),
            [bad("Z")],
            "{place}"
        );
        let mut f = files(place, "Enum \"My Enum\"", "", "const(\"My Enum\"::Z)");
        f.push(en.into());
        assert_eq!(
            findings(&f.iter().map(String::as_str).collect::<Vec<_>>()),
            ["AL0132: '\"My Enum\"' does not contain a definition for 'Z'"],
            "{place}"
        );
        let mut f = files(place, "Enum \"My Enum\"", "", "filter(A|Z)");
        f.push(en.into());
        assert_eq!(
            findings(&f.iter().map(String::as_str).collect::<Vec<_>>()),
            [bad("Z")],
            "{place}"
        );
        let mut f = files(place, "Enum \"My Enum\"", "", "const(\" \")");
        f.push(en.into());
        assert_eq!(
            findings(&f.iter().map(String::as_str).collect::<Vec<_>>()),
            [bad(" ")],
            "{place}"
        );
        for ok in [
            "const(A)",
            "const(a)",
            "const(\"A\")",
            "const(1)",
            "const(7)",
            "filter(A..B)",
            "const(\"My Enum\"::A)",
        ] {
            let mut f = files(place, "Enum \"My Enum\"", "", ok);
            f.push(en.into());
            assert_eq!(
                findings(&f.iter().map(String::as_str).collect::<Vec<_>>()),
                Vec::<String>::new(),
                "{place}: {ok}"
            );
        }
    }
}

// An enum a workspace extension adds values to is not judged (main's answer; the extension's values are accepted by alc 30).
#[test]
fn an_extended_enum_is_not_judged() {
    let en = "enum 50100 \"My Enum\" { Extensible = true; value(0; A) { } }";
    let ext = "enumextension 50101 \"My Enum Ext\" extends \"My Enum\" { value(2; Ext) { } }";
    for place in PLACES {
        let mut f = files(place, "Enum \"My Enum\"", "", "const(Ext)");
        f.push(en.into());
        f.push(ext.into());
        assert_eq!(
            findings(&f.iter().map(String::as_str).collect::<Vec<_>>()),
            Vec::<String>::new(),
            "{place}"
        );
    }
}

// The `TableRelation` if-condition names a field of the table itself, which a table extension may add.
#[test]
fn a_table_extension_relation_judges_the_field_of_its_base_table() {
    let t = format!(
        "table 50000 T {{ fields {{ field(1; Id; Integer) {{ }} field(2; Kind; Option) {{ {OPT} }} }} keys {{ key(PK; Id) {{ }} }} }}"
    );
    let ext = |rhs: &str| {
        format!(
            "tableextension 50001 TE extends T {{ fields {{ field(50000; Rel; Code[20]) {{ TableRelation = if (Kind = {rhs}) T.Id; }} }} }}"
        )
    };
    assert_eq!(findings(&[&t, &ext("const(Z)")]), [bad("Z")]);
    assert_eq!(findings(&[&t, &ext("const(A)")]), Vec::<String>::new());
}
