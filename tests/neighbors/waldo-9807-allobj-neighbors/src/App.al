table 69791 "AON T Data"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

page 69792 "AON T Page"
{
    SourceTable = "AON T Data";
}

codeunit 69790 "AON Tests"
{
    Subtype = Test;

    local procedure Check(Code: Code[20]; Expected: Text)
    var
        L: Record "AON D1 Log";
    begin
        L.Get(Code);
        if L.Value <> Expected then
            Error('%1: %2, expected %3', Code, L.Value, Expected);
    end;

    [Test]
    procedure TableOfAnAppInstalledLaterIsNotSeen()
    begin
        Check('LATER', 'No');
    end;

    [Test]
    procedure PageOfAnAppInstalledLaterKeepsMainsAnswer()
    begin
        Check('LATERPAGE', 'Yes');
    end;

    [Test]
    procedure OwnTableNameIsTheTestSessions()
    begin
        Check('NAME', 'AON D1 Log');
    end;

    [Test]
    procedure FilterOnObjectNameKeepsMainsAnswer()
    begin
        Check('BYNAME', '2');
    end;

    [Test]
    procedure PlatformRowKeepsMainsAnswer()
    begin
        Check('PLATFORM', 'Yes');
    end;
}
