//! `Record.GetBySystemId` of the null Guid on a temporary record reads the first row in primary key order whose SystemId is
//! null, whatever the view (BlobInsertUnloadedTemp.al T1_GetBySystemIdNull of corpus pull request 1670,
//! merged at 06dc758f, not pinned yet; TestRecordGetBySystemIdTempNull.al of corpus pull request 1675, open: assumption
//! `temp-getbysystemid-null-first-row`, issue 9563). The unmeasured shapes next to it keep the miss main gives.

use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::value::Value;

const SRC: &str = r#"
table 60030 "Nul Row"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { } key(ByName; Name) { } }
}
table 60031 "Nul Db Row"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { } }
}
codeunit 50130 C
{
    local procedure Seed(var T: Record "Nul Row" temporary)
    begin
        T.Init();
        T."No." := 'B0';
        T.Name := 'zz';
        T.Insert();
        T.Init();
        T."No." := 'B1';
        T.Name := 'aa';
        T.Insert();
    end;

    procedure Measured(): Text
    var
        T: Record "Nul Row" temporary;
        Id: Guid;
    begin
        Seed(T);
        T.Get('B1');
        Id := T.SystemId;
        Clear(T);
        T.GetBySystemId(Id);
        exit(T."No.");
    end;

    procedure BooleanForm(): Text
    var
        T: Record "Nul Row" temporary;
        Id: Guid;
    begin
        Seed(T);
        Clear(T);
        exit(Format(T.GetBySystemId(Id)) + ' ' + T."No.");
    end;

    procedure KeySet(): Text
    var
        T: Record "Nul Row" temporary;
        Id: Guid;
    begin
        Seed(T);
        Clear(T);
        T.SetCurrentKey(Name);
        T.GetBySystemId(Id);
        exit(T."No.");
    end;

    procedure Filtered(): Text
    var
        T: Record "Nul Row" temporary;
        Id: Guid;
    begin
        Seed(T);
        Clear(T);
        T.SetRange("No.", 'B1');
        T.GetBySystemId(Id);
        exit(T."No.");
    end;

    procedure Mixed(): Text
    var
        T: Record "Nul Row" temporary;
        Id: Guid;
    begin
        Seed(T);
        T.Init();
        T."No." := 'A0';
        T.SystemId := '{00000000-0000-0000-0000-0000000000C1}';
        T.Insert(false, true);
        Clear(T);
        T.GetBySystemId(Id);
        exit(T."No.");
    end;

    procedure FilterGroup(): Text
    var
        T: Record "Nul Row" temporary;
        Id: Guid;
    begin
        Seed(T);
        Clear(T);
        T.FilterGroup(2);
        T.GetBySystemId(Id);
        exit(T."No.");
    end;

    procedure Marked(): Text
    var
        T: Record "Nul Row" temporary;
        Id: Guid;
    begin
        Seed(T);
        T.Get('B1');
        T.Mark(true);
        T.MarkedOnly(true);
        T.GetBySystemId(Id);
        exit(T."No.");
    end;

    procedure Empty(): Text
    var
        T: Record "Nul Row" temporary;
        Id: Guid;
    begin
        asserterror T.GetBySystemId(Id);
        exit(GetLastErrorCode());
    end;

    procedure ThroughRef(): Text
    var
        T: Record "Nul Row" temporary;
        R: RecordRef;
        Id: Guid;
    begin
        Seed(T);
        Clear(T);
        R.GetTable(T);
        R.GetBySystemId(Id);
        exit(Format(R.Field(1).Value));
    end;

    procedure ThroughRefBoolean(): Boolean
    var
        T: Record "Nul Row" temporary;
        R: RecordRef;
        Id: Guid;
    begin
        Seed(T);
        Clear(T);
        R.GetTable(T);
        exit(R.GetBySystemId(Id));
    end;

    procedure Database(): Text
    var
        D: Record "Nul Db Row";
        Id: Guid;
    begin
        D."No." := 'B0';
        D.Insert();
        Clear(D);
        asserterror D.GetBySystemId(Id);
        exit(GetLastErrorCode());
    end;
}
"#;

fn run(routine: &str) -> (Result<Value, al_builtins::native::Signal>, bool) {
    take_hits();
    let r = al_testkit::run_in(SRC, "C", routine);
    (r, take_hits().contains(&Assumption::TempGetBySystemIdNullFirstRow))
}

#[test]
fn the_measured_shapes_read_the_first_null_row_flagged() {
    for (routine, row) in [
        ("Measured", "B0"),
        ("KeySet", "B0"),
        ("Filtered", "B0"),
        ("Mixed", "B0"),
        ("FilterGroup", "B0"),
        ("Marked", "B0"),
        ("ThroughRef", "B0"),
        ("BooleanForm", "Yes B0"),
    ] {
        let (r, flagged) = run(routine);
        assert_eq!(al_testkit::text(r), row, "{routine}");
        assert!(flagged, "{routine}");
    }
}

#[test]
fn the_unmeasured_neighbors_keep_the_miss_unflagged() {
    for routine in ["Empty", "Database"] {
        let (r, flagged) = run(routine);
        assert_eq!(al_testkit::text(r), "DB:RecordNotFound", "{routine}");
        assert!(!flagged, "{routine}");
    }
    let (r, flagged) = run("ThroughRefBoolean");
    assert!(
        !al_testkit::boolean(r),
        "the Boolean form through a RecordRef keeps the miss"
    );
    assert!(!flagged);
}
