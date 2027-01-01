// The trigger setup enables OnDatabaseInsert for "PK Asked" when "PK Switch" has a row, and only a subscriber of "PK Source"
// writes "PK Switch". First block: the partial codeunit before the asking one cannot write the switch. Second block: it
// stops before the insert that would. The reader of the second block keeps main's answer (not run). The other writes
// (Rename, Modify, RecordRef, OnRun stopped) are in crates/al-testrun/tests/suite/partial_disabled_link.rs: after the first
// refusal of this kind every later reader of one run is refused, so one app shows one of them.

table 78900 "PK Asked" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78901 "PK Source" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78902 "PK Switch" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78903 "PK Plain" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78904 "PK Whole A" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78905 "PK Whole B" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }

codeunit 78900 "PK Subscribers"
{
    [EventSubscriber(ObjectType::Table, Database::"PK Source", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnSource(var Rec: Record "PK Source"; RunTrigger: Boolean)
    var
        S: Record "PK Switch";
    begin
        if S.Insert() then;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        S: Record "PK Switch";
    begin
        if TableId = Database::"PK Asked" then
            if not S.IsEmpty() then
                OnDatabaseInsert := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure OnInsert(RecRef: RecordRef)
    var
        Again: RecordRef;
    begin
        Again.Open(RecRef.Number);
        if Again.Insert() then;
    end;
}

codeunit 78910 "PK Stops Before Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure StopsBeforeAPlainWrite()
    var
        Plain: Record "PK Plain";
    begin
        if Plain.K = '' then
            Error('early');
        Plain.Insert();
    end;
}

codeunit 78911 "PK Asks After Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure AsksAfterAPlainWrite()
    var
        Asked: Record "PK Asked";
    begin
        if Asked.Insert() then;
        Commit();
        Error('asked');
    end;
}

codeunit 78912 "PK Whole After Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure WritesAWholeRowAfterAPlainWrite()
    var
        W: Record "PK Whole A";
    begin
        W.Insert();
        Commit();
    end;
}

codeunit 78913 "PK Read After Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsAWholeRowAfterAPlainWrite()
    var
        W: Record "PK Whole A";
    begin
        if W.Count() <> 1 then
            Error('%1 rows', W.Count());
    end;
}

codeunit 78920 "PK Stops Before Source"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure StopsBeforeTheSourceWrite()
    var
        Source: Record "PK Source";
    begin
        if Source.K = '' then
            Error('early');
        Source.Insert();
    end;
}

codeunit 78921 "PK Asks After Source"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure AsksAfterTheSourceWrite()
    var
        Asked: Record "PK Asked";
    begin
        if Asked.Insert() then;
        Commit();
        Error('asked');
    end;
}

codeunit 78922 "PK Whole After Source"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure WritesAWholeRowAfterTheSourceWrite()
    var
        W: Record "PK Whole B";
    begin
        W.Insert();
        Commit();
    end;
}

codeunit 78923 "PK Read After Source"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsAWholeRowAfterTheSourceWrite()
    var
        W: Record "PK Whole B";
    begin
        if W.Count() <> 1 then
            Error('%1 rows', W.Count());
    end;
}

codeunit 78924 "PK Read Switch"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsTheSwitchNoCodeunitNames()
    var
        S: Record "PK Switch";
    begin
        if not S.IsEmpty() then
            Error('rows');
    end;
}
