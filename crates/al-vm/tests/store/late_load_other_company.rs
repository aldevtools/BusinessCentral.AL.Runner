//! A field that SetLoadFields left out and that is read later comes from the record's company (al-runner issue 11100; corpus PR 2461,
//! datatypes/record/setloadfields/LateLoadOtherCompany.al, the same on every supported major). The routines carry the names of its cells.

use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::native::Signal;

const SRC: &str = r#"
table 50910 "LL Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Amount; Integer) { }
        field(4; Data; Blob) { }
    }
    keys { key(PK; Id) { } }
}
table 50911 "LL Shared"
{
    DataPerCompany = false;
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { } }
}
table 2000000006 Company
{
    DataPerCompany = false;
    fields
    {
        field(1; Name; Text[30]) { }
        field(2; "Evaluation Company"; Boolean) { }
        field(3; "Display Name"; Text[250]) { }
        field(8000; Id; Guid) { }
        field(8005; "Business Profile Id"; Text[250]) { }
    }
    keys { key(PK; Name) { } }
}
codeunit 50100 C
{
    local procedure Setup()
    var
        Company: Record Company;
    begin
        Company.Name := 'B';
        Company.Insert();
        InsertRow('', 1, 'own', 10);
        InsertRow('', 2, 'own2', 20);
        InsertRow('B', 1, 'other', 200);
        InsertRow('B', 2, 'other2', 400);
        InsertRow('B', 3, 'only', 600);
    end;

    local procedure InsertRow(InCompany: Text; Id: Integer; Name: Text; Amount: Integer)
    var
        Row: Record "LL Row";
    begin
        if InCompany <> '' then
            Row.ChangeCompany(InCompany);
        Row.Id := Id;
        Row.Name := Name;
        Row.Amount := Amount;
        Row.Insert();
    end;

    local procedure GetPartial(var Row: Record "LL Row"; InCompany: Text)
    begin
        if InCompany <> '' then
            Row.ChangeCompany(InCompany);
        Row.SetLoadFields(Id);
        Row.Get(1);
    end;

    local procedure DeleteRow(InCompany: Text)
    var
        Row: Record "LL Row";
    begin
        if InCompany <> '' then
            Row.ChangeCompany(InCompany);
        Row.Get(1);
        Row.Delete();
    end;

    local procedure Describe(InCompany: Text): Text
    var
        Row: Record "LL Row";
    begin
        if InCompany <> '' then
            Row.ChangeCompany(InCompany);
        Row.Get(1);
        exit(Row.Name + '/' + Format(Row.Amount));
    end;

    [TryFunction]
    local procedure TryReadName(var Row: Record "LL Row"; var Value: Text)
    begin
        Value := Row.Name;
    end;

    local procedure Tried(var Row: Record "LL Row"): Text
    var
        Value: Text;
        Read: Boolean;
    begin
        ClearLastError();
        Read := TryReadName(Row, Value);
        exit(Format(Read) + '|' + Value + '|' + GetLastErrorCode() + '|' + CopyStr(GetLastErrorText(), 1, 90));
    end;

    local procedure LastError(): Text begin exit(GetLastErrorCode() + '|' + GetLastErrorText()); end;

    procedure L1(): Text var Row: Record "LL Row"; begin Setup(); GetPartial(Row, 'B'); exit(Row.Name); end;
    procedure L2(): Text
    var
        Row: Record "LL Row";
    begin
        Setup();
        Row.SetLoadFields(Id);
        Row.ChangeCompany('B');
        Row.Get(1);
        exit(Row.Name);
    end;
    procedure L3(): Text
    var
        Row: Record "LL Row";
    begin
        Setup();
        Row.ChangeCompany('B');
        Row.SetLoadFields(Id);
        Row.FindFirst();
        exit(Row.Name);
    end;
    procedure L4() Names: Text
    var
        Row: Record "LL Row";
    begin
        Setup();
        Row.ChangeCompany('B');
        Row.SetLoadFields(Id);
        if Row.FindSet() then
            repeat
                Names += Row.Name + ';';
            until Row.Next() = 0;
    end;
    procedure L6(): Text
    var
        Row: Record "LL Row";
        Loaded: Boolean;
    begin
        Setup();
        GetPartial(Row, 'B');
        Loaded := Row.LoadFields(Name);
        exit(Format(Loaded) + '|' + Row.Name);
    end;
    procedure L7(): Text
    var
        Row: Record "LL Row";
        Before: Boolean;
        Value: Text;
    begin
        Setup();
        GetPartial(Row, 'B');
        Before := Row.AreFieldsLoaded(Name);
        Value := Row.Name;
        exit(Format(Before) + '|' + Value + '|' + Format(Row.AreFieldsLoaded(Name)));
    end;
    procedure L8(): Text
    var
        Row: Record "LL Row";
    begin
        Setup();
        GetPartial(Row, 'B');
        Row.Amount := 5;
        Row.Modify();
        exit(Describe('') + ' ' + Describe('B'));
    end;
    procedure L9(): Text
    var
        Row: Record "LL Row";
    begin
        Setup();
        Row.ChangeCompany('B');
        Row.SetLoadFields(Id);
        Row.Get(3);
        exit(Row.Name);
    end;
    procedure L10(): Text var Row: Record "LL Row"; begin Setup(); GetPartial(Row, ''); Row.ChangeCompany('B'); exit(Tried(Row)); end;
    procedure L11(): Text var Row: Record "LL Row"; begin Setup(); GetPartial(Row, 'B'); Row.ChangeCompany(CompanyName()); exit(Tried(Row)); end;
    procedure L12(): Text var Row: Record "LL Row"; begin Setup(); GetPartial(Row, ''); DeleteRow('B'); Row.ChangeCompany('B'); exit(Tried(Row)); end;
    procedure G1(): Text
    var
        Row: Record "LL Row";
        Value: Text;
    begin
        Setup();
        GetPartial(Row, 'B');
        DeleteRow('B');
        asserterror Value := Row.Name;
        exit(LastError());
    end;
    procedure G2(): Text var Row: Record "LL Row"; begin Setup(); GetPartial(Row, 'B'); DeleteRow(''); exit(Row.Name); end;
    procedure G3(): Text
    var
        Row: Record "LL Row";
    begin
        Setup();
        GetPartial(Row, 'B');
        DeleteRow('B');
        asserterror Row.Validate(Name, 'changed');
        exit(LastError());
    end;
    procedure G4(): Text
    var
        Row: Record "LL Row";
    begin
        Setup();
        GetPartial(Row, 'B');
        DeleteRow('B');
        asserterror Row.Rename(5);
        exit(LastError());
    end;
    procedure RF1(): Text
    var
        RR: RecordRef;
    begin
        Setup();
        RR.Open(Database::"LL Row", false, 'B');
        RR.SetLoadFields(1);
        RR.FindFirst();
        exit(Format(RR.Field(2).Value));
    end;
    procedure RF2(): Text
    var
        Row: Record "LL Row";
        RR: RecordRef;
    begin
        Setup();
        GetPartial(Row, 'B');
        RR.GetTable(Row);
        exit(Format(RR.Field(2).Value));
    end;
    procedure C2(): Text var Row: Record "LL Row"; begin Setup(); GetPartial(Row, ''); exit(Row.Name); end;
    local procedure SameRows(OtherName: Text; Pause: Integer)
    var
        Row: Record "LL Row";
        SameId: Guid;
        I: Integer;
    begin
        Evaluate(SameId, '{5A0D3C71-2B4E-4F19-9C6A-7E1B8D2A1110}');
        for I := 1 to 2 do begin
            Clear(Row);
            if I = 2 then
                Row.ChangeCompany('B');
            Row.Get(1);
            Row.Delete();
            Row.Name := 'own';
            if I = 2 then
                Row.Name := OtherName;
            Row.Amount := 10;
            Row.SystemId := SameId;
            Sleep(Pause);
            Row.Insert(false, true);
        end;
    end;
    procedure L13(): Text var Row: Record "LL Row"; begin Setup(); SameRows('other', 100); GetPartial(Row, ''); Row.ChangeCompany('B'); exit(Tried(Row)); end;
    procedure Shared(): Text
    var
        Row: Record "LL Shared";
    begin
        Setup();
        Row.Id := 1;
        Row.Name := 'shared';
        Row.Insert();
        Clear(Row);
        Row.ChangeCompany('B');
        Row.SetLoadFields(Id);
        Row.Get(1);
        exit(Row.Name);
    end;
    procedure Temp(): Text
    var
        Row: Record "LL Row" temporary;
    begin
        Setup();
        Row.Id := 1;
        Row.Name := 'temp';
        Row.Insert();
        Clear(Row);
        Row.ChangeCompany('B');
        Row.SetLoadFields(Id);
        Row.Get(1);
        exit(Row.Name);
    end;
    procedure OwnRename(): Text
    var
        Row: Record "LL Row";
    begin
        Setup();
        GetPartial(Row, '');
        DeleteRow('');
        Row.Rename(5);
    end;
}
"#;

fn answer(name: &str) -> String {
    match al_testkit::run_in(SRC, "C", name) {
        Err(Signal::Error(e)) => format!("raised {}", e.message),
        other => al_testkit::text(other),
    }
}

#[test]
fn issue_11100_a_later_load_reads_the_records_company() {
    const GONE: &str = "JIT loading of field(s): 'Name' failed for table: 'LL Row' identification values: 'Id='1''";
    const CHANGED: &str = "No||InconsistentRead|The field '$systemId' on table 'LL Row' has changed in the database between initial and JI";
    let mut wrong = Vec::new();
    for (cell, want) in [
        ("L1", "other".to_string()),
        ("L2", "other".into()),
        ("L3", "other".into()),
        ("L4", "other;other2;only;".into()),
        ("L6", "Yes|other".into()),
        ("L7", "No|other|Yes".into()),
        ("L8", "own/10 other/5".into()),
        ("L9", "only".into()),
        ("L10", CHANGED.into()),
        ("L11", CHANGED.into()),
        (
            "L12",
            format!("No||JustInTimeFieldLoad|{}", &GONE[..GONE.len().min(90)]),
        ),
        // The same SystemId, but the row of the new company was created later.
        (
            "L13",
            CHANGED.replace("'$systemId'", "'SystemCreatedAt'")[..CHANGED.len()].into(),
        ),
        ("G1", format!("JustInTimeFieldLoad|{GONE}")),
        ("G2", "other".into()),
        ("G3", format!("JustInTimeFieldLoad|{GONE}")),
        (
            "G4",
            format!("JustInTimeFieldLoad|{}", GONE.replace("'Name'", "'Name, Amount'")),
        ),
        ("RF1", "other".into()),
        ("RF2", "other".into()),
        ("C2", "own".into()),
    ] {
        let got = answer(cell);
        if got != want {
            wrong.push(format!("{cell}: {got}\n   want {want}"));
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}

/// Main's answer and no flag: the session's own company, a table that all companies share and a temporary record.
#[test]
fn a_later_load_outside_another_companys_rows_rests_on_no_assumption() {
    for (cell, want, flagged) in [
        ("L1", "other", true),
        ("C2", "own", false),
        ("Shared", "shared", false),
        ("Temp", "temp", false),
    ] {
        take_hits();
        assert_eq!(answer(cell), want, "{cell}");
        assert_eq!(
            take_hits().contains(&Assumption::LateLoadRecordCompany),
            flagged,
            "{cell}"
        );
    }
}

/// A Rename in the session company whose row is gone, with the Blob not loaded, stays refused: not measured there.
#[test]
fn a_rename_in_the_session_company_with_an_unloaded_blob_is_refused() {
    let got = al_testkit::run_in(SRC, "C", "OwnRename");
    assert!(
        matches!(&got, Err(Signal::Unsupported(why)) if why.contains("with a Blob field not loaded")),
        "{got:?}"
    );
}
