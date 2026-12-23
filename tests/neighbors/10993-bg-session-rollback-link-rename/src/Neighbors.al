// Neighbor of al-vm bgsession.rs `bg_write_measured` (assumption failed-session-rolls-back, al-runner issue 10993): a failed
// session that does a Rename of a Record Link row. An app of its own: a refused session taints every later reader of
// Record Link. The RecordRef form is in al-testrun runner_isolation.rs.

codeunit 50197 "BN Helper"
{
    procedure Clean(TableNo: Integer; RowKey: Code[30])
    var
        RecRef: RecordRef;
    begin
        RecRef.Open(TableNo);
        RecRef.Field(1).SetRange(RowKey);
        if RecRef.FindFirst() then
            RecRef.Delete();
        Commit();
    end;

    procedure Seed(TableNo: Integer; RowKey: Code[30])
    var
        RecRef: RecordRef;
    begin
        Clean(TableNo, RowKey);
        RecRef.Open(TableNo);
        RecRef.Field(1).Value := RowKey;
        RecRef.Field(2).Value := 'STARTER';
        RecRef.Insert();
        Commit();
    end;

    procedure Has(TableNo: Integer; RowKey: Code[30]): Boolean
    var
        RecRef: RecordRef;
    begin
        RecRef.Open(TableNo);
        RecRef.Field(1).SetRange(RowKey);
        exit(RecRef.FindFirst());
    end;

    procedure ValueOf(TableNo: Integer; RowKey: Code[30]): Text
    var
        RecRef: RecordRef;
    begin
        RecRef.Open(TableNo);
        RecRef.Field(1).SetRange(RowKey);
        if not RecRef.FindFirst() then
            exit('<no row>');
        exit(RecRef.Field(2).Value);
    end;

    // The session started: waits for it. False on BC 27, where the harness refuses the start (the tests then end).
    procedure Started(StartOk: Boolean; SessionId: Integer): Boolean
    var
        Tries: Integer;
    begin
        if not StartOk then begin
#if BC28PLUS
            Error(GetLastErrorText());
#else
            if GetLastErrorCode() <> 'TestStartSessionNotAllowed' then
                Error(GetLastErrorText());
            exit(false);
#endif
        end;
        while Session.IsSessionActive(SessionId) and (Tries < 300) do begin
            Sleep(100);
            Tries += 1;
        end;
        exit(true);
    end;
}

// R25: the failed session does a Rename of Record Link through a Record. The commit control on BC 28.5 shows no effect of the
// statement, so it is not measured: main's refusal is kept (NotRun on both binaries, no row in differences.tsv).

table 50125 "BN R25"
{
    DataClassification = SystemMetadata;
    fields { field(1; "Key"; Code[30]) { } }
    keys { key(PK; "Key") { Clustered = true; } }
}

codeunit 50175 "BN W25"
{
    TableNo = "BN R25";

    trigger OnRun()
    var
        Row: Record "BN R25";
        RecLink: Record "Record Link";
    begin
        Row.Get('ROW');
        RecLink.SetRange("Record ID", Row.RecordId());
        RecLink.FindFirst();
        RecLink.Rename(RecLink."Link ID" + 1000000);
        Error('fails on purpose');
    end;
}

codeunit 50185 "BN T R25"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
        Row: Record "BN R25";
        SessionId: Integer;
    begin
        H.Clean(Database::"BN R25", 'ROW');
        Row."Key" := 'ROW';
        Row.Insert();
        Row.AddLink('https://starter.example/', 'starter');
        Commit();
        ClearLastError();
        if not H.Started(TryStart(SessionId, Row), SessionId) then
            exit;
        if not H.Has(Database::"BN R25", 'ROW') then
            Error('the row is gone');
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BN R25")
    begin
        Session.StartSession(SessionId, Codeunit::"BN W25", CompanyName(), Row);
    end;
}

// A control that runs on both binaries, so the two runs are compared.
codeunit 50150 "BN T Control"
{
    Subtype = Test;

    [Test]
    procedure Case()
    begin
    end;
}
