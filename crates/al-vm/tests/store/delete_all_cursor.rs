//! The rows of a `DeleteAll` statement of AL code run through one live cursor over Rec's view (records/delete_all_cursor.rs,
//! assumption delete-all-live-cursor, corpus PR 2032). After row code set the record's load fields on a caller without
//! the cells' one primary key range (records/delete_all_shape.rs), the rows the cursor would still read run as main's
//! snapshot runs its rows, each once.

use al_testkit::text;

const SRC: &str = r#"
table 69970 "DAC2 Row" { fields { field(1; Id; Integer) { } field(2; Mode; Integer) { } } keys { key(PK; Id) { } }
    trigger OnDelete()
    var Log: Codeunit "DAC2 Log";
    begin
        Log.Add(Format(Id));
        case Mode of
            1: SetLoadFields(Mode);
            2: begin SetLoadFields(Mode); Get(3); end;
        end;
    end;
}
codeunit 69972 "DAC2 Log"
{
    SingleInstance = true;
    var Seen: Text;
    procedure Add(T: Text) begin Seen += T; end;
    procedure Take(): Text var T: Text; begin T := Seen; Seen := ''; exit(T); end;
}
codeunit 69971 C
{
    procedure Rows(FirstMode: Integer): Text
    var R: Record "DAC2 Row"; Log: Codeunit "DAC2 Log"; i: Integer;
    begin
        for i := 1 to 3 do begin R.Id := i; R.Mode := 0; R.Insert(); end;
        R.Get(1); R.Mode := FirstMode; R.Modify();
        Log.Take();
        R.DeleteAll(true);
        exit(Log.Take());
    end;
    procedure LoadFields(): Text begin exit(Rows(1)); end;
    procedure LoadFieldsAndGet(): Text begin exit(Rows(2)); end;
}
"#;

/// SetLoadFields alone in row 1: every row runs, as BC does (corpus PR 2032 DeleteAllRowViewTests.al
/// DeleteAllTrue_SetLoadFieldsNoteInFirst_NextRowsGrpLoaded runs rows 1-3).
#[test]
fn after_row_code_set_load_fields_every_row_runs() {
    assert_eq!(text(al_testkit::run_in(SRC, "C", "LoadFields")), "123");
}

/// A row the cursor ran runs no second time on main's path, also when its Delete removed another row (Get(3)).
#[test]
fn a_row_the_cursor_ran_runs_once() {
    let seen = text(al_testkit::run_in(SRC, "C", "LoadFieldsAndGet"));
    assert_eq!(seen.matches('1').count(), 1, "{seen}");
}

const WHOLE_WRITE_SRC: &str = r#"
table 69973 "DAC2 Whole"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate() var Log: Codeunit "DAC2 WLog"; begin Log.Add('V' + Format(Id) + ' x=' + xRec.Note); end;
        }
    }
    keys { key(PK; Id) { } }
    trigger OnDelete()
    var Other: Record "DAC2 Whole";
    begin
        Note := 'TRIG';
        Validate(Aux, 9);
        if Id = 1 then begin Other := Rec; Rec := Other; end;
    end;
}
tableextension 69974 "DAC2 Whole E1" extends "DAC2 Whole"
{
    fields { field(69974; E1; Text[30]) { } }
    trigger OnBeforeInsert()
    var Log: Codeunit "DAC2 WLog";
    begin
        Log.Add('E.BI x=' + xRec.Note + '/' + Format(xRec.Aux));
    end;
    trigger OnBeforeDelete()
    var Log: Codeunit "DAC2 WLog";
    begin
        Log.Add('E.BD x=' + xRec.Note + '/' + Format(xRec.Aux));
    end;
}
codeunit 69975 "DAC2 WLog"
{
    SingleInstance = true;
    var Lines: List of [Text];
    procedure Add(Line: Text)
    begin
        Lines.Add(Line);
    end;
    procedure Text(): Text var L: Text; T: Text; begin foreach L in Lines do if L.StartsWith('V') then T += L + ';'; exit(T); end;
}
codeunit 69971 C
{
    Subtype = Test;
    [Test]
    procedure Rows()
    var R: Record "DAC2 Whole"; Log: Codeunit "DAC2 WLog"; i: Integer;
    begin
        for i := 1 to 2 do begin R.Id := i; R.Note := 'ROW' + Format(i); R.Insert(false); end;
        R.SetRange(Id, 1, 2);
        R.DeleteAll(true);
        Error(Log.Text());
    end;
}
"#;

/// Row 1's OnDelete writes a whole record into Rec (`Rec := Other`). The cursor reads row 2 from the table, so row 2
/// starts without that whole-write mark, as a row of main's snapshot does, and the Validate in its OnDelete gets the
/// copy of the row as read (the T1D layout, table-objects/extensions/xrec-insert-delete/XRecOwnValidateTests.al
/// `T1D_DeleteAll_Range` :857), not Rec before the Validate.
#[test]
fn a_row_the_cursor_reads_starts_without_an_earlier_rows_whole_write() {
    let seen = al_testkit::error_message(al_testkit::run_in(WHOLE_WRITE_SRC, "C", "Rows"));
    assert_eq!(seen, "V1 x=ROW1;V2 x=ROW2;");
}
