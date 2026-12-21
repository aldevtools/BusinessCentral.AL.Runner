// Neighbors of al-vm bgsession.rs `failed_session_served` (assumption failed-session-rolls-back, al-runner issue 10993): a
// background session that fails. The refusals of this file are shapes no cell measures; they keep main's refusal ("NotRun"
// on both binaries, so no row in differences.tsv): a Timeout (R13), no Record handed over (R14), a
// filtered Record (R15), a session that ends with no error (R16), an error TestField raises (R17), a Modify of a missing row (R18), a SetTaskReady call (R19).
// Each has a table, a worker and a test codeunit of its own under RequiredTestIsolation = Disabled, so a refused scenario does
// not taint the later ones. Matrix.al holds the served cells (the corpus file BgSessionMatrix.al, with its controls). On BC 27 the
// corpus harness refuses StartSession in a test (RQ_D03's #else branch): each test then checks that text and ends.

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


table 50113 "BN R13"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}


codeunit 50133 "BN W13"
{
    TableNo = "BN R13";

    trigger OnRun()
    var
        Row: Record "BN R13";
        Row2: Record "BN Other";
        RecRef: RecordRef;
        Lbl: Label 'a label text';
    begin
            Put('ROW');
            Error('fails on purpose');
    end;

    local procedure Put(RowKey: Code[30])
    var
        Row: Record "BN R13";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;
}


codeunit 50153 "BN T Timeout"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
        Row: Record "BN R13";
        SessionId: Integer;
        T: Integer;
    begin
        T := Database::"BN R13";
        H.Clean(T, 'ROW');

        Row."Key" := 'GO';
        ClearLastError();
        if not H.Started(TryStart(SessionId, Row), SessionId) then
            exit;
        if H.Has(T, 'ROW') then
            Error('the row is there');
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BN R13")
    begin
        Session.StartSession(SessionId, Codeunit::"BN W13", CompanyName(), Row, 30000);
    end;
}


table 50114 "BN R14"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}


codeunit 50134 "BN W14"
{
    TableNo = "BN R14";

    trigger OnRun()
    var
        Row: Record "BN R14";
        Row2: Record "BN Other";
        RecRef: RecordRef;
        Lbl: Label 'a label text';
    begin
            Put('ROW');
            Error('fails on purpose');
    end;

    local procedure Put(RowKey: Code[30])
    var
        Row: Record "BN R14";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;
}


codeunit 50154 "BN T No Record"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
        Row: Record "BN R14";
        SessionId: Integer;
        T: Integer;
    begin
        T := Database::"BN R14";
        H.Clean(T, 'ROW');

        ClearLastError();
        if not H.Started(TryStart(SessionId, Row), SessionId) then
            exit;
        if H.Has(T, 'ROW') then
            Error('the row is there');
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BN R14")
    begin
        Session.StartSession(SessionId, Codeunit::"BN Plain Failer", CompanyName());
    end;
}


table 50115 "BN R15"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}


codeunit 50135 "BN W15"
{
    TableNo = "BN R15";

    trigger OnRun()
    var
        Row: Record "BN R15";
        Row2: Record "BN Other";
        RecRef: RecordRef;
        Lbl: Label 'a label text';
    begin
            Put('ROW');
            Error('fails on purpose');
    end;

    local procedure Put(RowKey: Code[30])
    var
        Row: Record "BN R15";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;
}


codeunit 50155 "BN T Filtered Record"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
        Row: Record "BN R15";
        SessionId: Integer;
        T: Integer;
    begin
        T := Database::"BN R15";
        H.Clean(T, 'ROW');

        Row."Key" := 'GO';
        Row.SetFilter(Value, '<>zzz');
        ClearLastError();
        if not H.Started(TryStart(SessionId, Row), SessionId) then
            exit;
        if H.Has(T, 'ROW') then
            Error('the row is there');
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BN R15")
    begin
        Session.StartSession(SessionId, Codeunit::"BN W15", CompanyName(), Row);
    end;
}


table 50116 "BN R16"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}


codeunit 50136 "BN W16"
{
    TableNo = "BN R16";

    trigger OnRun()
    var
        Row: Record "BN R16";
        Row2: Record "BN Other";
        RecRef: RecordRef;
        Lbl: Label 'a label text';
    begin
            Put('ROW');
    end;

    local procedure Put(RowKey: Code[30])
    var
        Row: Record "BN R16";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;
}


codeunit 50156 "BN T No Error"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
        Row: Record "BN R16";
        SessionId: Integer;
        T: Integer;
    begin
        T := Database::"BN R16";
        H.Clean(T, 'ROW');

        Row."Key" := 'GO';
        ClearLastError();
        if not H.Started(TryStart(SessionId, Row), SessionId) then
            exit;
        if not H.Has(T, 'ROW') then
            Error('the row is gone');
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BN R16")
    begin
        Session.StartSession(SessionId, Codeunit::"BN W16", CompanyName(), Row);
    end;
}


table 50117 "BN R17"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}


codeunit 50137 "BN W17"
{
    TableNo = "BN R17";

    trigger OnRun()
    var
        Row: Record "BN R17";
        Row2: Record "BN Other";
        RecRef: RecordRef;
        Lbl: Label 'a label text';
    begin
            Put('ROW');
            Row.TestField(Value, 'OTHER');
    end;

    local procedure Put(RowKey: Code[30])
    var
        Row: Record "BN R17";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;
}


codeunit 50157 "BN T Test Field"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
        Row: Record "BN R17";
        SessionId: Integer;
        T: Integer;
    begin
        T := Database::"BN R17";
        H.Clean(T, 'ROW');

        Row."Key" := 'GO';
        ClearLastError();
        if not H.Started(TryStart(SessionId, Row), SessionId) then
            exit;
        if H.Has(T, 'ROW') then
            Error('the row is there');
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BN R17")
    begin
        Session.StartSession(SessionId, Codeunit::"BN W17", CompanyName(), Row);
    end;
}


table 50118 "BN R18"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}


codeunit 50138 "BN W18"
{
    TableNo = "BN R18";

    trigger OnRun()
    var
        Row: Record "BN R18";
        Row2: Record "BN Other";
        RecRef: RecordRef;
        Lbl: Label 'a label text';
    begin
            Put('ROW');
            Row."Key" := 'MISSING'; Row.Value := 'x'; Row.Modify();
    end;

    local procedure Put(RowKey: Code[30])
    var
        Row: Record "BN R18";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;
}


codeunit 50158 "BN T Modify Missing"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
        Row: Record "BN R18";
        SessionId: Integer;
        T: Integer;
    begin
        T := Database::"BN R18";
        H.Clean(T, 'ROW');

        Row."Key" := 'GO';
        ClearLastError();
        if not H.Started(TryStart(SessionId, Row), SessionId) then
            exit;
        if H.Has(T, 'ROW') then
            Error('the row is there');
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BN R18")
    begin
        Session.StartSession(SessionId, Codeunit::"BN W18", CompanyName(), Row);
    end;
}


// R19: a session that calls TaskScheduler.SetTaskReady on a task it created and fails. No cell of BgSessionMatrix.al runs
// SetTaskReady: the runner keeps main's refusal (NotRun on both binaries, no row in differences.tsv).

table 50119 "BN R19"
{
    DataClassification = SystemMetadata;
    fields { field(1; "Key"; Code[30]) { } }
    keys { key(PK; "Key") { Clustered = true; } }
}


codeunit 50139 "BN W19"
{
    TableNo = "BN R19";

    trigger OnRun()
    var
        Row: Record "BN R19";
        Task: Record "Scheduled Task";
        TaskId: Guid;
    begin
        Row."Key" := 'ROW';
        Row.Insert();
        TaskId := TaskScheduler.CreateTask(Codeunit::"BN Plain Failer", 0, false);
        TaskScheduler.SetTaskReady(TaskId);
        if Task.Get(TaskId) then;
        Error('fails on purpose');
    end;
}


codeunit 50159 "BN T Set Task Ready"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
        Row: Record "BN R19";
        SessionId: Integer;
        T: Integer;
    begin
        T := Database::"BN R19";
        H.Clean(T, 'ROW');

        Row."Key" := 'GO';
        ClearLastError();
        if not H.Started(TryStart(SessionId, Row), SessionId) then
            exit;
        if H.Has(T, 'ROW') then
            Error('the row is there');
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BN R19")
    begin
        Session.StartSession(SessionId, Codeunit::"BN W19", CompanyName(), Row);
    end;
}
