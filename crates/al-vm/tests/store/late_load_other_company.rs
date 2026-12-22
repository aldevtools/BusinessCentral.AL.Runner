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
    procedure Control_Used_Own(): Text begin exit(RunCall('Used', '', '', 'Plain')); end;
    procedure Modify_ToOther(): Text begin exit(RunCall('Modify', '', 'B', 'Plain')); end;
    procedure Modify_ToOwn(): Text begin exit(RunCall('Modify', 'B', '', 'Plain')); end;
    procedure Read_ToOther_WithoutBlob(): Text begin exit(RunCall('ReadName', '', 'B', 'NoBlob')); end;
    procedure Read_Own_SameId(): Text begin exit(RunCall('ReadName', '', '', 'AgainSameId')); end;
    procedure Read_Own_SameIdWithoutBlob(): Text begin exit(RunCall('ReadName', '', '', 'AgainNoBlob')); end;
    procedure Read_Other_SameId(): Text begin exit(RunCall('ReadName', 'B', 'B', 'AgainSameId')); end;
    procedure Read_Other_SameIdWithoutBlob(): Text begin exit(RunCall('ReadName', 'B', 'B', 'AgainNoBlob')); end;
    procedure LoadFields_ToOther_OtherId(): Text begin exit(RunCall('LoadFields', '', 'B', 'Plain')); end;
    procedure LoadFields_ToOther_SameId(): Text begin exit(RunCall('LoadFields', '', 'B', 'SameId')); end;
    procedure LoadFields_ToOwn_OtherId(): Text begin exit(RunCall('LoadFields', 'B', '', 'Plain')); end;
    procedure LoadFields_ToOwn_SameId(): Text begin exit(RunCall('LoadFields', 'B', '', 'SameId')); end;
    procedure Validate_ToOther_OtherId(): Text begin exit(RunCall('Validate', '', 'B', 'Plain')); end;
    procedure Validate_ToOther_SameId(): Text begin exit(RunCall('Validate', '', 'B', 'SameId')); end;
    procedure Validate_ToOwn_OtherId(): Text begin exit(RunCall('Validate', 'B', '', 'Plain')); end;
    procedure Validate_ToOwn_SameId(): Text begin exit(RunCall('Validate', 'B', '', 'SameId')); end;
    procedure Rename_ToOther_OtherId(): Text begin exit(RunCall('Rename', '', 'B', 'Plain')); end;
    procedure Rename_ToOther_SameId(): Text begin exit(RunCall('Rename', '', 'B', 'SameId')); end;
    procedure Rename_ToOwn_OtherId(): Text begin exit(RunCall('Rename', 'B', '', 'Plain')); end;
    procedure Rename_ToOwn_SameId(): Text begin exit(RunCall('Rename', 'B', '', 'SameId')); end;
    procedure Delete_ToOther_OtherId(): Text begin exit(RunCall('Delete', '', 'B', 'Plain')); end;
    procedure Delete_ToOther_SameId(): Text begin exit(RunCall('Delete', '', 'B', 'SameId')); end;
    procedure Delete_ToOwn_OtherId(): Text begin exit(RunCall('Delete', 'B', '', 'Plain')); end;
    procedure Delete_ToOwn_SameId(): Text begin exit(RunCall('Delete', 'B', '', 'SameId')); end;
    procedure Delete_ToOther_Gone(): Text begin exit(RunCall('Delete', '', 'B', 'Gone')); end;
    procedure Delete_Other_Gone(): Text begin exit(RunCall('Delete', 'B', 'B', 'Gone')); end;
    procedure Delete_Own_Gone(): Text begin exit(RunCall('Delete', '', '', 'Gone')); end;
    procedure Rename_Own_Gone(): Text begin exit(RunCall('Rename', '', '', 'Gone')); end;
    procedure Rename_Own_GoneBlobOnly(): Text begin exit(RunCall('Rename', '', '', 'GoneBlobOnly')); end;
    procedure Rename_Other_GoneBlobOnly(): Text begin exit(RunCall('Rename', 'B', 'B', 'GoneBlobOnly')); end;
    procedure Read_ToOwn_BlobOnlyThere(): Text begin exit(RunCall('ReadName', 'B', '', 'NoBlob')); end;
    procedure DeleteStatement_Own_Gone(): Text begin exit(RunCall('DeleteStatement', '', '', 'Gone')); end;
    procedure DeleteStatement_ToOther_OtherId(): Text begin exit(RunCall('DeleteStatement', '', 'B', 'Plain')); end;
    procedure Used_ToOther_OtherId(): Text begin exit(RunCall('Used', '', 'B', 'Plain')); end;
    procedure Used_ToOther_SameId(): Text begin exit(RunCall('Used', '', 'B', 'SameId')); end;
    procedure Used_Own_Reinserted(): Text begin exit(RunCall('Used', '', '', 'AgainOtherId')); end;
    procedure LoadFields_Own_Gone(): Text begin exit(RunCall('LoadFields', '', '', 'Gone')); end;
    procedure Used_Own_Gone(): Text begin exit(RunCall('Used', '', '', 'Gone')); end;
    procedure LoadFields_Other_Gone(): Text begin exit(RunCall('LoadFields', 'B', 'B', 'Gone')); end;
    procedure Used_Other_Gone(): Text begin exit(RunCall('Used', 'B', 'B', 'Gone')); end;
    procedure LoadFields_ToOther_Gone(): Text begin exit(RunCall('LoadFields', '', 'B', 'Gone')); end;
    procedure Used_ToOther_Gone(): Text begin exit(RunCall('Used', '', 'B', 'Gone')); end;
    procedure LoadFields_Own_Reinserted(): Text begin exit(RunCall('LoadFields', '', '', 'AgainOtherId')); end;
    procedure Validate_Own_Reinserted(): Text begin exit(RunCall('Validate', '', '', 'AgainOtherId')); end;
    procedure Rename_Own_Reinserted(): Text begin exit(RunCall('Rename', '', '', 'AgainOtherId')); end;
    procedure Delete_Own_Reinserted(): Text begin exit(RunCall('Delete', '', '', 'AgainOtherId')); end;
    procedure LoadFields_Other_Reinserted(): Text begin exit(RunCall('LoadFields', 'B', 'B', 'AgainOtherId')); end;
    procedure Validate_Other_Reinserted(): Text begin exit(RunCall('Validate', 'B', 'B', 'AgainOtherId')); end;
    procedure Rename_Other_Reinserted(): Text begin exit(RunCall('Rename', 'B', 'B', 'AgainOtherId')); end;
    procedure Delete_Other_Reinserted(): Text begin exit(RunCall('Delete', 'B', 'B', 'AgainOtherId')); end;
    // CallName on a partial record of row 1, fetched in the company Fetched; the call reaches the row of the company Reached.
    local procedure RunCall(CallName: Text; Fetched: Text; Reached: Text; State: Text): Text
    var
        Row: Record "LL Row";
        Parts: List of [Text];
        Answer: Text;
    begin
        SetupBlobs(State);
        if Fetched <> '' then
            Row.ChangeCompany(Fetched);
        if State = 'GoneBlobOnly' then
            Row.SetLoadFields(Name, Amount)
        else
            Row.SetLoadFields(Id);
        Row.Get(1);
        case State of
            'Gone', 'GoneBlobOnly':
                DeleteRow(Reached);
            'AgainSameId':
                Again(Reached, 'b', true);
            'AgainNoBlob':
                Again(Reached, '', true);
            'AgainOtherId':
                Again(Reached, 'b', false);
        end;
        if Reached <> Fetched then
            if Reached = '' then
                Row.ChangeCompany(CompanyName())
            else
                Row.ChangeCompany(Reached);
        Commit();
        asserterror begin
            CallOn(Row, CallName);
            Answer := 'done ' + Describe('') + ' ' + Describe('B');
            Error('');
        end;
        if Answer <> '' then
            exit(Answer);
        // The code, then the quoted parts: the field that differs and the fields that were to load.
        Parts := GetLastErrorText().Split('''');
        case GetLastErrorCode() of
            'InconsistentRead':
                exit('InconsistentRead|' + Parts.Get(2) + '|' + Parts.Get(6));
            'JustInTimeFieldLoad':
                exit('JustInTimeFieldLoad|' + Parts.Get(2));
        end;
        if CallName = 'Used' then
            exit(GetLastErrorText());
        exit(GetLastErrorCode());
    end;

    local procedure CallOn(var Row: Record "LL Row"; CallName: Text)
    var
        Value: Text;
        Loaded: Boolean;
    begin
        case CallName of
            'ReadName':
                Value := Row.Name;
            'LoadFields':
                Row.LoadFields(Name);
            'Validate':
                Row.Validate(Name, 'val');
            'Rename':
                Row.Rename(9);
            'Delete':
                if Row.Delete() then;
            'DeleteStatement':
                Row.Delete();
            'Used':
                begin
                    Loaded := Row.LoadFields(Name);
                    Error('%1|%2', Loaded, Row.AreFieldsLoaded(Name));
                end;
            'Modify':
                begin
                    Row.Amount := 77;
                    Row.Modify();
                end;
        end;
    end;

    local procedure SetupBlobs(State: Text)
    var
        Row: Record "LL Row";
    begin
        if not Row.Get(1) then
            Setup();
        DeleteRow('');
        DeleteRow('B');
        InsertBlobRow('', 'own', 10, 'b', State = 'SameId');
        Sleep(20);
        if State = 'NoBlob' then
            InsertBlobRow('B', 'other', 200, '', false)
        else
            InsertBlobRow('B', 'other', 200, 'b', State = 'SameId');
        if State in ['AgainSameId', 'AgainNoBlob', 'AgainOtherId'] then begin
            Again('', 'b', true);
            Again('B', 'b', true);
            Sleep(20);
        end;
    end;

    local procedure Again(InCompany: Text; Data: Text; SameId: Boolean)
    begin
        DeleteRow(InCompany);
        InsertBlobRow(InCompany, 'again', 5, Data, SameId);
    end;

    local procedure InsertBlobRow(InCompany: Text; Name: Text; Amount: Integer; Data: Text; SameId: Boolean)
    var
        Row: Record "LL Row";
        Id: Guid;
        OutStr: OutStream;
    begin
        if InCompany <> '' then
            Row.ChangeCompany(InCompany);
        Row.Id := 1;
        Row.Name := CopyStr(Name, 1, 30);
        Row.Amount := Amount;
        if Data <> '' then begin
            Row.Data.CreateOutStream(OutStr);
            OutStr.WriteText(Data);
        end;
        if SameId then
            Evaluate(Id, '{5A0D3C71-2B4E-4F19-9C6A-7E1B8D2A1110}')
        else
            Id := CreateGuid();
        Row.SystemId := Id;
        Row.Insert(false, true);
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

/// LateLoadOtherCompanyCalls.al, and L14 to L17 and G5: every call that loads late names the fields it needs. A row that is gone and another
/// row under the key are the same errors for all of them; a Modify goes by the row version instead.
#[test]
fn issue_11100_every_call_that_loads_late_checks_the_row_it_reaches() {
    let mut wrong = Vec::new();
    for (cell, want) in [
        ("Control_Used_Own", "Yes|Yes"),
        ("Modify_ToOther", "DB:RecordChanged"),
        ("Modify_ToOwn", "done own/77 other/200"),
        ("Read_ToOther_WithoutBlob", "InconsistentRead|Data|Name"),
        ("Read_Own_SameId", "InconsistentRead|SystemCreatedAt|Name"),
        ("Read_Own_SameIdWithoutBlob", "InconsistentRead|Data|Name"),
        ("Read_Other_SameId", "InconsistentRead|SystemCreatedAt|Name"),
        ("Read_Other_SameIdWithoutBlob", "InconsistentRead|Data|Name"),
        ("LoadFields_ToOther_OtherId", "InconsistentRead|$systemId|Name"),
        ("LoadFields_ToOther_SameId", "InconsistentRead|SystemCreatedAt|Name"),
        ("LoadFields_ToOwn_OtherId", "InconsistentRead|$systemId|Name"),
        ("LoadFields_ToOwn_SameId", "InconsistentRead|SystemCreatedAt|Name"),
        ("Validate_ToOther_OtherId", "InconsistentRead|$systemId|Name"),
        ("Validate_ToOther_SameId", "InconsistentRead|SystemCreatedAt|Name"),
        ("Validate_ToOwn_OtherId", "InconsistentRead|$systemId|Name"),
        ("Validate_ToOwn_SameId", "InconsistentRead|SystemCreatedAt|Name"),
        ("Rename_ToOther_OtherId", "InconsistentRead|$systemId|Name, Amount"),
        ("Rename_ToOther_SameId", "InconsistentRead|SystemCreatedAt|Name, Amount"),
        ("Rename_ToOwn_OtherId", "InconsistentRead|$systemId|Name, Amount"),
        ("Rename_ToOwn_SameId", "InconsistentRead|SystemCreatedAt|Name, Amount"),
        ("Delete_ToOther_OtherId", "InconsistentRead|$systemId|Name, Amount"),
        ("Delete_ToOther_SameId", "InconsistentRead|SystemCreatedAt|Name, Amount"),
        ("Delete_ToOwn_OtherId", "InconsistentRead|$systemId|Name, Amount"),
        ("Delete_ToOwn_SameId", "InconsistentRead|SystemCreatedAt|Name, Amount"),
        ("Delete_ToOther_Gone", "JustInTimeFieldLoad|Name, Amount"),
        ("Delete_Other_Gone", "JustInTimeFieldLoad|Name, Amount"),
        ("Delete_Own_Gone", "JustInTimeFieldLoad|Name, Amount"),
        ("Rename_Own_Gone", "JustInTimeFieldLoad|Name, Amount"),
        ("Rename_Own_GoneBlobOnly", "DB:RecordNotFound"),
        ("Rename_Other_GoneBlobOnly", "DB:RecordNotFound"),
        ("Read_ToOwn_BlobOnlyThere", "InconsistentRead|Data|Name"),
        ("DeleteStatement_Own_Gone", "JustInTimeFieldLoad|Name, Amount"),
        (
            "DeleteStatement_ToOther_OtherId",
            "InconsistentRead|$systemId|Name, Amount",
        ),
        ("Used_ToOther_OtherId", "InconsistentRead|$systemId|Name"),
        ("Used_ToOther_SameId", "InconsistentRead|SystemCreatedAt|Name"),
        ("Used_Own_Reinserted", "InconsistentRead|$systemId|Name"),
        ("LoadFields_Own_Gone", "JustInTimeFieldLoad|Name"),
        ("Used_Own_Gone", "No|No"),
        ("LoadFields_Other_Gone", "JustInTimeFieldLoad|Name"),
        ("Used_Other_Gone", "No|No"),
        ("LoadFields_ToOther_Gone", "JustInTimeFieldLoad|Name"),
        ("Used_ToOther_Gone", "No|No"),
        ("LoadFields_Own_Reinserted", "InconsistentRead|$systemId|Name"),
        ("Validate_Own_Reinserted", "InconsistentRead|$systemId|Name"),
        ("Rename_Own_Reinserted", "InconsistentRead|$systemId|Name, Amount"),
        ("Delete_Own_Reinserted", "InconsistentRead|$systemId|Name, Amount"),
        ("LoadFields_Other_Reinserted", "InconsistentRead|$systemId|Name"),
        ("Validate_Other_Reinserted", "InconsistentRead|$systemId|Name"),
        ("Rename_Other_Reinserted", "InconsistentRead|$systemId|Name, Amount"),
        ("Delete_Other_Reinserted", "InconsistentRead|$systemId|Name, Amount"),
    ] {
        take_hits();
        let got = answer(cell);
        let flagged = take_hits().contains(&Assumption::LateLoadRecordCompany);
        // A Modify and the control are main's answer.
        if got != want || (!flagged && !cell.starts_with("Modify") && !cell.starts_with("Control")) {
            wrong.push(format!("{cell}: {got} (flagged {flagged})\n   want {want}"));
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}
