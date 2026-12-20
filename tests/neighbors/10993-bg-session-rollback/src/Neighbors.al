// Neighbors of al-vm bgsession.rs `failed_session_served` (assumption failed-session-rolls-back, corpus PR 2399, al-runner issue
// 10993): a background session that fails with an Error. Each test is a codeunit of its own under RequiredTestIsolation =
// Disabled, so a refusal in one does not reach the others. The worker's Key names the scenario. The first four are the cells
// BR03 to BR06 of the corpus PR; every other one is a shape no cell measures and keeps main's refusal.

table 50100 "BN Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}

table 50102 "BN Row Two"
{
    DataClassification = SystemMetadata;
    fields { field(1; "Key"; Code[30]) { } }
    keys { key(PK; "Key") { Clustered = true; } }
}

// Starts no record: inserts and fails.
codeunit 50103 "BN Plain Failer"
{
    trigger OnRun()
    var
        Row: Record "BN Row";
    begin
        Row."Key" := 'N_NOREC-ROW';
        Row.Insert();
        Error('fails on purpose');
    end;
}

codeunit 50101 "BN Worker"
{
    TableNo = "BN Row";

    trigger OnRun()
    var
        Row: Record "BN Row";
        Row2: Record "BN Row Two";
        RecRef: RecordRef;
        Lbl: Label 'a label text';
    begin
        case Rec."Key" of
            'S_INS':
                begin
                    Put('S_INS-ROW');
                    Error('fails on purpose');
                end;
            'S_INSC':
                begin
                    Put('S_INSC-A');
                    Commit();
                    Put('S_INSC-B');
                    Error('fails on purpose');
                end;
            'S_MOD':
                begin
                    Row.Get('S_MOD-ROW');
                    Row.Value := 'SESSION';
                    Row.Modify();
                    Error('fails on purpose');
                end;
            'S_DEL':
                begin
                    Row.Get('S_DEL-ROW');
                    Row.Delete();
                    Error('fails on purpose');
                end;
            'N_TWOKINDS':
                begin
                    Put('N_TWOKINDS-ROW');
                    Row.Get('N_TWOKINDS-SEED');
                    Row.Value := 'SESSION';
                    Row.Modify();
                    Error('fails on purpose');
                end;
            'N_MODIFYALL':
                begin
                    Row.SetRange("Key", 'N_MODIFYALL-ROW');
                    Row.ModifyAll(Value, 'SESSION');
                    Error('fails on purpose');
                end;
            'N_TWOCOMMITS':
                begin
                    Put('N_TWOCOMMITS-A');
                    Commit();
                    Put('N_TWOCOMMITS-B');
                    Commit();
                    Put('N_TWOCOMMITS-C');
                    Error('fails on purpose');
                end;
            'N_PLATFORM':
                begin
                    Put('N_PLATFORM-ROW');
                    Row.Get('N_PLATFORM-NONE');
                end;
            'N_LABEL':
                begin
                    Put('N_LABEL-ROW');
                    Error(Lbl);
                end;
            'N_TWOTABLES':
                begin
                    Put('N_TWOTABLES-ROW');
                    Row2."Key" := 'N_TWOTABLES-ROW2';
                    Row2.Insert();
                    Error('fails on purpose');
                end;
            'N_RECREF':
                begin
                    RecRef.Open(Database::"BN Row");
                    RecRef.Field(1).Value := 'N_RECREF-ROW';
                    RecRef.Insert();
                    Error('fails on purpose');
                end;
            'N_ISOLATED':
                begin
                    IsolatedStorage.Set('BNKEY', 'value', DataScope::Company);
                    Put('N_ISOLATED-ROW');
                    Error('fails on purpose');
                end;
            'N_SEQUENCE':
                begin
                    NumberSequence.Insert('BN SEQ');
                    Put('N_SEQUENCE-ROW');
                    Error('fails on purpose');
                end;
            'N_NOERROR':
                Put('N_NOERROR-ROW');
        end;
    end;

    local procedure Put(RowKey: Code[30])
    var
        Row: Record "BN Row";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;
}

codeunit 50104 "BN Helper"
{
    procedure Clean(RowKey: Code[30])
    var
        Row: Record "BN Row";
    begin
        if Row.Get(RowKey) then
            Row.Delete();
        Commit();
    end;

    procedure Seed(RowKey: Code[30])
    var
        Row: Record "BN Row";
    begin
        if Row.Get(RowKey) then
            Row.Delete();
        Row."Key" := RowKey;
        Row.Value := 'STARTER';
        Row.Insert();
        Commit();
    end;

    procedure Has(RowKey: Code[30]): Boolean
    var
        Row: Record "BN Row";
    begin
        exit(Row.Get(RowKey));
    end;

    procedure ValueOf(RowKey: Code[30]): Text
    var
        Row: Record "BN Row";
    begin
        if not Row.Get(RowKey) then
            exit('<no row>');
        exit(Row.Value);
    end;

    // Starts the worker with the scenario key and waits for the session; the start must not raise.
    procedure Start(Scenario: Code[30])
    var
        Row: Record "BN Row";
    begin
        Row."Key" := Scenario;
        StartWith(Row, 0);
    end;

    procedure StartWithTimeout(Scenario: Code[30])
    var
        Row: Record "BN Row";
    begin
        Row."Key" := Scenario;
        StartWith(Row, 30000);
    end;

    procedure StartFiltered(Scenario: Code[30])
    var
        Row: Record "BN Row";
    begin
        Row."Key" := Scenario;
        Row.SetFilter(Value, '<>zzz');
        StartWith(Row, 0);
    end;

    procedure StartNoRecord()
    var
        SessionId: Integer;
    begin
        if not TryStartNoRecord(SessionId) then
            Error(GetLastErrorText());
        Wait(SessionId);
    end;

    local procedure StartWith(var Row: Record "BN Row"; Timeout: Integer)
    var
        SessionId: Integer;
    begin
        ClearLastError();
        if not TryStart(SessionId, Row, Timeout) then
            Error(GetLastErrorText());
        Wait(SessionId);
    end;

    local procedure Wait(SessionId: Integer)
    var
        Tries: Integer;
    begin
        while Session.IsSessionActive(SessionId) and (Tries < 300) do begin
            Sleep(100);
            Tries += 1;
        end;
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BN Row"; Timeout: Integer)
    begin
        if Timeout = 0 then
            Session.StartSession(SessionId, Codeunit::"BN Worker", CompanyName(), Row)
        else
            Session.StartSession(SessionId, Codeunit::"BN Worker", CompanyName(), Row, Timeout);
    end;

    [TryFunction]
    local procedure TryStartNoRecord(var SessionId: Integer)
    begin
        Session.StartSession(SessionId, Codeunit::"BN Plain Failer", CompanyName());
    end;
}

codeunit 50110 "BN T Insert"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
    begin
        H.Clean('S_INS-ROW'); H.Start('S_INS'); if H.Has('S_INS-ROW') then Error('the failed session''s row is there');
    end;
}

codeunit 50111 "BN T Commit Insert"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
    begin
        H.Clean('S_INSC-A'); H.Clean('S_INSC-B'); H.Start('S_INSC'); if not H.Has('S_INSC-A') then Error('the committed row is gone'); if H.Has('S_INSC-B') then Error('the open row is there');
    end;
}

codeunit 50112 "BN T Modify"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
    begin
        H.Seed('S_MOD-ROW'); H.Start('S_MOD'); if H.ValueOf('S_MOD-ROW') <> 'STARTER' then Error('the modify stayed');
    end;
}

codeunit 50113 "BN T Delete"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
    begin
        H.Seed('S_DEL-ROW'); H.Start('S_DEL'); if not H.Has('S_DEL-ROW') then Error('the delete stayed');
    end;
}

codeunit 50114 "BN T Two Kinds"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
    begin
        H.Clean('N_TWOKINDS-ROW'); H.Seed('N_TWOKINDS-SEED'); H.Start('N_TWOKINDS'); if H.Has('N_TWOKINDS-ROW') or (H.ValueOf('N_TWOKINDS-SEED') <> 'STARTER') then Error('a write stayed');
    end;
}

codeunit 50115 "BN T Modify All"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
    begin
        H.Seed('N_MODIFYALL-ROW'); H.Start('N_MODIFYALL'); if H.ValueOf('N_MODIFYALL-ROW') <> 'STARTER' then Error('the ModifyAll stayed');
    end;
}

codeunit 50116 "BN T Two Commits"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
    begin
        H.Clean('N_TWOCOMMITS-A'); H.Clean('N_TWOCOMMITS-B'); H.Clean('N_TWOCOMMITS-C'); H.Start('N_TWOCOMMITS'); if not (H.Has('N_TWOCOMMITS-A') and H.Has('N_TWOCOMMITS-B')) or H.Has('N_TWOCOMMITS-C') then Error('rows differ');
    end;
}

codeunit 50117 "BN T Platform Error"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
    begin
        H.Clean('N_PLATFORM-ROW'); H.Start('N_PLATFORM'); if H.Has('N_PLATFORM-ROW') then Error('the row is there');
    end;
}

codeunit 50118 "BN T Label Error"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
    begin
        H.Clean('N_LABEL-ROW'); H.Start('N_LABEL'); if H.Has('N_LABEL-ROW') then Error('the row is there');
    end;
}

codeunit 50119 "BN T Two Tables"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
    begin
        H.Clean('N_TWOTABLES-ROW'); H.Start('N_TWOTABLES'); if H.Has('N_TWOTABLES-ROW') then Error('the row is there');
    end;
}

codeunit 50120 "BN T RecordRef"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
    begin
        H.Clean('N_RECREF-ROW'); H.Start('N_RECREF'); if H.Has('N_RECREF-ROW') then Error('the row is there');
    end;
}

codeunit 50121 "BN T Isolated Storage"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
    begin
        H.Clean('N_ISOLATED-ROW'); H.Start('N_ISOLATED'); if H.Has('N_ISOLATED-ROW') then Error('the row is there');
    end;
}

codeunit 50122 "BN T Number Sequence"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
    begin
        H.Clean('N_SEQUENCE-ROW'); H.Start('N_SEQUENCE'); if H.Has('N_SEQUENCE-ROW') then Error('the row is there');
    end;
}

codeunit 50123 "BN T Timeout"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
    begin
        H.Clean('S_INS-ROW'); H.StartWithTimeout('S_INS'); if H.Has('S_INS-ROW') then Error('the failed session''s row is there');
    end;
}

codeunit 50124 "BN T Filtered Record"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
    begin
        H.Clean('S_INS-ROW'); H.StartFiltered('S_INS'); if H.Has('S_INS-ROW') then Error('the failed session''s row is there');
    end;
}

codeunit 50125 "BN T No Record"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
    begin
        H.Clean('N_NOREC-ROW'); H.StartNoRecord(); if H.Has('N_NOREC-ROW') then Error('the row is there');
    end;
}

codeunit 50126 "BN T No Error"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Case()
    var
        H: Codeunit "BN Helper";
    begin
        H.Clean('N_NOERROR-ROW'); H.Start('N_NOERROR'); if not H.Has('N_NOERROR-ROW') then Error('the row is gone');
    end;
}
