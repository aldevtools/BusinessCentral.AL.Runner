// The codeunit whose started session's company open al-runner undoes (it sleeps) is the first link of the chain, and changes a
// number sequence itself. The codeunits after it repeat the start behind a codeunit that made the sequence, and without one.
// No codeunit names the rows of the open. BC 28.5 keeps the rows, the keys and the sequences: see the readers.
table 50150 "UF Flag" { fields { field(1; K; Code[10]) { } } keys { key(PK; K) { Clustered = true; } } }
table 50151 "UF Row" { fields { field(1; K; Code[10]) { } } keys { key(PK; K) { Clustered = true; } } }

codeunit 50150 "UF Quiet"
{
    trigger OnRun()
    begin
    end;
}

codeunit 50151 "UF Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Opened()
    var
        Flag: Record "UF Flag";
        R: Record "UF Row";
    begin
        if CurrentClientType() <> ClientType::Background then
            exit;
        if Flag.FindFirst() then begin
            // The whole starters: al-runner refuses the Contains (a stored key with a trailing space), so the statement
            // after it never runs here. BC runs it.
            if Flag.K in ['WS', 'WD', 'WO'] then begin
                if IsolatedStorage.Contains('UF_' + Flag.K + ' ') then;
                case Flag.K of
                    'WS':
                        IsolatedStorage.Set('UF_WS', 'b');
                    'WD':
                        if IsolatedStorage.Delete('UF_WD') then;
                    'WO':
                        IsolatedStorage.Set('UF_WO_OTHER', 'b');
                end;
                exit;
            end;
            R.K := Flag.K;
            if R.Insert() then;
            IsolatedStorage.Set('UF_' + Flag.K, 'x');
            Sleep(1);
        end;
    end;
}

// Whole starters, each before the failing ones: it sets a key, and the open of its session would change that key or
// another one. The values the readers expect are what BC's run of those statements leaves; not measured on BC.
codeunit 50152 "UF Whole Set Starter"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure SetsTheKeyAndStarts()
    var
        Flag: Record "UF Flag";
        Id: Integer;
    begin
        IsolatedStorage.Set('UF_WS', 'a');
        Flag.K := 'WS';
        Flag.Insert();
        Commit();
        StartSession(Id, Codeunit::"UF Quiet");
        Sleep(5000);
        Flag.Delete();
        Commit();
    end;
}

codeunit 50153 "UF Whole Set Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure TheOpenSetTheKey()
    var
        V: Text;
    begin
        IsolatedStorage.Get('UF_WS', V);
        if V <> 'b' then
            Error('the value is %1', V);
    end;
}

codeunit 50154 "UF Whole Delete Starter"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure SetsTheKeyAndStarts()
    var
        Flag: Record "UF Flag";
        Id: Integer;
    begin
        IsolatedStorage.Set('UF_WD', 'a');
        Flag.K := 'WD';
        Flag.Insert();
        Commit();
        StartSession(Id, Codeunit::"UF Quiet");
        Sleep(5000);
        Flag.Delete();
        Commit();
    end;
}

codeunit 50155 "UF Whole Delete Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure TheOpenDeletedTheKey()
    begin
        if IsolatedStorage.Contains('UF_WD') then
            Error('the key is there');
    end;
}

codeunit 50156 "UF Whole Other Starter"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure SetsTheKeyAndStarts()
    var
        Flag: Record "UF Flag";
        Id: Integer;
    begin
        IsolatedStorage.Set('UF_WO', 'a');
        Flag.K := 'WO';
        Flag.Insert();
        Commit();
        StartSession(Id, Codeunit::"UF Quiet");
        Sleep(5000);
        Flag.Delete();
        Commit();
    end;
}

// BC keeps 'a' here: al-runner holds the key back, as main does, because it can not tell which key the open changes.
codeunit 50157 "UF Whole Other Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure TheKeyKeepsItsValue()
    var
        V: Text;
    begin
        IsolatedStorage.Get('UF_WO', V);
        if V <> 'a' then
            Error('the value is %1', V);
    end;
}

codeunit 50160 "UF First Starter"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure MakesTheSequenceStartsAndFails()
    var
        Flag: Record "UF Flag";
        Id: Integer;
    begin
        NumberSequence.Insert('UF_OWN');
        Flag.K := 'FIRST';
        Flag.Insert();
        Commit();
        StartSession(Id, Codeunit::"UF Quiet");
        Sleep(5000);
        Flag.Delete();
        Commit();
        Error('after the start');
    end;
}

codeunit 50161 "UF First Key Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure FirstKeyIsNotThere()
    begin
        if IsolatedStorage.Contains('UF_FIRST') then
            Error('the key is there');
    end;
}

codeunit 50162 "UF First Sequence Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure OwnSequenceIsNotThere()
    begin
        if NumberSequence.Exists('UF_OWN') then
            Error('the sequence is there');
    end;
}

codeunit 50163 "UF First Row Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure FirstRowIsThere()
    var
        R: Record "UF Row";
    begin
        if not R.Get('FIRST') then
            Error('the row is not there');
    end;
}

codeunit 50170 "UF Sequence Maker"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure MakesTheSequence()
    begin
        NumberSequence.Insert('UF_OTHER');
        Commit();
    end;
}

codeunit 50171 "UF Second Starter"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure StartsAndFails()
    var
        Flag: Record "UF Flag";
        Id: Integer;
    begin
        Flag.K := 'SECOND';
        Flag.Insert();
        Commit();
        StartSession(Id, Codeunit::"UF Quiet");
        Sleep(5000);
        Flag.Delete();
        Commit();
        Error('after the start');
    end;
}

codeunit 50172 "UF Second Key Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure SecondKeyIsNotThere()
    begin
        if IsolatedStorage.Contains('UF_SECOND') then
            Error('the key is there');
    end;
}

// A test that reads nothing passes on both sides, so the two runs are compared.
codeunit 50199 "UF Control"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsNothing()
    begin
    end;
}
