//! al-runner issue 11264: AL0404 for the properties a key or a field that a table extension adds does not take
//! (must-not-compile 1415, 1491 and 1498). The cases pin which shapes are refused; these tests pin where the diagnostic
//! is and the shapes the check leaves alone.

use super::*;

const TABLE: &str =
    "table 50000 T { fields { field(1; No; Integer) { } } keys { key(PK; No) { Clustered = true; Unique = true; } } }";

/// `(the message, the source text from the diagnostic on)` of each AL0404 of `body` in a table extension of [`TABLE`].
fn al0404(body: &str) -> Vec<(String, String)> {
    let src = format!("tableextension 50001 E extends T {{ {body} }}");
    let ws = load(&[TABLE, &src]);
    check_workspace(&ws)
        .into_iter()
        .filter(|d| d.code == "AL0404")
        .map(|d| (d.message, src[d.offset..].to_string()))
        .collect()
}

fn key(properties: &str) -> String {
    format!("fields {{ field(50001; A; Integer) {{ }} }} keys {{ key(K; A) {{ {properties} }} }}")
}

fn field(properties: &str) -> String {
    format!("fields {{ field(50001; A; BigInteger) {{ {properties} }} }}")
}

#[test]
fn al0404_is_at_each_property_with_its_name_as_written() {
    for (body, names) in [
        (
            key("MaintainSqlIndex = false; Clustered = true; unique = FALSE;"),
            ["Clustered", "unique"],
        ),
        (
            field("Caption = 'x'; AutoIncrement = false; SQLTIMESTAMP = true;"),
            ["AutoIncrement", "SQLTIMESTAMP"],
        ),
    ] {
        let got = al0404(&body);
        assert_eq!(got.len(), 2, "{body}: {got:?}");
        for ((message, at), name) in got.iter().zip(names) {
            assert_eq!(
                *message,
                format!("Property '{name}' is not allowed on a table extension.")
            );
            assert!(at.starts_with(name), "{at}");
        }
    }
}

#[test]
fn al0404_is_not_reported_for_other_properties_and_places() {
    for body in [
        // Properties a key of a table extension takes, and the names on the other element kind.
        key("Enabled = false; MaintainSqlIndex = false; MaintainSiftIndex = false; Description = 'x';"),
        key("AutoIncrement = true; SqlTimestamp = true;"),
        field("Clustered = true; Unique = true;"),
        // No case measures a field the extension modifies or a quoted name.
        "fields { modify(No) { AutoIncrement = true; } }".to_string(),
        key("\"Unique\" = true;"),
        // alc gives AL0220 for a value that is no boolean literal, and no AL0404.
        key("Unique = 1;"),
        key("Unique = 'true';"),
        // Next to an error of member order alc gives no AL0404.
        format!("{} Description = 'x';", key("Unique = true;")),
        "keys { key(K; No) { Unique = true; } } fields { field(50001; A; Integer) { } }".to_string(),
    ] {
        assert_eq!(al0404(&body), vec![], "{body}");
    }
    assert!(!codes(&[TABLE]).contains(&"AL0404".to_string()));
}
