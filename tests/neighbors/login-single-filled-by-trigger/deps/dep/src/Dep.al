// Holders that a GetDatabaseTableTriggerSetup subscriber loads when they are empty: SH Lazy by another codeunit's
// subscriber, SH Lazy Self by its own. BC asks before the login subscribers run, so the ask's values stay there; the
// runner asks later and keeps the refusal of both (al-runner issue 10624). The ask loads them for one table only: an
// ask for every table would be the runner's own, and that refusal stops the whole run.
table 50300 "SH Lazy Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50301 "SH Lazy Fresh"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Integer) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 50300 "SH Lazy"
{
    SingleInstance = true;

    var
        Names: Dictionary of [Text, Text];
        TempRow: Record "SH Lazy Row" temporary;

    procedure Load(From: Text)
    begin
        if Names.Count() > 0 then
            exit;
        Names.Add('k', From);
        TempRow."No." := 1;
        TempRow.Name := CopyStr(From, 1, 30);
        TempRow.Insert();
    end;

    procedure Dump(): Text
    begin
        exit('dict=' + Format(Names.Count()) + '/' + Names.Get('k') + ' temp=' + Format(TempRow.Count()) + '/' + TempRow.Name);
    end;
}

codeunit 50301 "SH Lazy Self"
{
    SingleInstance = true;

    var
        Names: Dictionary of [Text, Text];
        TempRow: Record "SH Lazy Row" temporary;

    procedure Load(From: Text)
    begin
        if Names.Count() > 0 then
            exit;
        Names.Add('k', From);
        TempRow."No." := 1;
        TempRow.Name := CopyStr(From, 1, 30);
        TempRow.Insert();
    end;

    procedure Dump(): Text
    begin
        exit('dict=' + Format(Names.Count()) + '/' + Names.Get('k') + ' temp=' + Format(TempRow.Count()) + '/' + TempRow.Name);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure OnAsk(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"SH Lazy Fresh" then
            Load('ask');
    end;
}

codeunit 50302 "SH Lazy Asks"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure OnAsk(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Lazy: Codeunit "SH Lazy";
    begin
        if TableId = Database::"SH Lazy Fresh" then
            Lazy.Load('ask');
    end;
}

codeunit 50303 "SH Lazy Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure OnLogin()
    var
        Lazy: Codeunit "SH Lazy";
        LazySelf: Codeunit "SH Lazy Self";
    begin
        Lazy.Load('login');
        LazySelf.Load('login');
    end;
}
