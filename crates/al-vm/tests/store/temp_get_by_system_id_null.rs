//! `Record.GetBySystemId` of the null Guid on a temporary record whose rows all hold the null SystemId reads the first
//! row in primary key order (record/lt-blob-field-assign/BlobInsertUnloadedTemp.al:217, :307 and :243 of corpus pull
//! request 1670, merged at 06dc758f, not pinned yet: assumption `temp-getbysystemid-null-first-row`, issue 9563). The
//! shapes next to it keep the miss main gives.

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

    procedure BooleanForm(): Boolean
    var
        T: Record "Nul Row" temporary;
        Id: Guid;
    begin
        Seed(T);
        Clear(T);
        exit(T.GetBySystemId(Id));
    end;

    procedure KeySet(): Text
    var
        T: Record "Nul Row" temporary;
        Id: Guid;
    begin
        Seed(T);
        Clear(T);
        T.SetCurrentKey(Name);
        asserterror T.GetBySystemId(Id);
        exit(GetLastErrorCode());
    end;

    procedure Filtered(): Text
    var
        T: Record "Nul Row" temporary;
        Id: Guid;
    begin
        Seed(T);
        Clear(T);
        T.SetRange("No.", 'B1');
        asserterror T.GetBySystemId(Id);
        exit(GetLastErrorCode());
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
        asserterror T.GetBySystemId(Id);
        exit(GetLastErrorCode());
    end;

    procedure Empty(): Text
    var
        T: Record "Nul Row" temporary;
        Id: Guid;
    begin
        asserterror T.GetBySystemId(Id);
        exit(GetLastErrorCode());
    end;

    procedure ThroughRef(): Boolean
    var
        T: Record "Nul Row" temporary;
        R: RecordRef;
        Id: Guid;
    begin
        Seed(T);
        Clear(T);
        R.GetTable(T);
        R.GetBySystemId(Id);
        exit(true);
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
fn the_measured_shape_reads_the_first_row_flagged() {
    let (r, flagged) = run("Measured");
    assert_eq!(al_testkit::text(r), "B0");
    assert!(flagged);
}

#[test]
fn the_neighbors_keep_the_miss_unflagged() {
    let (r, flagged) = run("BooleanForm");
    assert!(!al_testkit::boolean(r));
    assert!(!flagged);
    for routine in ["KeySet", "Filtered", "Mixed", "Empty", "Database"] {
        let (r, flagged) = run(routine);
        assert_eq!(al_testkit::text(r), "DB:RecordNotFound", "{routine}");
        assert!(!flagged, "{routine}");
    }
    let (r, flagged) = run("ThroughRef");
    assert!(r.is_err(), "a RecordRef keeps the miss");
    assert!(!flagged);
}
