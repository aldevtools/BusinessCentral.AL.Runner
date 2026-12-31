// A dependency app of another publisher than Microsoft. Its login subscriber writes a row and changes SingleInstance
// holders; a record global makes each of those changes one the runner refuses in the first run.
table 60900 "PL Other"
{
    fields { field(1; No; Code[20]) { } }
}

table 60901 "PL Tab"
{
    fields { field(1; K; Integer) { } }
}

// Filled on first use: by the setup ask, or else by the login subscriber.
codeunit 60920 "PL Lazy"
{
    SingleInstance = true;

    var
        From: Text;
        O: Record "PL Other";

    procedure Fill(Who: Text)
    begin
        if From = '' then
            From := Who;
    end;

    procedure Get(): Text
    begin
        exit(From);
    end;
}

// Changed only by a setup subscriber of the app under test, in the ask of a row the partner login writes (the shape of the
// standalone cell "changed by another app's setup subscriber").
codeunit 60921 "PL Lazy Bumped"
{
    SingleInstance = true;

    var
        Bumps: Integer;
        LastAsk: Code[20];

    procedure Bump()
    begin
        Bumps += 1;
        LastAsk := 'ASKED';
    end;

    procedure Get(): Text
    begin
        exit(Format(Bumps) + ',' + LastAsk);
    end;
}

// Counts the asks.
codeunit 60922 "PL Counter"
{
    SingleInstance = true;

    var
        Asks: Integer;
        O: Record "PL Other";

    procedure Add(Value: Integer)
    begin
        Asks += Value;
    end;

    procedure Count(): Integer
    begin
        exit(Asks);
    end;
}

// One entry per table id asked.
codeunit 60923 "PL Per Table"
{
    SingleInstance = true;

    var
        Seen: Dictionary of [Integer, Boolean];

    procedure See(TableId: Integer)
    begin
        if not Seen.ContainsKey(TableId) then
            Seen.Add(TableId, true);
    end;

    procedure Count(): Integer
    begin
        exit(Seen.Count());
    end;
}

// A login subscriber of a second dependency app changes it too.
codeunit 60924 "PL Two Logins"
{
    SingleInstance = true;

    var
        From: Text;
        O: Record "PL Other";

    procedure Fill(Who: Text)
    begin
        From := From + Who;
    end;

    procedure Get(): Text
    begin
        exit(From);
    end;
}

// Filled by its own app's setup ask, and changed by a setup subscriber of the app under test too.
codeunit 60927 "PL Lazy Both"
{
    SingleInstance = true;

    var
        From: Text;
        Bumps: Integer;
        O: Record "PL Other";

    procedure Fill(Who: Text)
    begin
        if From = '' then
            From := Who;
    end;

    procedure Bump()
    begin
        Bumps += 1;
    end;

    procedure Get(): Text
    begin
        exit(From);
    end;
}

codeunit 60925 "PL Asks"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Lazy: Codeunit "PL Lazy";
        Counter: Codeunit "PL Counter";
        PerTable: Codeunit "PL Per Table";
        Both: Codeunit "PL Lazy Both";
        ByModify: Codeunit "PL By Modify";
        ByEvent: Codeunit "PL By Event";
        DeepCounter: Codeunit "PL Deep Counter";
    begin
        // Only for tables asked in the login or by the check of the missing asks (2000000073, 472): a later ask that
        // read a refused holder would stop the whole codeunit.
        if TableId = 154 then begin // "Sys Log", which the platform stand-in writes before the raise
            Lazy.Fill('ask');
            Both.Fill('ask');
            ByModify.Fill('ask');
            ByEvent.Fill('ask');
        end;
        if TableId in [154, 2000000073] then begin
            Counter.Add(1);
            DeepCounter.Bump();
        end;
        if TableId in [154, 472] then
            PerTable.See(TableId);
    end;
}

codeunit 60926 "PL Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Login()
    var
        T: Record "PL Tab";
        Lazy: Codeunit "PL Lazy";
        Counter: Codeunit "PL Counter";
        PerTable: Codeunit "PL Per Table";
        Two: Codeunit "PL Two Logins";
        Both: Codeunit "PL Lazy Both";
        ByModify: Codeunit "PL By Modify";
        ByEvent: Codeunit "PL By Event";
    begin
        T.K := 1;
        if T.Insert() then;
        Lazy.Fill('login');
        Both.Fill('login');
        ByModify.Fill('login');
        ByEvent.Fill('login');
        T.Modify();
        OnPartnerLogged();
        Counter.Add(100);
        PerTable.See(0);
        Two.Fill('dep');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPartnerLogged()
    begin
    end;
}

// Filled by its own app's ask and login; a table modify event subscriber of the second app changes it.
codeunit 60928 "PL By Modify"
{
    SingleInstance = true;

    var
        From: Text;
        O: Record "PL Other";

    procedure Fill(Who: Text)
    begin
        if From = '' then
            From := Who;
    end;

    procedure Change()
    begin
        From += '+';
    end;

    procedure Get(): Text
    begin
        exit(From);
    end;
}

// Filled by its own app's ask and login; a subscriber of this app's integration event in the second app changes it.
codeunit 60929 "PL By Event"
{
    SingleInstance = true;

    var
        From: Text;
        O: Record "PL Other";

    procedure Fill(Who: Text)
    begin
        if From = '' then
            From := Who;
    end;

    procedure Change()
    begin
        From += '+';
    end;

    procedure Get(): Text
    begin
        exit(From);
    end;
}
