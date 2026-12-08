//! The rows of a `DeleteAll` statement of AL code run through one live cursor over Rec's view (records/delete_all_cursor.rs,
//! assumption delete-all-live-cursor, corpus PR 2032). After row code set the record's load fields the next row refuses:
//! BC reads it under them and, after a read outside them, the rows after it whole, which partial.rs does not model.

use al_builtins::native::Signal;
use al_testkit::text;

const SRC: &str = r#"
table 69970 "DAC2 Row" { fields { field(1; Id; Integer) { } field(2; Note; Text[30]) { } } keys { key(PK; Id) { } }
    trigger OnDelete()
    begin
        if Id = 1 then
            SetLoadFields(Note);
    end;
}
codeunit 69971 C
{
    procedure Rows(Count: Integer): Text
    var R: Record "DAC2 Row"; i: Integer;
    begin
        for i := 1 to Count do begin R.Id := i; R.Insert(); end;
        R.DeleteAll(true);
        R.Reset();
        exit(Format(R.Count()));
    end;
    procedure One(): Text begin exit(Rows(1)); end;
    procedure Two(): Text begin exit(Rows(2)); end;
}
"#;

/// The load fields of the first row's code reach no other row: the run ends as main's.
#[test]
fn a_load_list_set_in_the_last_row_reaches_no_row() {
    assert_eq!(text(al_testkit::run_in(SRC, "C", "One")), "0");
}

/// The row after the one whose code set the load fields refuses before it runs.
#[test]
fn the_row_after_row_code_set_load_fields_refuses() {
    let r = al_testkit::run_in(SRC, "C", "Two");
    assert!(
        matches!(&r, Err(Signal::Unsupported(m)) if m.contains("after row code set the record's load fields")),
        "{r:?}"
    );
}
