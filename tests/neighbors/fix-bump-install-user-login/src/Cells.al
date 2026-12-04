table 52960 "UL Log"
{
    fields
    {
        field(1; K; Text[100]) { }
        field(2; V; Text[250]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

codeunit 52961 "UL Reader"
{
    // 'row' / 'no row' for table No in company Company (blank = the current company), or the error text.
    procedure Read(No: Integer; Company: Text): Text
    var
        Found: Boolean;
    begin
        ClearLastError();
        if not TryRead(No, Company, Found) then
            exit('error: ' + GetLastErrorText());
        if Found then
            exit('row');
        exit('no row');
    end;

    [TryFunction]
    local procedure TryRead(No: Integer; Company: Text; var Found: Boolean)
    var
        RecRef: RecordRef;
    begin
        RecRef.Open(No);
        if Company <> '' then
            RecRef.ChangeCompany(Company);
        Found := not RecRef.IsEmpty();
    end;

    procedure Log(K: Text; V: Text)
    var
        L: Record "UL Log";
    begin
        L.K := CopyStr(K, 1, MaxStrLen(L.K));
        L.V := CopyStr(V, 1, MaxStrLen(L.V));
        if L.Insert() then;
    end;
}

codeunit 52962 "UL Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Reader: Codeunit "UL Reader";
        Before: Record "UL Before";
    begin
        // Written before the read of User Login: its rows do not rest on it (install_hits.rs).
        Before.K := 'before';
        if Before.Insert() then;
        // A row of the log table written before the read: a reader of it carries nothing (row marks).
        Reader.Log('a-pre', 'written before the read');
        Reader.Log('direct', Reader.Read(9008, ''));
        Reader.Log('my company from here', Reader.Read(9008, 'My Company'));
    end;
}

codeunit 52963 "UL Tests"
{
    Subtype = Test;

    // What the per-company install code logged under K in company Company.
    local procedure Logged(Company: Text; K: Text): Text
    var
        L: Record "UL Log";
    begin
        if Company <> '' then
            L.ChangeCompany(Company);
        L.Get(K);
        exit(L.V);
    end;

    // Per-company install code in the session company reads User Login in My Company through ChangeCompany.
    [Test]
    procedure Install_InSessionCompany_ChangeCompanyToMyCompany()
    begin
        if Logged('', 'my company from here') <> 'no row' then
            Error('%1', Logged('', 'my company from here'));
    end;

    // Per-company install code in My Company reads User Login there directly.
    [Test]
    procedure Install_InMyCompany_Direct()
    begin
        if Logged('My Company', 'direct') <> 'no row' then
            Error('%1', Logged('My Company', 'direct'));
    end;

    // Per-company install code in My Company reads User Login there through ChangeCompany.
    [Test]
    procedure Install_InMyCompany_ChangeCompanyToMyCompany()
    begin
        if Logged('My Company', 'my company from here') <> 'no row' then
            Error('%1', Logged('My Company', 'my company from here'));
    end;

    // Per-company install code in a third declared company reads User Login there directly: another company than the
    // session company, served as My Company.
    [Test]
    procedure Install_InThirdCompany_Direct()
    begin
        if Logged('UL Third Co', 'direct') <> 'no row' then
            Error('%1', Logged('UL Third Co', 'direct'));
    end;

    // Per-company install code in the session company reads User Login directly: main's answer.
    [Test]
    procedure Install_InSessionCompany_Direct()
    begin
        Error('%1', Logged('', 'direct'));
    end;

    // The test session reads User Login in My Company through ChangeCompany.
    [Test]
    procedure TestSession_UserLogin_MyCompany()
    var
        Reader: Codeunit "UL Reader";
    begin
        if Reader.Read(9008, 'My Company') <> 'no row' then
            Error('%1', Reader.Read(9008, 'My Company'));
    end;

    // The session company: unchanged.
    [Test]
    procedure TestSession_UserLogin_SessionCompany()
    var
        Reader: Codeunit "UL Reader";
    begin
        Error('%1', Reader.Read(9008, ''));
    end;

    // A row the test session writes into User Login in My Company, then reads back.
    [Test]
    procedure TestSession_UserLogin_MyCompany_OwnWrite()
    var
        RecRef: RecordRef;
        Reader: Codeunit "UL Reader";
    begin
        RecRef.Open(9008);
        RecRef.ChangeCompany('My Company');
        RecRef.Field(1).Value := CreateGuid();
        RecRef.Insert();
        Error('%1', Reader.Read(9008, 'My Company'));
    end;
}

codeunit 52964 "UL Refused Tests"
{
    Subtype = Test;

    // A third declared company: another company than the session company, served as My Company.
    [Test]
    procedure TestSession_UserLogin_ThirdCompany()
    var
        Reader: Codeunit "UL Reader";
    begin
        if Reader.Read(9008, 'UL Third Co') <> 'no row' then
            Error('%1', Reader.Read(9008, 'UL Third Co'));
    end;

    // Another System Application per-company table in My Company ("User Login" is the only one measured): main's answer.
    [Test]
    procedure TestSession_OtherSystemTable_MyCompany()
    var
        Reader: Codeunit "UL Reader";
    begin
        if Reader.Read(3901, 'My Company') <> 'no row' then
            Error('%1', Reader.Read(3901, 'My Company'));
    end;
}

table 52965 "UL Before"
{
    fields { field(1; K; Text[100]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 52967 "UL Other"
{
    fields { field(1; K; Text[100]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

// Another install routine: it reads nothing assumed and writes "UL Other".
codeunit 52966 "UL Other Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Other: Record "UL Other";
    begin
        Other.K := 'other';
        if Other.Insert() then;
    end;
}

codeunit 52968 "UL Order Tests"
{
    Subtype = Test;

    // The row the install code in My Company wrote before it read User Login there.
    [Test]
    procedure Install_WrittenBeforeTheRead_MyCompany()
    var
        Before: Record "UL Before";
    begin
        Before.ChangeCompany('My Company');
        Before.Get('before');
    end;

    // The row another install routine wrote in My Company, one that read nothing assumed.
    [Test]
    procedure Install_OtherRoutine_MyCompany()
    var
        Other: Record "UL Other";
    begin
        Other.ChangeCompany('My Company');
        Other.Get('other');
    end;
}

// Readers of the UL Log rows the install code in My Company wrote: 'a-pre' before its read of User Login, 'my company
// from here' after it. Each read that returns, counts or meets the later row carries the assumption; the others do not.
codeunit 52969 "UL Row Mark Tests"
{
    Subtype = Test;

    local procedure Open(var L: Record "UL Log")
    begin
        L.ChangeCompany('My Company');
    end;

    [Test]
    procedure RowMarks_Get_After()
    var
        L: Record "UL Log";
    begin
        Open(L);
        L.Get('my company from here');
    end;

    [Test]
    procedure RowMarks_Get_Before()
    var
        L: Record "UL Log";
    begin
        Open(L);
        L.Get('a-pre');
    end;

    [Test]
    procedure RowMarks_FindSet_After()
    var
        L: Record "UL Log";
    begin
        Open(L);
        L.SetRange(K, 'my company from here');
        L.FindSet();
    end;

    [Test]
    procedure RowMarks_FindSet_Before()
    var
        L: Record "UL Log";
    begin
        Open(L);
        L.SetRange(K, 'a-pre');
        L.FindSet();
    end;

    [Test]
    procedure RowMarks_Count_All()
    var
        L: Record "UL Log";
    begin
        Open(L);
        if L.Count() = 0 then
            Error('no rows');
    end;

    [Test]
    procedure RowMarks_Count_FilteredOut()
    var
        L: Record "UL Log";
    begin
        Open(L);
        L.SetRange(K, 'a-pre');
        if L.Count() <> 1 then
            Error('count %1', L.Count());
    end;

    [Test]
    procedure RowMarks_IsEmpty_After()
    var
        L: Record "UL Log";
    begin
        Open(L);
        L.SetRange(K, 'my company from here');
        if L.IsEmpty() then
            Error('empty');
    end;

    [Test]
    procedure RowMarks_InsertCollision_After()
    var
        L: Record "UL Log";
    begin
        Open(L);
        L.K := 'my company from here';
        if L.Insert() then
            Error('inserted');
    end;

    [Test]
    procedure RowMarks_Modify_After()
    var
        L: Record "UL Log";
    begin
        Open(L);
        L.Get('my company from here');
        L.V := 'changed';
        L.Modify();
    end;

    [Test]
    procedure RowMarks_DeleteAll()
    var
        L: Record "UL Log";
    begin
        Open(L);
        L.DeleteAll();
    end;

    // A read that finds no row carries nothing under row marks: a known gap (the row a different answer would have
    // written is not there to carry the mark).
    [Test]
    procedure RowMarks_Get_Absent()
    var
        L: Record "UL Log";
    begin
        Open(L);
        if L.Get('zz absent') then
            Error('found');
    end;
}
