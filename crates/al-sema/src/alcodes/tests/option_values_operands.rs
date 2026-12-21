//! Fix round 1 of al-runner pull request 11032: how each operand of a `const(..)` or `filter(..)` is read, and which table a
//! `TableRelation` where-condition binds. Every cell was measured with each supported compiler on its own symbols (alc 16.2
//! with BC 27.5, alc 17.0 with BC 28.5, alc 18.0 with BC 29.0): the three gave the same answer for every cell, and the five
//! places (SubPageLink, CalcFormula, TableRelation if and where) gave the same answer per cell. The accepted cells are the
//! neighbor app `tests/neighbors/fix-11027-al0383`.

use super::option_values::*;

const PLAIN: &str = "enum 50100 \"Plain Enum\" { value(0; A) { } value(1; B) { } }";
const OTHER: &str = "enum 50101 \"Other Enum\" { value(0; A) { } value(1; C) { } }";

fn al0132(enum_name: &str, member: &str) -> String {
    format!("AL0132: '{enum_name}' does not contain a definition for '{member}'")
}

/// The findings of `rhs` on a field of enum "Plain Enum", with the enums `extra` declared too.
fn on_enum(place: &str, rhs: &str, extra: &[&str]) -> Vec<String> {
    let mut f = files(place, "Enum \"Plain Enum\"", "", rhs);
    f.push(PLAIN.into());
    f.extend(extra.iter().map(|s| s.to_string()));
    findings(&f.iter().map(String::as_str).collect::<Vec<_>>())
}

// A single-quoted operand is one literal that no separator splits and no run judged (`filter('A|Z|B')`); a double-quoted one is a
// name, also when it holds a separator.
#[test]
fn quotes_keep_a_separator_inside_one_operand() {
    for rhs in [
        "filter('A|Z|B')",
        "filter('A&Z')",
        "filter('A..Z')",
        "filter('A'|'Z')",
        "filter(A|'Z')",
        "filter(<>'Z')",
    ] {
        all_places("Option", OPT, rhs, &[]);
    }
    all_places("Option", OPT, "filter('A'|Z)", &[bad("Z")]);
    all_places("Option", OPT, "filter(\"A|Z\")", &[bad("A|Z")]);
    all_places("Option", OPT, "filter(\"A..Z\")", &[bad("A..Z")]);
    all_places("Option", OPT, "filter(A|\"B|Z\"|C)", &[bad("B|Z")]);
    all_places("Option", OPT, "filter(\"A\"..\"Z\")", &[bad("Z")]);
    // A single-quoted `const` is no name (alc: AL0204, not AL0383).
    all_places("Option", OPT, "const('Z')", &[]);
}

// A character that is wider than one byte may sit anywhere: no slice of the text by byte count. Byte 10 is inside a character
// of `"ÄÄÄÄÄÄ"` (with its quotes) and of `AÄÄÄÄÄ` (without quotes), the two that made a cut at byte 10 panic.
#[test]
fn non_ascii_text_is_read_by_character() {
    for place in PLACES {
        for rhs in [
            "const(\"ÄÄÄÄÄÄ\")",
            "const(\"AÄÄÄÄÄ\")",
            "const(AÄÄÄÄÄ)",
            "const(\"€€€€\")",
            "filter(\"ÄÄÄÄÄÄ\"|A)",
            "filter(\"AÄÄÄÄÄ\"|A)",
            "filter(Größe|\"ÄÄÄÄÄÄ\")",
        ] {
            assert_eq!(run(place, "Text[30]", "", rhs), Vec::<String>::new(), "{place}: {rhs}");
            assert_eq!(run(place, "Integer", "", rhs), Vec::<String>::new(), "{place}: {rhs}");
        }
    }
    let members = "OptionMembers = \"Größe\",A,B;";
    all_places("Option", members, "const(\"Größe\")", &[]);
    all_places("Option", members, "const(Größe)", &[]);
    all_places("Option", members, "filter(\"Größe\"|A)", &[]);
    all_places("Option", members, "const(Größ)", &[bad("Größ")]);
    all_places("Option", members, "const(\"Grösse\")", &[bad("Grösse")]);
    all_places("Option", members, "filter(\"Straße\"|A)", &[bad("Straße")]);
    all_places("Option", members, "filter(ä|A)", &[bad("ä")]);
    all_places("Option", members, "const(\"ÄÄÄÄÄÄ\")", &[bad("ÄÄÄÄÄÄ")]);
    all_places("Option", members, "const(AÄÄÄÄÄ)", &[bad("AÄÄÄÄÄ")]);
    let long = "OptionMembers = \"ÄÄÄÄÄÄ\",A;";
    all_places("Option", long, "const(\"ÄÄÄÄÄÄ\")", &[]);
}

// Ordinals: a whole number up to the largest Integer is judged as written, however many digits it has; a quoted number is a
// name; a number beyond the Integer range is a syntax error, not AL0383.
#[test]
fn an_ordinal_is_judged_at_every_width() {
    for n in ["2147483647", "1000000000", "999999999", "100000000", "007", "-1"] {
        all_places("Option", OPT, &format!("const({n})"), &[bad(n)]);
    }
    all_places("Option", OPT, "filter(1000000000)", &[bad("1000000000")]);
    all_places("Option", OPT, "filter(0..1000000000)", &[bad("1000000000")]);
    all_places("Option", OPT, "filter(1000000000|A)", &[bad("1000000000")]);
    all_places("Option", OPT, "filter(<>1000000000)", &[bad("1000000000")]);
    for n in ["0000", "00", "01", "-0", "2"] {
        all_places("Option", OPT, &format!("const({n})"), &[]);
    }
    for n in ["2147483648", "4294967296", "99999999999"] {
        all_places("Option", OPT, &format!("const({n})"), &[]);
    }
    // A quoted number names a member called that; `"1"` is not the ordinal 1.
    all_places("Option", OPT, "const(\"1\")", &[bad("1")]);
    all_places("Option", OPT, "const(\"1000000000\")", &[bad("1000000000")]);
    all_places("Option", OPT, "filter(\"7\")", &[bad("7")]);
    all_places("Option", "OptionMembers = \"1\",A;", "const(\"1\")", &[]);
    all_places("Option", OPT, "filter('7')", &[]);
    // An enum's ordinal is never judged, a quoted number is a name.
    for place in PLACES {
        for n in ["7", "1000000000", "2147483648", "-1", "007"] {
            assert_eq!(
                on_enum(place, &format!("const({n})"), &[]),
                Vec::<String>::new(),
                "{place}: {n}"
            );
        }
        assert_eq!(on_enum(place, "const(\"7\")", &[]), [bad("7")], "{place}");
    }
}

// A qualified operand is judged against the enum it names, at every position of a filter.
#[test]
fn a_qualified_operand_is_judged_at_every_position() {
    for place in PLACES {
        let plain = al0132("\"Plain Enum\"", "Z");
        for rhs in [
            "const(\"Plain Enum\"::Z)",
            "filter(\"Plain Enum\"::Z)",
            "filter(A|\"Plain Enum\"::Z)",
            "filter(\"Plain Enum\"::Z|A)",
            "filter(<>\"Plain Enum\"::Z)",
            "filter(\"Plain Enum\"::A..\"Plain Enum\"::Z)",
            "filter(A..\"Plain Enum\"::Z)",
            "filter(\"Plain Enum\"::A&<>\"Plain Enum\"::Z)",
        ] {
            assert_eq!(on_enum(place, rhs, &[]), std::slice::from_ref(&plain), "{place}: {rhs}");
        }
        // The bare end of a range is the field's enum.
        assert_eq!(
            on_enum(place, "filter(\"Plain Enum\"::A..Z)", &[]),
            [bad("Z")],
            "{place}"
        );
        // The qualifier decides, not the field's enum: another enum with the member is accepted, one without it is AL0132.
        assert_eq!(
            on_enum(place, "const(\"Other Enum\"::C)", &[OTHER]),
            Vec::<String>::new(),
            "{place}"
        );
        assert_eq!(
            on_enum(place, "filter(A|\"Other Enum\"::B)", &[OTHER]),
            [al0132("\"Other Enum\"", "B")],
            "{place}"
        );
        // A qualifier that names no enum is not judged.
        assert_eq!(
            on_enum(place, "const(\"Nope\"::A)", &[]),
            Vec::<String>::new(),
            "{place}"
        );
    }
}

// The qualifier decides also when the field's enum is extended (alc 16.2, 17.0 and 18.0: AL0132 for the plain enum's `Z`).
#[test]
fn a_qualified_operand_is_judged_on_a_field_of_an_extended_enum() {
    let en = "enum 50102 \"My Enum\" { Extensible = true; value(0; A) { } }";
    let ext = "enumextension 50103 \"My Enum Ext\" extends \"My Enum\" { value(2; Ext) { } }";
    for place in PLACES {
        let mut f = files(place, "Enum \"My Enum\"", "", "filter(A|\"Plain Enum\"::Z)");
        f.extend([PLAIN.into(), en.into(), ext.into()]);
        assert_eq!(
            findings(&f.iter().map(String::as_str).collect::<Vec<_>>()),
            [al0132("\"Plain Enum\"", "Z")],
            "{place}"
        );
    }
}

fn relation(host_prefix: &str, target: &str, rhs: &str) -> Vec<String> {
    let tgt = "namespace NSB;\ntable 50200 NsT { fields { field(1; Id; Integer) { } field(2; Kind; Option) { OptionMembers = A,B; } } keys { key(PK; Id) { } } }";
    let host = format!(
        "{host_prefix}table 50201 H {{ fields {{ field(1; Id; Integer) {{ }} field(3; Rel; Integer) {{ TableRelation = {target} where (Kind = {rhs}); }} }} keys {{ key(PK; Id) {{ }} }} }}"
    );
    findings(&[tgt, &host])
}

// The relation target binds as lowering binds it (`resolve_relation_target`, and a last part that is a field of the table): a
// host of a namespace reaches a table of another namespace only through a using or its full name. alc: AL0185, no AL0383.
// The accepted-through-a-using cells need Base Application in view (this harness loads one app): the neighbor app has them.
#[test]
fn a_where_condition_judges_the_table_the_relation_binds() {
    let z = "const(Z)";
    assert_eq!(
        relation("namespace NSA;\n", "NsT.Id", z),
        Vec::<String>::new(),
        "no using"
    );
    assert_eq!(
        relation("namespace NSA;\n", "NsT", z),
        Vec::<String>::new(),
        "the table alone, no using"
    );
    // A target field the table lacks: alc reports AL0185 for the field, no AL0383.
    for (prefix, target) in [
        ("", "NsT.Missing"),
        ("namespace NSA;\nusing NSB;\n", "NsT.Missing"),
        ("namespace NSA;\n", "NSB.NsT.Missing"),
    ] {
        assert_eq!(relation(prefix, target, z), Vec::<String>::new(), "{prefix}{target}");
    }
}
