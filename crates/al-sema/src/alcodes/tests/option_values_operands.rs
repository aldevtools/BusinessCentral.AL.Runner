//! Fix round 1 of al-runner pull request 11032: how each operand of a `const(..)` or `filter(..)` is read, and which table a
//! `TableRelation` where-condition binds. Every cell was measured with alc 30 on the symbols of BC 27.5, 28.5 and 29.0 (the
//! single-quoted `const` cells also with alc 16.2, 17.0 and 18.0): all gave the same answer for every cell, and the five
//! places (SubPageLink, CalcFormula, TableRelation if and where) gave the same answer per cell. The accepted cells are the
//! neighbor app `fix-11027-al0383` of runner PR 11032.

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
}

fn al0204(ty: &str) -> String {
    format!("AL0204: Field type {ty} is not convertible to field type Text.")
}

// A single-quoted `const` is a text literal, so alc gives AL0204 whatever it holds, in all five places, for an option and for an
// enum, on 27.5, 28.5 and 29.0 (local runs with alc 30, and with alc 16.2, 17.0 and 18.0 of BC 27, 28, 29; the same cells with `filter` are accepted).
// Main reported AL0383 for the absent bare name on a `SubPageLink` enum field: the code differs, the app is refused as before.
#[test]
fn a_single_quoted_const_is_al0204_in_every_place() {
    for rhs in [
        "const('Z')",
        "const('A')",
        "const('1')",
        "const('')",
        "const('A B')",
        "const( 'Z' )",
        "const('A|Z')",
    ] {
        all_places("Option", OPT, rhs, &[al0204("Option")]);
        for place in PLACES {
            assert_eq!(on_enum(place, rhs, &[]), [al0204("Plain Enum")], "{place}: {rhs}");
        }
    }
    all_places("Option", "OptionMembers = ,A,B;", "const('')", &[al0204("Option")]);
    all_places(
        "Option",
        "OptionMembers = \" \",A,B;",
        "const(' ')",
        &[al0204("Option")],
    );
}

// Not measured, so main's answer stays: a single-quoted `const` on an enum that an extension adds to or on a field of another type,
// and a `const` that is not one whole literal.
#[test]
fn a_single_quoted_const_outside_the_measured_shapes_is_left_alone() {
    let ext = "enumextension 50102 PlainExt extends \"Plain Enum\" { value(2; Ext) { } }";
    for place in PLACES {
        assert_eq!(on_enum(place, "const('Z')", &[ext]), Vec::<String>::new(), "{place}");
    }
    for place in PLACES {
        for rhs in ["const('Z')", "const('A')"] {
            assert_eq!(run(place, "Text[30]", "", rhs), Vec::<String>::new(), "{place}: {rhs}");
            assert_eq!(run(place, "Integer", "", rhs), Vec::<String>::new(), "{place}: {rhs}");
        }
    }
    all_places("Option", OPT, "const('it''s')", &[]);
    all_places("Option", OPT, "const('Z)", &[]);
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
