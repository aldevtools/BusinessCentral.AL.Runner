// Neighbors of al-vm bgsession.rs `failed_session_served` (assumption failed-session-rolls-back, corpus PR 2399, al-runner issue
// 10993): a background session that fails with an Error. Each scenario has a table, a worker codeunit and a test codeunit of
// its own under RequiredTestIsolation = Disabled, so a refused scenario does not taint the later ones (a later codeunit that
// reads a table an earlier one wrote and did not finish is refused). The first four are the cells BR03 to BR06 of the corpus
// PR; every other one is a shape no cell measures and keeps main's refusal. On BC 27 the corpus harness refuses StartSession
// in a test (RQ_D03's #else branch): each test then checks that text and ends.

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

table 50100 "BN R0"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}

codeunit 50120 "BN W0"
{
    TableNo = "BN R0";

    trigger OnRun()
    var
        Row: Record "BN R0";
        Row2: Record "BN Other";
        RecRef: RecordRef;
        Lbl: Label 'a label text';
    begin
            Put('ROW');
            Error('fails on purpose');
    end;

    local procedure Put(RowKey: Code[30])
    var
        Row: Record "BN R0";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;
}

codeunit 50140 "BN T Insert"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
        Row: Record "BN R0";
        SessionId: Integer;
        T: Integer;
    begin
        T := Database::"BN R0";
        H.Clean(T, 'ROW');

        Row."Key" := 'GO';
        ClearLastError();
        if not H.Started(TryStart(SessionId, Row), SessionId) then
            exit;
        if H.Has(T, 'ROW') then
            Error('the failed session''s row is there');
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BN R0")
    begin
        Session.StartSession(SessionId, Codeunit::"BN W0", CompanyName(), Row);
    end;
}

table 50101 "BN R1"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}

codeunit 50121 "BN W1"
{
    TableNo = "BN R1";

    trigger OnRun()
    var
        Row: Record "BN R1";
        Row2: Record "BN Other";
        RecRef: RecordRef;
        Lbl: Label 'a label text';
    begin
            Put('A');
            Commit();
            Put('B');
            Error('fails on purpose');
    end;

    local procedure Put(RowKey: Code[30])
    var
        Row: Record "BN R1";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;
}

codeunit 50141 "BN T Commit Insert"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
        Row: Record "BN R1";
        SessionId: Integer;
        T: Integer;
    begin
        T := Database::"BN R1";
        H.Clean(T, 'A');
        H.Clean(T, 'B');

        Row."Key" := 'GO';
        ClearLastError();
        if not H.Started(TryStart(SessionId, Row), SessionId) then
            exit;
        if not H.Has(T, 'A') then
            Error('the committed row is gone');
        if H.Has(T, 'B') then
            Error('the open row stayed');
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BN R1")
    begin
        Session.StartSession(SessionId, Codeunit::"BN W1", CompanyName(), Row);
    end;
}

table 50102 "BN R2"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}

codeunit 50122 "BN W2"
{
    TableNo = "BN R2";

    trigger OnRun()
    var
        Row: Record "BN R2";
        Row2: Record "BN Other";
        RecRef: RecordRef;
        Lbl: Label 'a label text';
    begin
            Row.Get('ROW');
            Row.Value := 'SESSION';
            Row.Modify();
            Error('fails on purpose');
    end;

    local procedure Put(RowKey: Code[30])
    var
        Row: Record "BN R2";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;
}

codeunit 50142 "BN T Modify"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
        Row: Record "BN R2";
        SessionId: Integer;
        T: Integer;
    begin
        T := Database::"BN R2";
        H.Seed(T, 'ROW');

        Row."Key" := 'GO';
        ClearLastError();
        if not H.Started(TryStart(SessionId, Row), SessionId) then
            exit;
        if H.ValueOf(T, 'ROW') <> 'STARTER' then
            Error('the modify stayed');
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BN R2")
    begin
        Session.StartSession(SessionId, Codeunit::"BN W2", CompanyName(), Row);
    end;
}

table 50103 "BN R3"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}

codeunit 50123 "BN W3"
{
    TableNo = "BN R3";

    trigger OnRun()
    var
        Row: Record "BN R3";
        Row2: Record "BN Other";
        RecRef: RecordRef;
        Lbl: Label 'a label text';
    begin
            Row.Get('ROW');
            Row.Delete();
            Error('fails on purpose');
    end;

    local procedure Put(RowKey: Code[30])
    var
        Row: Record "BN R3";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;
}

codeunit 50143 "BN T Delete"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
        Row: Record "BN R3";
        SessionId: Integer;
        T: Integer;
    begin
        T := Database::"BN R3";
        H.Seed(T, 'ROW');

        Row."Key" := 'GO';
        ClearLastError();
        if not H.Started(TryStart(SessionId, Row), SessionId) then
            exit;
        if not H.Has(T, 'ROW') then
            Error('the delete stayed');
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BN R3")
    begin
        Session.StartSession(SessionId, Codeunit::"BN W3", CompanyName(), Row);
    end;
}

table 50104 "BN R4"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}

codeunit 50124 "BN W4"
{
    TableNo = "BN R4";

    trigger OnRun()
    var
        Row: Record "BN R4";
        Row2: Record "BN Other";
        RecRef: RecordRef;
        Lbl: Label 'a label text';
    begin
            Put('NEW');
            Row.Get('SEED');
            Row.Value := 'SESSION';
            Row.Modify();
            Error('fails on purpose');
    end;

    local procedure Put(RowKey: Code[30])
    var
        Row: Record "BN R4";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;
}

codeunit 50144 "BN T Two Kinds"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
        Row: Record "BN R4";
        SessionId: Integer;
        T: Integer;
    begin
        T := Database::"BN R4";
        H.Clean(T, 'NEW');
        H.Seed(T, 'SEED');

        Row."Key" := 'GO';
        ClearLastError();
        if not H.Started(TryStart(SessionId, Row), SessionId) then
            exit;
        if H.Has(T, 'NEW') or (H.ValueOf(T, 'SEED') <> 'STARTER') then
            Error('a write stayed');
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BN R4")
    begin
        Session.StartSession(SessionId, Codeunit::"BN W4", CompanyName(), Row);
    end;
}

table 50105 "BN R5"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}

codeunit 50125 "BN W5"
{
    TableNo = "BN R5";

    trigger OnRun()
    var
        Row: Record "BN R5";
        Row2: Record "BN Other";
        RecRef: RecordRef;
        Lbl: Label 'a label text';
    begin
            Row.SetRange("Key", 'ROW');
            Row.ModifyAll(Value, 'SESSION');
            Error('fails on purpose');
    end;

    local procedure Put(RowKey: Code[30])
    var
        Row: Record "BN R5";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;
}

codeunit 50145 "BN T Modify All"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
        Row: Record "BN R5";
        SessionId: Integer;
        T: Integer;
    begin
        T := Database::"BN R5";
        H.Seed(T, 'ROW');

        Row."Key" := 'GO';
        ClearLastError();
        if not H.Started(TryStart(SessionId, Row), SessionId) then
            exit;
        if H.ValueOf(T, 'ROW') <> 'STARTER' then
            Error('the ModifyAll stayed');
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BN R5")
    begin
        Session.StartSession(SessionId, Codeunit::"BN W5", CompanyName(), Row);
    end;
}

table 50106 "BN R6"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}

codeunit 50126 "BN W6"
{
    TableNo = "BN R6";

    trigger OnRun()
    var
        Row: Record "BN R6";
        Row2: Record "BN Other";
        RecRef: RecordRef;
        Lbl: Label 'a label text';
    begin
            Put('A');
            Commit();
            Put('B');
            Commit();
            Put('C');
            Error('fails on purpose');
    end;

    local procedure Put(RowKey: Code[30])
    var
        Row: Record "BN R6";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;
}

codeunit 50146 "BN T Two Commits"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
        Row: Record "BN R6";
        SessionId: Integer;
        T: Integer;
    begin
        T := Database::"BN R6";
        H.Clean(T, 'A');
        H.Clean(T, 'B');
        H.Clean(T, 'C');

        Row."Key" := 'GO';
        ClearLastError();
        if not H.Started(TryStart(SessionId, Row), SessionId) then
            exit;
        if not (H.Has(T, 'A') and H.Has(T, 'B')) or H.Has(T, 'C') then
            Error('rows differ');
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BN R6")
    begin
        Session.StartSession(SessionId, Codeunit::"BN W6", CompanyName(), Row);
    end;
}

table 50107 "BN R7"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}

codeunit 50127 "BN W7"
{
    TableNo = "BN R7";

    trigger OnRun()
    var
        Row: Record "BN R7";
        Row2: Record "BN Other";
        RecRef: RecordRef;
        Lbl: Label 'a label text';
    begin
            Put('ROW');
            Row.Get('NONE');
    end;

    local procedure Put(RowKey: Code[30])
    var
        Row: Record "BN R7";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;
}

codeunit 50147 "BN T Platform Error"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
        Row: Record "BN R7";
        SessionId: Integer;
        T: Integer;
    begin
        T := Database::"BN R7";
        H.Clean(T, 'ROW');

        Row."Key" := 'GO';
        ClearLastError();
        if not H.Started(TryStart(SessionId, Row), SessionId) then
            exit;
        if H.Has(T, 'ROW') then
            Error('the row is there');
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BN R7")
    begin
        Session.StartSession(SessionId, Codeunit::"BN W7", CompanyName(), Row);
    end;
}

table 50108 "BN R8"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}

codeunit 50128 "BN W8"
{
    TableNo = "BN R8";

    trigger OnRun()
    var
        Row: Record "BN R8";
        Row2: Record "BN Other";
        RecRef: RecordRef;
        Lbl: Label 'a label text';
    begin
            Put('ROW');
            Error(Lbl);
    end;

    local procedure Put(RowKey: Code[30])
    var
        Row: Record "BN R8";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;
}

codeunit 50148 "BN T Label Error"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
        Row: Record "BN R8";
        SessionId: Integer;
        T: Integer;
    begin
        T := Database::"BN R8";
        H.Clean(T, 'ROW');

        Row."Key" := 'GO';
        ClearLastError();
        if not H.Started(TryStart(SessionId, Row), SessionId) then
            exit;
        if H.Has(T, 'ROW') then
            Error('the row is there');
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BN R8")
    begin
        Session.StartSession(SessionId, Codeunit::"BN W8", CompanyName(), Row);
    end;
}

table 50109 "BN R9"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}

codeunit 50129 "BN W9"
{
    TableNo = "BN R9";

    trigger OnRun()
    var
        Row: Record "BN R9";
        Row2: Record "BN Other";
        RecRef: RecordRef;
        Lbl: Label 'a label text';
    begin
            Put('ROW');
            Row2."Key" := 'ROW2';
            Row2.Insert();
            Error('fails on purpose');
    end;

    local procedure Put(RowKey: Code[30])
    var
        Row: Record "BN R9";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;
}

codeunit 50149 "BN T Two Tables"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
        Row: Record "BN R9";
        SessionId: Integer;
        T: Integer;
    begin
        T := Database::"BN R9";
        H.Clean(T, 'ROW');

        Row."Key" := 'GO';
        ClearLastError();
        if not H.Started(TryStart(SessionId, Row), SessionId) then
            exit;
        if H.Has(T, 'ROW') then
            Error('the row is there');
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BN R9")
    begin
        Session.StartSession(SessionId, Codeunit::"BN W9", CompanyName(), Row);
    end;
}

table 50110 "BN R10"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}

codeunit 50130 "BN W10"
{
    TableNo = "BN R10";

    trigger OnRun()
    var
        Row: Record "BN R10";
        Row2: Record "BN Other";
        RecRef: RecordRef;
        Lbl: Label 'a label text';
    begin
            RecRef.Open(Database::"BN R10");
            RecRef.Field(1).Value := 'ROW';
            RecRef.Insert();
            Error('fails on purpose');
    end;

    local procedure Put(RowKey: Code[30])
    var
        Row: Record "BN R10";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;
}

codeunit 50150 "BN T RecordRef"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
        Row: Record "BN R10";
        SessionId: Integer;
        T: Integer;
    begin
        T := Database::"BN R10";
        H.Clean(T, 'ROW');

        Row."Key" := 'GO';
        ClearLastError();
        if not H.Started(TryStart(SessionId, Row), SessionId) then
            exit;
        if H.Has(T, 'ROW') then
            Error('the row is there');
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BN R10")
    begin
        Session.StartSession(SessionId, Codeunit::"BN W10", CompanyName(), Row);
    end;
}

table 50111 "BN R11"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}

codeunit 50131 "BN W11"
{
    TableNo = "BN R11";

    trigger OnRun()
    var
        Row: Record "BN R11";
        Row2: Record "BN Other";
        RecRef: RecordRef;
        Lbl: Label 'a label text';
    begin
            IsolatedStorage.Set('BNKEY', 'value', DataScope::Company);
            Put('ROW');
            Error('fails on purpose');
    end;

    local procedure Put(RowKey: Code[30])
    var
        Row: Record "BN R11";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;
}

codeunit 50151 "BN T Isolated Storage"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
        Row: Record "BN R11";
        SessionId: Integer;
        T: Integer;
    begin
        T := Database::"BN R11";
        H.Clean(T, 'ROW');

        Row."Key" := 'GO';
        ClearLastError();
        if not H.Started(TryStart(SessionId, Row), SessionId) then
            exit;
        if H.Has(T, 'ROW') then
            Error('the row is there');
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BN R11")
    begin
        Session.StartSession(SessionId, Codeunit::"BN W11", CompanyName(), Row);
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
