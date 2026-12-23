// Neighbor of al-vm bgsession.rs `failed_session_served` (assumption failed-session-rolls-back, al-runner issue 10993): a background
// session that calls NumberSequence and fails keeps main's refusal ("NotRun" on both binaries, no row in differences.tsv). It has an
// app of its own: a refused codeunit that changed a number sequence makes every later codeunit of the run not run.

table 50199 "BN Other"
{
    DataClassification = SystemMetadata;
    fields { field(1; "Key"; Code[30]) { } }
    keys { key(PK; "Key") { Clustered = true; } }
}

// Starts no record: inserts and fails.

codeunit 50198 "BN Plain Failer"
{
    trigger OnRun()
    var
        Row: Record "BN R14";
    begin
        Row."Key" := 'ROW';
        Row.Insert();
        Error('fails on purpose');
    end;
}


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


table 50112 "BN R12"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}


codeunit 50132 "BN W12"
{
    TableNo = "BN R12";

    trigger OnRun()
    var
        Row: Record "BN R12";
        Row2: Record "BN Other";
        RecRef: RecordRef;
        Lbl: Label 'a label text';
    begin
            NumberSequence.Insert('BN SEQ');
            Put('ROW');
            Error('fails on purpose');
    end;

    local procedure Put(RowKey: Code[30])
    var
        Row: Record "BN R12";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;
}


codeunit 50152 "BN T Number Sequence"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
        Row: Record "BN R12";
        SessionId: Integer;
        T: Integer;
    begin
        T := Database::"BN R12";
        H.Clean(T, 'ROW');

        Row."Key" := 'GO';
        ClearLastError();
        if not H.Started(TryStart(SessionId, Row), SessionId) then
            exit;
        if H.Has(T, 'ROW') then
            Error('the row is there');
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BN R12")
    begin
        Session.StartSession(SessionId, Codeunit::"BN W12", CompanyName(), Row);
    end;
}


// Runs first (lowest id) and passes on both binaries: the neighbor tool compares only an app in which a test ran.
codeunit 50151 "BN T Seq Control"
{
    Subtype = Test;

    [Test]
    procedure Runs()
    begin
    end;
}
