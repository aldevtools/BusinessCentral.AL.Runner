//! The copy a Validate in the table's own OnDelete of a `DeleteAll(true)` row gets is pinned by the corpus
//! (table-objects/extensions/xrec-insert-delete/XRecOwnValidateTests.al `T0_DeleteAll_Range` :783), so reading it marks
//! no assumption; after a record method on Rec those cells do not run (here `Get`, which corpus PR 1912 alone measures),
//! the copy is read under `xrec-copy-at-call` again, also when that method runs after the copy was given
//! (records/write_call_xrec.rs `WriteCall::validate_copy_pinned`, `WriteCall::leave_cells`).

use al_builtins::assumptions::{Assumption, take_hits};

const SRC: &str = r#"
table 69980 "PIN Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var Log: Codeunit "PIN Log";
            begin
                if Mode = 2 then
                    Get(Id);
                Log.Add(xRec.Note + ' ' + xRec.GetFilters());
            end;
        }
        field(4; Mode; Integer) { }
    }
    keys { key(PK; Id) { } }
    trigger OnDelete()
    begin
        Note := 'TRIG';
        if Mode = 1 then
            Get(Id);
        Validate(Aux, 9);
    end;
}
codeunit 69981 "PIN Log"
{
    SingleInstance = true;
    var Seen: Text;
    procedure Add(T: Text) begin Seen += T + ';'; end;
    procedure Take(): Text var T: Text; begin T := Seen; Seen := ''; exit(T); end;
}
codeunit 69982 C
{
    Subtype = Test;
    procedure Rows(Mode: Integer)
    var R: Record "PIN Row"; Log: Codeunit "PIN Log"; i: Integer;
    begin
        for i := 1 to 2 do begin R.Id := i; R.Note := 'ROW' + Format(i); R.Mode := Mode; R.Insert(false); end;
        R.SetRange(Id, 1, 2);
        Log.Take();
        R.DeleteAll(true);
        Error(Log.Take());
    end;
    [Test] procedure Plain() begin Rows(0); end;
    [Test] procedure GetBefore() begin Rows(1); end;
    [Test] procedure GetAfter() begin Rows(2); end;
}
"#;

/// The log the test's rows wrote, and whether reading it marked `xrec-copy-at-call`.
fn run(test: &str) -> (String, bool) {
    take_hits();
    let seen = al_testkit::error_message(al_testkit::run_in(SRC, "C", test));
    (seen, take_hits().contains(&Assumption::XrecCopyAtCall))
}

#[test]
fn the_cells_copy_in_a_row_marks_nothing() {
    assert_eq!(run("Plain"), ("ROW1 Id: 1..2;ROW2 Id: 1..2;".into(), false));
}

#[test]
fn a_get_on_rec_before_the_validate_marks_the_copy() {
    assert_eq!(run("GetBefore"), ("ROW1 Id: 1..2;ROW2 Id: 1..2;".into(), true));
}

#[test]
fn a_get_on_rec_after_the_copy_was_given_marks_it() {
    assert_eq!(run("GetAfter"), ("ROW1 Id: 1..2;ROW2 Id: 1..2;".into(), true));
}
