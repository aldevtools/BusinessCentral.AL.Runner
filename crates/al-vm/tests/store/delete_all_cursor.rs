//! The rows of a `DeleteAll` statement of AL code run through one live cursor over Rec's view (records/delete_all_cursor.rs,
//! assumption delete-all-live-cursor, corpus PR 2032). After row code set the record's load fields the rows the cursor
//! would still read run as main's snapshot runs its rows, each once: BC reads the next row under the load fields and, after a read outside them, the
//! rows after it whole, which partial.rs does not model.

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
