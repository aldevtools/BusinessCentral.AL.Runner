//! `RecordRef.CurrentKeyIndex()` carries `table-extension-key-order` only for a key whose number differs between the path
//! order of the extensions and their object order (assumption table-extension-key-order). Each table has one extension that
//! declares a live key and, later in path order's opposite direction, one that declares only a Removed key.

use al_builtins::assumptions::{self, Assumption};
use al_testkit::text;

/// The number read on key `key` of a table with the table keys `table_keys`, and whether the run is flagged. The live
/// extension is the first object, the extension with the Removed key is the first by path.
fn read(table_keys: &str, key: u32) -> (String, bool) {
    let base = format!(
        r#"table 61300 "Order Base"
{{
    fields {{ field(1; Id; Integer) {{ }} field(2; A; Integer) {{ }} field(3; X; Integer) {{ }} field(4; D; Integer) {{ }} }}
    keys {{ {table_keys} }}
}}
codeunit 61301 "Order Read"
{{
    procedure Read(): Text
    var RR: RecordRef;
    begin
        RR.Open(Database::"Order Base", true);
        RR.CurrentKeyIndex({key});
        exit(Format(RR.CurrentKeyIndex()));
    end;
}}
"#
    );
    let live = r#"tableextension 61302 "Order Live" extends "Order Base"
{ fields { field(50000; B; Integer) { } } keys { key(KB; B) { } } }"#;
    let gone = r#"tableextension 61303 "Order Gone" extends "Order Base"
{ fields { field(50001; C; Integer) { } } keys { key(KC; C) { ObsoleteState = Removed; } } }"#;
    let mut app = al_testkit::app(&base);
    app.files.push(("z_live.al".into(), live.into()));
    app.files.push(("a_gone.al".into(), gone.into()));
    let mut built = al_testkit::Built::new(al_testkit::compile_apps(vec![app]));
    assumptions::clear_hits();
    let number = text(built.run_in("Order Read", "Read"));
    (
        number,
        assumptions::take_hits().contains(&Assumption::TableExtensionKeyOrder),
    )
}

const PLAIN: &str = "key(PK; Id) { } key(KA; A) { }";
const GONE_BEFORE: &str = "key(PK; Id) { } key(KX; X) { ObsoleteState = Removed; } key(KA; A) { }";

#[test]
fn the_last_table_key_is_flagged_only_when_its_number_differs() {
    // A Removed key of the table stands before A: its No. is 3, read when the Removed extension row follows it.
    assert_eq!(read(GONE_BEFORE, 2), ("3".into(), true));
    // No. and place are both 2.
    assert_eq!(read(PLAIN, 2), ("2".into(), false));
}

#[test]
fn an_extension_key_is_flagged_only_when_its_number_differs() {
    // B reads its place 3 in path order, and its No. 4 in object order, where the Removed row follows it.
    assert_eq!(read(GONE_BEFORE, 3), ("3".into(), true));
    // B reads 3 in both orders: its place in path order, its No. 3 in object order.
    assert_eq!(read(PLAIN, 3), ("3".into(), false));
}

#[test]
fn the_primary_key_and_an_earlier_table_key_are_clean() {
    let two = "key(PK; Id) { } key(KX; X) { ObsoleteState = Removed; } key(KA; A) { } key(KD; D) { }";
    assert_eq!(read(two, 1), ("1".into(), false));
    assert_eq!(read(two, 2), ("2".into(), false));
}
