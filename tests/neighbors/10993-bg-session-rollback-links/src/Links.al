codeunit 64211 "BGR Link Worker"
{
    TableNo = "BGR Row";

    trigger OnRun()
    var
        Code: Code[30];
    begin
        Code := Rec."Key";
        case Code of
            'RINS':
                W_RINS(Code);
            'RINSC':
                W_RINSC(Code);
            'FINS':
                W_FINS(Code);
            'FINSC':
                W_FINSC(Code);
            'RMOD':
                W_RMOD(Code);
            'RMODC':
                W_RMODC(Code);
            'FMOD':
                W_FMOD(Code);
            'FMODC':
                W_FMODC(Code);
            'RDEL':
                W_RDEL(Code);
            'RDELC':
                W_RDELC(Code);
            'FDEL':
                W_FDEL(Code);
            'FDELC':
                W_FDELC(Code);
            'RMALL':
                W_RMALL(Code);
            'RMALLC':
                W_RMALLC(Code);
            'RDALL':
                W_RDALL(Code);
            'RDALLC':
                W_RDALLC(Code);
            'FDALL':
                W_FDALL(Code);
            'FDALLC':
                W_FDALLC(Code);
            'LRREN1':
                W_LRREN1(Code);
            'LRREN1C':
                W_LRREN1C(Code);
            'LFREN1':
                W_LFREN1(Code);
            'LFREN1C':
                W_LFREN1C(Code);
            'LRDEL1':
                W_LRDEL1(Code);
            'LRDEL1C':
                W_LRDEL1C(Code);
            'LFDEL1':
                W_LFDEL1(Code);
            'LFDEL1C':
                W_LFDEL1C(Code);
            'LRREN2':
                W_LRREN2(Code);
            'LRREN2C':
                W_LRREN2C(Code);
            'LFREN2':
                W_LFREN2(Code);
            'LFREN2C':
                W_LFREN2C(Code);
            'LRDEL2':
                W_LRDEL2(Code);
            'LRDEL2C':
                W_LRDEL2C(Code);
            'LFDEL2':
                W_LFDEL2(Code);
            'LFDEL2C':
                W_LFDEL2C(Code);
            'LRDALL1':
                W_LRDALL1(Code);
            'LRDALL1C':
                W_LRDALL1C(Code);
        end;
    end;

    local procedure W_RINS(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecLink: Record "Record Link";
    begin
        Row.Get(Scenario);
        RecLink.Init();
        RecLink."Record ID" := Row.RecordId();
        RecLink.URL1 := 'https://session.example/';
        RecLink.Description := 'session';
        RecLink.Company := CopyStr(CompanyName(), 1, MaxStrLen(RecLink.Company));
        RecLink.Insert();

        Error('bgr session fails on purpose');
    end;

    local procedure W_RINSC(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecLink: Record "Record Link";
    begin
        Row.Get(Scenario);
        RecLink.Init();
        RecLink."Record ID" := Row.RecordId();
        RecLink.URL1 := 'https://session.example/';
        RecLink.Description := 'session';
        RecLink.Company := CopyStr(CompanyName(), 1, MaxStrLen(RecLink.Company));
        RecLink.Insert();
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_FINS(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecRef: RecordRef;
    begin
        Row.Get(Scenario);
        RecRef.Open(Database::"Record Link");
        RecRef.Init();
        RecRef.Field(2).Value := Row.RecordId();
        RecRef.Field(3).Value := 'https://session.example/';
        RecRef.Field(7).Value := 'session';
        RecRef.Field(12).Value := CompanyName();
        RecRef.Insert();

        Error('bgr session fails on purpose');
    end;

    local procedure W_FINSC(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecRef: RecordRef;
    begin
        Row.Get(Scenario);
        RecRef.Open(Database::"Record Link");
        RecRef.Init();
        RecRef.Field(2).Value := Row.RecordId();
        RecRef.Field(3).Value := 'https://session.example/';
        RecRef.Field(7).Value := 'session';
        RecRef.Field(12).Value := CompanyName();
        RecRef.Insert();
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_RMOD(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecLink: Record "Record Link";
    begin
        Row.Get(Scenario);
        RecLink.SetRange("Record ID", Row.RecordId());
        RecLink.FindFirst();
        RecLink.Description := 'session';
        RecLink.Modify();

        Error('bgr session fails on purpose');
    end;

    local procedure W_RMODC(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecLink: Record "Record Link";
    begin
        Row.Get(Scenario);
        RecLink.SetRange("Record ID", Row.RecordId());
        RecLink.FindFirst();
        RecLink.Description := 'session';
        RecLink.Modify();
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_FMOD(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecRef: RecordRef;
    begin
        Row.Get(Scenario);
        RecRef.Open(Database::"Record Link");
        RecRef.Field(2).SetRange(Row.RecordId());
        RecRef.FindFirst();
        RecRef.Field(7).Value := 'session';
        RecRef.Modify();

        Error('bgr session fails on purpose');
    end;

    local procedure W_FMODC(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecRef: RecordRef;
    begin
        Row.Get(Scenario);
        RecRef.Open(Database::"Record Link");
        RecRef.Field(2).SetRange(Row.RecordId());
        RecRef.FindFirst();
        RecRef.Field(7).Value := 'session';
        RecRef.Modify();
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_RDEL(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecLink: Record "Record Link";
    begin
        Row.Get(Scenario);
        RecLink.SetRange("Record ID", Row.RecordId());
        RecLink.FindFirst();
        RecLink.Delete();

        Error('bgr session fails on purpose');
    end;

    local procedure W_RDELC(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecLink: Record "Record Link";
    begin
        Row.Get(Scenario);
        RecLink.SetRange("Record ID", Row.RecordId());
        RecLink.FindFirst();
        RecLink.Delete();
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_FDEL(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecRef: RecordRef;
    begin
        Row.Get(Scenario);
        RecRef.Open(Database::"Record Link");
        RecRef.Field(2).SetRange(Row.RecordId());
        RecRef.FindFirst();
        RecRef.Delete();

        Error('bgr session fails on purpose');
    end;

    local procedure W_FDELC(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecRef: RecordRef;
    begin
        Row.Get(Scenario);
        RecRef.Open(Database::"Record Link");
        RecRef.Field(2).SetRange(Row.RecordId());
        RecRef.FindFirst();
        RecRef.Delete();
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_RMALL(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecLink: Record "Record Link";
    begin
        Row.Get(Scenario);
        RecLink.SetRange("Record ID", Row.RecordId());
        RecLink.ModifyAll(Description, 'session');

        Error('bgr session fails on purpose');
    end;

    local procedure W_RMALLC(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecLink: Record "Record Link";
    begin
        Row.Get(Scenario);
        RecLink.SetRange("Record ID", Row.RecordId());
        RecLink.ModifyAll(Description, 'session');
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_RDALL(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecLink: Record "Record Link";
    begin
        Row.Get(Scenario);
        RecLink.SetRange("Record ID", Row.RecordId());
        RecLink.DeleteAll();

        Error('bgr session fails on purpose');
    end;

    local procedure W_RDALLC(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecLink: Record "Record Link";
    begin
        Row.Get(Scenario);
        RecLink.SetRange("Record ID", Row.RecordId());
        RecLink.DeleteAll();
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_FDALL(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecRef: RecordRef;
    begin
        Row.Get(Scenario);
        RecRef.Open(Database::"Record Link");
        RecRef.Field(2).SetRange(Row.RecordId());
        RecRef.DeleteAll();

        Error('bgr session fails on purpose');
    end;

    local procedure W_FDALLC(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecRef: RecordRef;
    begin
        Row.Get(Scenario);
        RecRef.Open(Database::"Record Link");
        RecRef.Field(2).SetRange(Row.RecordId());
        RecRef.DeleteAll();
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_LRREN1(Scenario: Code[30])
    var
        Row: Record "BGR Row";
    begin
        Row.Get(Scenario);
        Row.Rename(Scenario + '-N');

        Error('bgr session fails on purpose');
    end;

    local procedure W_LRREN1C(Scenario: Code[30])
    var
        Row: Record "BGR Row";
    begin
        Row.Get(Scenario);
        Row.Rename(Scenario + '-N');
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_LFREN1(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecRef: RecordRef;
    begin
        Row.Get(Scenario);
        RecRef.GetTable(Row);
        RecRef.Rename(Scenario + '-N');

        Error('bgr session fails on purpose');
    end;

    local procedure W_LFREN1C(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecRef: RecordRef;
    begin
        Row.Get(Scenario);
        RecRef.GetTable(Row);
        RecRef.Rename(Scenario + '-N');
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_LRDEL1(Scenario: Code[30])
    var
        Row: Record "BGR Row";
    begin
        Row.Get(Scenario);
        Row.Delete();

        Error('bgr session fails on purpose');
    end;

    local procedure W_LRDEL1C(Scenario: Code[30])
    var
        Row: Record "BGR Row";
    begin
        Row.Get(Scenario);
        Row.Delete();
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_LFDEL1(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecRef: RecordRef;
    begin
        Row.Get(Scenario);
        RecRef.GetTable(Row);
        RecRef.Delete();

        Error('bgr session fails on purpose');
    end;

    local procedure W_LFDEL1C(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecRef: RecordRef;
    begin
        Row.Get(Scenario);
        RecRef.GetTable(Row);
        RecRef.Delete();
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_LRREN2(Scenario: Code[30])
    var
        Row: Record "BGR Row";
    begin
        Row.Get(Scenario);
        Row.Rename(Scenario + '-N');

        Error('bgr session fails on purpose');
    end;

    local procedure W_LRREN2C(Scenario: Code[30])
    var
        Row: Record "BGR Row";
    begin
        Row.Get(Scenario);
        Row.Rename(Scenario + '-N');
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_LFREN2(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecRef: RecordRef;
    begin
        Row.Get(Scenario);
        RecRef.GetTable(Row);
        RecRef.Rename(Scenario + '-N');

        Error('bgr session fails on purpose');
    end;

    local procedure W_LFREN2C(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecRef: RecordRef;
    begin
        Row.Get(Scenario);
        RecRef.GetTable(Row);
        RecRef.Rename(Scenario + '-N');
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_LRDEL2(Scenario: Code[30])
    var
        Row: Record "BGR Row";
    begin
        Row.Get(Scenario);
        Row.Delete();

        Error('bgr session fails on purpose');
    end;

    local procedure W_LRDEL2C(Scenario: Code[30])
    var
        Row: Record "BGR Row";
    begin
        Row.Get(Scenario);
        Row.Delete();
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_LFDEL2(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecRef: RecordRef;
    begin
        Row.Get(Scenario);
        RecRef.GetTable(Row);
        RecRef.Delete();

        Error('bgr session fails on purpose');
    end;

    local procedure W_LFDEL2C(Scenario: Code[30])
    var
        Row: Record "BGR Row";
        RecRef: RecordRef;
    begin
        Row.Get(Scenario);
        RecRef.GetTable(Row);
        RecRef.Delete();
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_LRDALL1(Scenario: Code[30])
    var
        Row: Record "BGR Row";
    begin
        Row.SetRange("Key", Scenario);
        Row.DeleteAll();

        Error('bgr session fails on purpose');
    end;

    local procedure W_LRDALL1C(Scenario: Code[30])
    var
        Row: Record "BGR Row";
    begin
        Row.SetRange("Key", Scenario);
        Row.DeleteAll();
        Commit();
        Error('bgr session fails on purpose');
    end;
}

codeunit 64212 "BGR Link Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        HarnessRefused: Boolean;

    [Test]
    procedure Session_StartSession_RecordInsertIntoRecordLinkThenError_Links1()
    // CLAIM: (Cell RINS) In the session: record insert into record link, then Error; on BC 28.5 the starter then reads: rows = 1, links = 1, notes = starter;, renamed = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('RINS');
        Seed('RINS', 1);
        if StartAndWait('RINS', Observer) then begin
            Observer.Observe('rows', Format(Rows('RINS')));
            Observer.Observe('links', Format(Links('RINS')));
            Observer.Observe('notes', Format(Notes('RINS')));
            Observer.Observe('renamed', Format(Renamed('RINS')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '1');
        Observer.Expect('notes', 'starter;');
        Observer.Expect('renamed', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordInsertIntoRecordLinkThenCommitThenError_Links2()
    // CLAIM: (Cell RINSC) In the session: record insert into record link then commit, then Error; on BC 28.5 the starter then reads: rows = 1, links = 2, notes = starter;session;, renamed = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('RINSC');
        Seed('RINSC', 1);
        if StartAndWait('RINSC', Observer) then begin
            Observer.Observe('rows', Format(Rows('RINSC')));
            Observer.Observe('links', Format(Links('RINSC')));
            Observer.Observe('notes', Format(Notes('RINSC')));
            Observer.Observe('renamed', Format(Renamed('RINSC')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '2');
        Observer.Expect('notes', 'starter;session;');
        Observer.Expect('renamed', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefInsertIntoRecordLinkThenError_Links1()
    // CLAIM: (Cell FINS) In the session: record ref insert into record link, then Error; on BC 28.5 the starter then reads: rows = 1, links = 1, notes = starter;, renamed = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('FINS');
        Seed('FINS', 1);
        if StartAndWait('FINS', Observer) then begin
            Observer.Observe('rows', Format(Rows('FINS')));
            Observer.Observe('links', Format(Links('FINS')));
            Observer.Observe('notes', Format(Notes('FINS')));
            Observer.Observe('renamed', Format(Renamed('FINS')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '1');
        Observer.Expect('notes', 'starter;');
        Observer.Expect('renamed', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefInsertIntoRecordLinkThenCommitThenError_Links2()
    // CLAIM: (Cell FINSC) In the session: record ref insert into record link then commit, then Error; on BC 28.5 the starter then reads: rows = 1, links = 2, notes = starter;session;, renamed = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('FINSC');
        Seed('FINSC', 1);
        if StartAndWait('FINSC', Observer) then begin
            Observer.Observe('rows', Format(Rows('FINSC')));
            Observer.Observe('links', Format(Links('FINSC')));
            Observer.Observe('notes', Format(Notes('FINSC')));
            Observer.Observe('renamed', Format(Renamed('FINSC')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '2');
        Observer.Expect('notes', 'starter;session;');
        Observer.Expect('renamed', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordModifyOfRecordLinkThenError_Links1()
    // CLAIM: (Cell RMOD) In the session: record modify of record link, then Error; on BC 28.5 the starter then reads: rows = 1, links = 1, notes = starter;, renamed = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('RMOD');
        Seed('RMOD', 1);
        if StartAndWait('RMOD', Observer) then begin
            Observer.Observe('rows', Format(Rows('RMOD')));
            Observer.Observe('links', Format(Links('RMOD')));
            Observer.Observe('notes', Format(Notes('RMOD')));
            Observer.Observe('renamed', Format(Renamed('RMOD')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '1');
        Observer.Expect('notes', 'starter;');
        Observer.Expect('renamed', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordModifyOfRecordLinkThenCommitThenError_Links1()
    // CLAIM: (Cell RMODC) In the session: record modify of record link then commit, then Error; on BC 28.5 the starter then reads: rows = 1, links = 1, notes = session;, renamed = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('RMODC');
        Seed('RMODC', 1);
        if StartAndWait('RMODC', Observer) then begin
            Observer.Observe('rows', Format(Rows('RMODC')));
            Observer.Observe('links', Format(Links('RMODC')));
            Observer.Observe('notes', Format(Notes('RMODC')));
            Observer.Observe('renamed', Format(Renamed('RMODC')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '1');
        Observer.Expect('notes', 'session;');
        Observer.Expect('renamed', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefModifyOfRecordLinkThenError_Links1()
    // CLAIM: (Cell FMOD) In the session: record ref modify of record link, then Error; on BC 28.5 the starter then reads: rows = 1, links = 1, notes = starter;, renamed = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('FMOD');
        Seed('FMOD', 1);
        if StartAndWait('FMOD', Observer) then begin
            Observer.Observe('rows', Format(Rows('FMOD')));
            Observer.Observe('links', Format(Links('FMOD')));
            Observer.Observe('notes', Format(Notes('FMOD')));
            Observer.Observe('renamed', Format(Renamed('FMOD')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '1');
        Observer.Expect('notes', 'starter;');
        Observer.Expect('renamed', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefModifyOfRecordLinkThenCommitThenError_Links1()
    // CLAIM: (Cell FMODC) In the session: record ref modify of record link then commit, then Error; on BC 28.5 the starter then reads: rows = 1, links = 1, notes = session;, renamed = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('FMODC');
        Seed('FMODC', 1);
        if StartAndWait('FMODC', Observer) then begin
            Observer.Observe('rows', Format(Rows('FMODC')));
            Observer.Observe('links', Format(Links('FMODC')));
            Observer.Observe('notes', Format(Notes('FMODC')));
            Observer.Observe('renamed', Format(Renamed('FMODC')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '1');
        Observer.Expect('notes', 'session;');
        Observer.Expect('renamed', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordDeleteOfRecordLinkThenError_Links1()
    // CLAIM: (Cell RDEL) In the session: record delete of record link, then Error; on BC 28.5 the starter then reads: rows = 1, links = 1, notes = starter;, renamed = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('RDEL');
        Seed('RDEL', 1);
        if StartAndWait('RDEL', Observer) then begin
            Observer.Observe('rows', Format(Rows('RDEL')));
            Observer.Observe('links', Format(Links('RDEL')));
            Observer.Observe('notes', Format(Notes('RDEL')));
            Observer.Observe('renamed', Format(Renamed('RDEL')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '1');
        Observer.Expect('notes', 'starter;');
        Observer.Expect('renamed', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordDeleteOfRecordLinkThenCommitThenError_Links0()
    // CLAIM: (Cell RDELC) In the session: record delete of record link then commit, then Error; on BC 28.5 the starter then reads: rows = 1, links = 0, notes = , renamed = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('RDELC');
        Seed('RDELC', 1);
        if StartAndWait('RDELC', Observer) then begin
            Observer.Observe('rows', Format(Rows('RDELC')));
            Observer.Observe('links', Format(Links('RDELC')));
            Observer.Observe('notes', Format(Notes('RDELC')));
            Observer.Observe('renamed', Format(Renamed('RDELC')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '0');
        Observer.Expect('notes', '');
        Observer.Expect('renamed', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefDeleteOfRecordLinkThenError_Links1()
    // CLAIM: (Cell FDEL) In the session: record ref delete of record link, then Error; on BC 28.5 the starter then reads: rows = 1, links = 1, notes = starter;, renamed = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('FDEL');
        Seed('FDEL', 1);
        if StartAndWait('FDEL', Observer) then begin
            Observer.Observe('rows', Format(Rows('FDEL')));
            Observer.Observe('links', Format(Links('FDEL')));
            Observer.Observe('notes', Format(Notes('FDEL')));
            Observer.Observe('renamed', Format(Renamed('FDEL')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '1');
        Observer.Expect('notes', 'starter;');
        Observer.Expect('renamed', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefDeleteOfRecordLinkThenCommitThenError_Links0()
    // CLAIM: (Cell FDELC) In the session: record ref delete of record link then commit, then Error; on BC 28.5 the starter then reads: rows = 1, links = 0, notes = , renamed = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('FDELC');
        Seed('FDELC', 1);
        if StartAndWait('FDELC', Observer) then begin
            Observer.Observe('rows', Format(Rows('FDELC')));
            Observer.Observe('links', Format(Links('FDELC')));
            Observer.Observe('notes', Format(Notes('FDELC')));
            Observer.Observe('renamed', Format(Renamed('FDELC')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '0');
        Observer.Expect('notes', '');
        Observer.Expect('renamed', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordModifyAllOfRecordLinkThenError_Links1()
    // CLAIM: (Cell RMALL) In the session: record modify all of record link, then Error; on BC 28.5 the starter then reads: rows = 1, links = 1, notes = starter;, renamed = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('RMALL');
        Seed('RMALL', 1);
        if StartAndWait('RMALL', Observer) then begin
            Observer.Observe('rows', Format(Rows('RMALL')));
            Observer.Observe('links', Format(Links('RMALL')));
            Observer.Observe('notes', Format(Notes('RMALL')));
            Observer.Observe('renamed', Format(Renamed('RMALL')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '1');
        Observer.Expect('notes', 'starter;');
        Observer.Expect('renamed', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordModifyAllOfRecordLinkThenCommitThenError_Links1()
    // CLAIM: (Cell RMALLC) In the session: record modify all of record link then commit, then Error; on BC 28.5 the starter then reads: rows = 1, links = 1, notes = session;, renamed = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('RMALLC');
        Seed('RMALLC', 1);
        if StartAndWait('RMALLC', Observer) then begin
            Observer.Observe('rows', Format(Rows('RMALLC')));
            Observer.Observe('links', Format(Links('RMALLC')));
            Observer.Observe('notes', Format(Notes('RMALLC')));
            Observer.Observe('renamed', Format(Renamed('RMALLC')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '1');
        Observer.Expect('notes', 'session;');
        Observer.Expect('renamed', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordDeleteAllOfRecordLinkThenError_Links1()
    // CLAIM: (Cell RDALL) In the session: record delete all of record link, then Error; on BC 28.5 the starter then reads: rows = 1, links = 1, notes = starter;, renamed = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('RDALL');
        Seed('RDALL', 1);
        if StartAndWait('RDALL', Observer) then begin
            Observer.Observe('rows', Format(Rows('RDALL')));
            Observer.Observe('links', Format(Links('RDALL')));
            Observer.Observe('notes', Format(Notes('RDALL')));
            Observer.Observe('renamed', Format(Renamed('RDALL')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '1');
        Observer.Expect('notes', 'starter;');
        Observer.Expect('renamed', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordDeleteAllOfRecordLinkThenCommitThenError_Links0()
    // CLAIM: (Cell RDALLC) In the session: record delete all of record link then commit, then Error; on BC 28.5 the starter then reads: rows = 1, links = 0, notes = , renamed = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('RDALLC');
        Seed('RDALLC', 1);
        if StartAndWait('RDALLC', Observer) then begin
            Observer.Observe('rows', Format(Rows('RDALLC')));
            Observer.Observe('links', Format(Links('RDALLC')));
            Observer.Observe('notes', Format(Notes('RDALLC')));
            Observer.Observe('renamed', Format(Renamed('RDALLC')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '0');
        Observer.Expect('notes', '');
        Observer.Expect('renamed', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefDeleteAllOfRecordLinkThenError_Links1()
    // CLAIM: (Cell FDALL) In the session: record ref delete all of record link, then Error; on BC 28.5 the starter then reads: rows = 1, links = 1, notes = starter;, renamed = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('FDALL');
        Seed('FDALL', 1);
        if StartAndWait('FDALL', Observer) then begin
            Observer.Observe('rows', Format(Rows('FDALL')));
            Observer.Observe('links', Format(Links('FDALL')));
            Observer.Observe('notes', Format(Notes('FDALL')));
            Observer.Observe('renamed', Format(Renamed('FDALL')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '1');
        Observer.Expect('notes', 'starter;');
        Observer.Expect('renamed', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefDeleteAllOfRecordLinkThenCommitThenError_Links0()
    // CLAIM: (Cell FDALLC) In the session: record ref delete all of record link then commit, then Error; on BC 28.5 the starter then reads: rows = 1, links = 0, notes = , renamed = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('FDALLC');
        Seed('FDALLC', 1);
        if StartAndWait('FDALLC', Observer) then begin
            Observer.Observe('rows', Format(Rows('FDALLC')));
            Observer.Observe('links', Format(Links('FDALLC')));
            Observer.Observe('notes', Format(Notes('FDALLC')));
            Observer.Observe('renamed', Format(Renamed('FDALLC')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '0');
        Observer.Expect('notes', '');
        Observer.Expect('renamed', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RenameOfARowWithOneLinkThenError_Links1NewLinks0()
    // CLAIM: (Cell LRREN1) In the session: rename of a row with one link, then Error; on BC 28.5 the starter then reads: rows = 1, links = 1, notes = starter;, new_rows = 0, new_links = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('LRREN1');
        Seed('LRREN1', 1);
        if StartAndWait('LRREN1', Observer) then begin
            Observer.Observe('rows', Format(Rows('LRREN1')));
            Observer.Observe('links', Format(Links('LRREN1')));
            Observer.Observe('notes', Format(Notes('LRREN1')));
            Observer.Observe('new_rows', Format(Rows('LRREN1-N')));
            Observer.Observe('new_links', Format(Links('LRREN1-N')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '1');
        Observer.Expect('notes', 'starter;');
        Observer.Expect('new_rows', '0');
        Observer.Expect('new_links', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RenameOfARowWithOneLinkThenCommitThenError_Links0NewLinks1()
    // CLAIM: (Cell LRREN1C) In the session: rename of a row with one link then commit, then Error; on BC 28.5 the starter then reads: rows = 0, links = 0, notes = , new_rows = 1, new_links = 1.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('LRREN1C');
        Seed('LRREN1C', 1);
        if StartAndWait('LRREN1C', Observer) then begin
            Observer.Observe('rows', Format(Rows('LRREN1C')));
            Observer.Observe('links', Format(Links('LRREN1C')));
            Observer.Observe('notes', Format(Notes('LRREN1C')));
            Observer.Observe('new_rows', Format(Rows('LRREN1C-N')));
            Observer.Observe('new_links', Format(Links('LRREN1C-N')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '0');
        Observer.Expect('links', '0');
        Observer.Expect('notes', '');
        Observer.Expect('new_rows', '1');
        Observer.Expect('new_links', '1');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefRenameOfARowWithOneLinkThenError_Links1NewLinks0()
    // CLAIM: (Cell LFREN1) In the session: record ref rename of a row with one link, then Error; on BC 28.5 the starter then reads: rows = 1, links = 1, notes = starter;, new_rows = 0, new_links = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('LFREN1');
        Seed('LFREN1', 1);
        if StartAndWait('LFREN1', Observer) then begin
            Observer.Observe('rows', Format(Rows('LFREN1')));
            Observer.Observe('links', Format(Links('LFREN1')));
            Observer.Observe('notes', Format(Notes('LFREN1')));
            Observer.Observe('new_rows', Format(Rows('LFREN1-N')));
            Observer.Observe('new_links', Format(Links('LFREN1-N')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '1');
        Observer.Expect('notes', 'starter;');
        Observer.Expect('new_rows', '0');
        Observer.Expect('new_links', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefRenameOfARowWithOneLinkThenCommitThenError_Links0NewLinks1()
    // CLAIM: (Cell LFREN1C) In the session: record ref rename of a row with one link then commit, then Error; on BC 28.5 the starter then reads: rows = 0, links = 0, notes = , new_rows = 1, new_links = 1.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('LFREN1C');
        Seed('LFREN1C', 1);
        if StartAndWait('LFREN1C', Observer) then begin
            Observer.Observe('rows', Format(Rows('LFREN1C')));
            Observer.Observe('links', Format(Links('LFREN1C')));
            Observer.Observe('notes', Format(Notes('LFREN1C')));
            Observer.Observe('new_rows', Format(Rows('LFREN1C-N')));
            Observer.Observe('new_links', Format(Links('LFREN1C-N')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '0');
        Observer.Expect('links', '0');
        Observer.Expect('notes', '');
        Observer.Expect('new_rows', '1');
        Observer.Expect('new_links', '1');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_DeleteOfARowWithOneLinkThenError_Links1NewLinks0()
    // CLAIM: (Cell LRDEL1) In the session: delete of a row with one link, then Error; on BC 28.5 the starter then reads: rows = 1, links = 1, notes = starter;, new_rows = 0, new_links = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('LRDEL1');
        Seed('LRDEL1', 1);
        if StartAndWait('LRDEL1', Observer) then begin
            Observer.Observe('rows', Format(Rows('LRDEL1')));
            Observer.Observe('links', Format(Links('LRDEL1')));
            Observer.Observe('notes', Format(Notes('LRDEL1')));
            Observer.Observe('new_rows', Format(Rows('LRDEL1-N')));
            Observer.Observe('new_links', Format(Links('LRDEL1-N')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '1');
        Observer.Expect('notes', 'starter;');
        Observer.Expect('new_rows', '0');
        Observer.Expect('new_links', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_DeleteOfARowWithOneLinkThenCommitThenError_Links1NewLinks0()
    // CLAIM: (Cell LRDEL1C) In the session: delete of a row with one link then commit, then Error; on BC 28.5 the starter then reads: rows = 0, links = 1, notes = starter;, new_rows = 0, new_links = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('LRDEL1C');
        Seed('LRDEL1C', 1);
        if StartAndWait('LRDEL1C', Observer) then begin
            Observer.Observe('rows', Format(Rows('LRDEL1C')));
            Observer.Observe('links', Format(Links('LRDEL1C')));
            Observer.Observe('notes', Format(Notes('LRDEL1C')));
            Observer.Observe('new_rows', Format(Rows('LRDEL1C-N')));
            Observer.Observe('new_links', Format(Links('LRDEL1C-N')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '0');
        Observer.Expect('links', '1');
        Observer.Expect('notes', 'starter;');
        Observer.Expect('new_rows', '0');
        Observer.Expect('new_links', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefDeleteOfARowWithOneLinkThenError_Links1NewLinks0()
    // CLAIM: (Cell LFDEL1) In the session: record ref delete of a row with one link, then Error; on BC 28.5 the starter then reads: rows = 1, links = 1, notes = starter;, new_rows = 0, new_links = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('LFDEL1');
        Seed('LFDEL1', 1);
        if StartAndWait('LFDEL1', Observer) then begin
            Observer.Observe('rows', Format(Rows('LFDEL1')));
            Observer.Observe('links', Format(Links('LFDEL1')));
            Observer.Observe('notes', Format(Notes('LFDEL1')));
            Observer.Observe('new_rows', Format(Rows('LFDEL1-N')));
            Observer.Observe('new_links', Format(Links('LFDEL1-N')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '1');
        Observer.Expect('notes', 'starter;');
        Observer.Expect('new_rows', '0');
        Observer.Expect('new_links', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefDeleteOfARowWithOneLinkThenCommitThenError_Links1NewLinks0()
    // CLAIM: (Cell LFDEL1C) In the session: record ref delete of a row with one link then commit, then Error; on BC 28.5 the starter then reads: rows = 0, links = 1, notes = starter;, new_rows = 0, new_links = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('LFDEL1C');
        Seed('LFDEL1C', 1);
        if StartAndWait('LFDEL1C', Observer) then begin
            Observer.Observe('rows', Format(Rows('LFDEL1C')));
            Observer.Observe('links', Format(Links('LFDEL1C')));
            Observer.Observe('notes', Format(Notes('LFDEL1C')));
            Observer.Observe('new_rows', Format(Rows('LFDEL1C-N')));
            Observer.Observe('new_links', Format(Links('LFDEL1C-N')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '0');
        Observer.Expect('links', '1');
        Observer.Expect('notes', 'starter;');
        Observer.Expect('new_rows', '0');
        Observer.Expect('new_links', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RenameOfARowWithTwoLinksThenError_Links2NewLinks0()
    // CLAIM: (Cell LRREN2) In the session: rename of a row with two links, then Error; on BC 28.5 the starter then reads: rows = 1, links = 2, notes = starter;starter;, new_rows = 0, new_links = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('LRREN2');
        Seed('LRREN2', 2);
        if StartAndWait('LRREN2', Observer) then begin
            Observer.Observe('rows', Format(Rows('LRREN2')));
            Observer.Observe('links', Format(Links('LRREN2')));
            Observer.Observe('notes', Format(Notes('LRREN2')));
            Observer.Observe('new_rows', Format(Rows('LRREN2-N')));
            Observer.Observe('new_links', Format(Links('LRREN2-N')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '2');
        Observer.Expect('notes', 'starter;starter;');
        Observer.Expect('new_rows', '0');
        Observer.Expect('new_links', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RenameOfARowWithTwoLinksThenCommitThenError_Links0NewLinks2()
    // CLAIM: (Cell LRREN2C) In the session: rename of a row with two links then commit, then Error; on BC 28.5 the starter then reads: rows = 0, links = 0, notes = , new_rows = 1, new_links = 2.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('LRREN2C');
        Seed('LRREN2C', 2);
        if StartAndWait('LRREN2C', Observer) then begin
            Observer.Observe('rows', Format(Rows('LRREN2C')));
            Observer.Observe('links', Format(Links('LRREN2C')));
            Observer.Observe('notes', Format(Notes('LRREN2C')));
            Observer.Observe('new_rows', Format(Rows('LRREN2C-N')));
            Observer.Observe('new_links', Format(Links('LRREN2C-N')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '0');
        Observer.Expect('links', '0');
        Observer.Expect('notes', '');
        Observer.Expect('new_rows', '1');
        Observer.Expect('new_links', '2');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefRenameOfARowWithTwoLinksThenError_Links2NewLinks0()
    // CLAIM: (Cell LFREN2) In the session: record ref rename of a row with two links, then Error; on BC 28.5 the starter then reads: rows = 1, links = 2, notes = starter;starter;, new_rows = 0, new_links = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('LFREN2');
        Seed('LFREN2', 2);
        if StartAndWait('LFREN2', Observer) then begin
            Observer.Observe('rows', Format(Rows('LFREN2')));
            Observer.Observe('links', Format(Links('LFREN2')));
            Observer.Observe('notes', Format(Notes('LFREN2')));
            Observer.Observe('new_rows', Format(Rows('LFREN2-N')));
            Observer.Observe('new_links', Format(Links('LFREN2-N')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '2');
        Observer.Expect('notes', 'starter;starter;');
        Observer.Expect('new_rows', '0');
        Observer.Expect('new_links', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefRenameOfARowWithTwoLinksThenCommitThenError_Links0NewLinks2()
    // CLAIM: (Cell LFREN2C) In the session: record ref rename of a row with two links then commit, then Error; on BC 28.5 the starter then reads: rows = 0, links = 0, notes = , new_rows = 1, new_links = 2.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('LFREN2C');
        Seed('LFREN2C', 2);
        if StartAndWait('LFREN2C', Observer) then begin
            Observer.Observe('rows', Format(Rows('LFREN2C')));
            Observer.Observe('links', Format(Links('LFREN2C')));
            Observer.Observe('notes', Format(Notes('LFREN2C')));
            Observer.Observe('new_rows', Format(Rows('LFREN2C-N')));
            Observer.Observe('new_links', Format(Links('LFREN2C-N')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '0');
        Observer.Expect('links', '0');
        Observer.Expect('notes', '');
        Observer.Expect('new_rows', '1');
        Observer.Expect('new_links', '2');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_DeleteOfARowWithTwoLinksThenError_Links2NewLinks0()
    // CLAIM: (Cell LRDEL2) In the session: delete of a row with two links, then Error; on BC 28.5 the starter then reads: rows = 1, links = 2, notes = starter;starter;, new_rows = 0, new_links = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('LRDEL2');
        Seed('LRDEL2', 2);
        if StartAndWait('LRDEL2', Observer) then begin
            Observer.Observe('rows', Format(Rows('LRDEL2')));
            Observer.Observe('links', Format(Links('LRDEL2')));
            Observer.Observe('notes', Format(Notes('LRDEL2')));
            Observer.Observe('new_rows', Format(Rows('LRDEL2-N')));
            Observer.Observe('new_links', Format(Links('LRDEL2-N')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '2');
        Observer.Expect('notes', 'starter;starter;');
        Observer.Expect('new_rows', '0');
        Observer.Expect('new_links', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_DeleteOfARowWithTwoLinksThenCommitThenError_Links2NewLinks0()
    // CLAIM: (Cell LRDEL2C) In the session: delete of a row with two links then commit, then Error; on BC 28.5 the starter then reads: rows = 0, links = 2, notes = starter;starter;, new_rows = 0, new_links = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('LRDEL2C');
        Seed('LRDEL2C', 2);
        if StartAndWait('LRDEL2C', Observer) then begin
            Observer.Observe('rows', Format(Rows('LRDEL2C')));
            Observer.Observe('links', Format(Links('LRDEL2C')));
            Observer.Observe('notes', Format(Notes('LRDEL2C')));
            Observer.Observe('new_rows', Format(Rows('LRDEL2C-N')));
            Observer.Observe('new_links', Format(Links('LRDEL2C-N')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '0');
        Observer.Expect('links', '2');
        Observer.Expect('notes', 'starter;starter;');
        Observer.Expect('new_rows', '0');
        Observer.Expect('new_links', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefDeleteOfARowWithTwoLinksThenError_Links2NewLinks0()
    // CLAIM: (Cell LFDEL2) In the session: record ref delete of a row with two links, then Error; on BC 28.5 the starter then reads: rows = 1, links = 2, notes = starter;starter;, new_rows = 0, new_links = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('LFDEL2');
        Seed('LFDEL2', 2);
        if StartAndWait('LFDEL2', Observer) then begin
            Observer.Observe('rows', Format(Rows('LFDEL2')));
            Observer.Observe('links', Format(Links('LFDEL2')));
            Observer.Observe('notes', Format(Notes('LFDEL2')));
            Observer.Observe('new_rows', Format(Rows('LFDEL2-N')));
            Observer.Observe('new_links', Format(Links('LFDEL2-N')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '2');
        Observer.Expect('notes', 'starter;starter;');
        Observer.Expect('new_rows', '0');
        Observer.Expect('new_links', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefDeleteOfARowWithTwoLinksThenCommitThenError_Links2NewLinks0()
    // CLAIM: (Cell LFDEL2C) In the session: record ref delete of a row with two links then commit, then Error; on BC 28.5 the starter then reads: rows = 0, links = 2, notes = starter;starter;, new_rows = 0, new_links = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('LFDEL2C');
        Seed('LFDEL2C', 2);
        if StartAndWait('LFDEL2C', Observer) then begin
            Observer.Observe('rows', Format(Rows('LFDEL2C')));
            Observer.Observe('links', Format(Links('LFDEL2C')));
            Observer.Observe('notes', Format(Notes('LFDEL2C')));
            Observer.Observe('new_rows', Format(Rows('LFDEL2C-N')));
            Observer.Observe('new_links', Format(Links('LFDEL2C-N')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '0');
        Observer.Expect('links', '2');
        Observer.Expect('notes', 'starter;starter;');
        Observer.Expect('new_rows', '0');
        Observer.Expect('new_links', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_DeleteAllOfARowWithOneLinkThenError_Links1NewLinks0()
    // CLAIM: (Cell LRDALL1) In the session: delete all of a row with one link, then Error; on BC 28.5 the starter then reads: rows = 1, links = 1, notes = starter;, new_rows = 0, new_links = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('LRDALL1');
        Seed('LRDALL1', 1);
        if StartAndWait('LRDALL1', Observer) then begin
            Observer.Observe('rows', Format(Rows('LRDALL1')));
            Observer.Observe('links', Format(Links('LRDALL1')));
            Observer.Observe('notes', Format(Notes('LRDALL1')));
            Observer.Observe('new_rows', Format(Rows('LRDALL1-N')));
            Observer.Observe('new_links', Format(Links('LRDALL1-N')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '1');
        Observer.Expect('links', '1');
        Observer.Expect('notes', 'starter;');
        Observer.Expect('new_rows', '0');
        Observer.Expect('new_links', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_DeleteAllOfARowWithOneLinkThenCommitThenError_Links1NewLinks0()
    // CLAIM: (Cell LRDALL1C) In the session: delete all of a row with one link then commit, then Error; on BC 28.5 the starter then reads: rows = 0, links = 1, notes = starter;, new_rows = 0, new_links = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('LRDALL1C');
        Seed('LRDALL1C', 1);
        if StartAndWait('LRDALL1C', Observer) then begin
            Observer.Observe('rows', Format(Rows('LRDALL1C')));
            Observer.Observe('links', Format(Links('LRDALL1C')));
            Observer.Observe('notes', Format(Notes('LRDALL1C')));
            Observer.Observe('new_rows', Format(Rows('LRDALL1C-N')));
            Observer.Observe('new_links', Format(Links('LRDALL1C-N')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('rows', '0');
        Observer.Expect('links', '1');
        Observer.Expect('notes', 'starter;');
        Observer.Expect('new_rows', '0');
        Observer.Expect('new_links', '0');
        Observer.Verify();
    end;

    local procedure Reset(RowKey: Code[30])
    var
        Row: Record "BGR Row";
        RecLink: Record "Record Link";
        K: Code[30];
        i: Integer;
    begin
        for i := 1 to 2 do begin
            if i = 1 then
                K := RowKey
            else
                K := RowKey + '-N';
            Row."Key" := K;
            RecLink.SetRange("Record ID", Row.RecordId());
            RecLink.DeleteAll();
            if Row.Get(K) then
                Row.Delete();
        end;
        Commit();
    end;

    local procedure Seed(RowKey: Code[30]; LinkCount: Integer)
    var
        Row: Record "BGR Row";
        i: Integer;
    begin
        Row."Key" := RowKey;
        Row.Value := 'STARTER';
        Row.Insert();
        for i := 1 to LinkCount do
            Row.AddLink('https://starter.example/' + RowKey, 'starter');
        Commit();
    end;

    local procedure Rows(RowKey: Code[30]): Integer
    var
        Row: Record "BGR Row";
    begin
        Row.SetRange("Key", RowKey);
        exit(Row.Count());
    end;

    local procedure Links(RowKey: Code[30]): Integer
    var
        Row: Record "BGR Row";
        RecLink: Record "Record Link";
    begin
        Row."Key" := RowKey;
        RecLink.SetRange("Record ID", Row.RecordId());
        exit(RecLink.Count());
    end;

    local procedure Notes(RowKey: Code[30]) Result: Text
    var
        Row: Record "BGR Row";
        RecLink: Record "Record Link";
    begin
        Row."Key" := RowKey;
        RecLink.SetRange("Record ID", Row.RecordId());
        if RecLink.FindSet() then
            repeat
                Result += RecLink.Description + ';';
            until RecLink.Next() = 0;
    end;

    local procedure Renamed(RowKey: Code[30]): Integer
    var
        Row: Record "BGR Row";
        RecLink: Record "Record Link";
    begin
        Row."Key" := RowKey;
        RecLink.SetRange("Record ID", Row.RecordId());
        RecLink.SetFilter("Link ID", '>=1000000');
        exit(RecLink.Count());
    end;

    local procedure StartAndWait(Scenario: Code[30]; var Observer: Codeunit "Probe Observer"): Boolean
    var
        Row: Record "BGR Row";
        SessionId: Integer;
        Started: Boolean;
        Tries: Integer;
    begin
        Row."Key" := Scenario;
        ClearLastError();
        Started := TryStart(SessionId, Row);
        Observer.Observe('start_ok', Format(Started));
        Observer.ObserveError('start');
        if not Started then begin
            HarnessRefused := GetLastErrorCode() = 'TestStartSessionNotAllowed';
            exit(false);
        end;
        while Session.IsSessionActive(SessionId) and (Tries < 300) do begin
            Sleep(100);
            Tries += 1;
        end;
        Observer.Observe('session_ended', Format(not Session.IsSessionActive(SessionId)));
        exit(true);
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BGR Row")
    begin
        Session.StartSession(SessionId, Codeunit::"BGR Link Worker", CompanyName(), Row);
    end;

    // RQ_D03 (codeunits/run-onrun/RqIsolationModes.al), BC 28+: the session starts and ends within the wait.
    local procedure ExpectStartedAndEnded(var Observer: Codeunit "Probe Observer")
    begin
        Observer.Expect('start_ok', 'Yes');
        Observer.Expect('start|text', '');
        Observer.Expect('start|code', '');
        Observer.Expect('session_ended', 'Yes');
    end;

    // RQ_D03's #else branch, BC 27 under 130450: StartSession is refused.
    local procedure ExpectRefused(var Observer: Codeunit "Probe Observer")
    begin
        Observer.Expect('start_ok', 'No');
        Observer.Expect('start|text', 'Sessions can only be started in tests that are run by a TestRunner that has TestIsolation set to Disabled.');
        Observer.Expect('start|code', 'TestStartSessionNotAllowed');
    end;
}
