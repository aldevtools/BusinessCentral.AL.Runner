// Partner app of the review round 1 neighbors (publisher NW Partner Co): the shape of the wrapper cache gate's own neighbor
// app (assumption partner-login-wrapper-empty-cache), with code that reads a cache in the login before the write that fills
// it. Its login subscriber writes NR Log (an insert, then a modify); each cache answers the ask and the write events of NR
// Log only.
table 61400 "NR Setup"
{
    fields { field(1; "Table Id"; Integer) { } }
    keys { key(PK; "Table Id") { Clustered = true; } }
}

table 61401 "NR Sub"
{
    fields { field(1; Code; Code[20]) { } field(2; "Company Name"; Text[30]) { } }
    keys { key(PK; Code, "Company Name") { Clustered = true; } }
}

table 61402 "NR Log"
{
    fields { field(1; K; Code[20]) { } field(2; Tag; Text[30]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

// The filling login subscriber: it reads NR Peek Cache before its write.
codeunit 61403 "NR Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Login()
    var
        G: Record "NR Log";
        Peek: Codeunit "NR Peek Cache";
        Seen: Text;
    begin
        Seen := Peek.State();
        G.K := Format(G.Count());
        if G.Insert() then begin
            G.Tag := CopyStr(Seen, 1, 30);
            G.Modify();
        end;
    end;
}

// A second login subscriber of the app: it runs after "NR Login" (the runner's order of login subscribers), so it reads
// NR Early Cache after the fill, and it writes nothing.
codeunit 61404 "NR Login Early"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Login()
    var
        Early: Codeunit "NR Early Cache";
        Seen: Text;
    begin
        Seen := Early.State();
    end;
}

codeunit 61405 "NR Wrapper"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterGetDatabaseTableTriggerSetup', '', false, false)]
    local procedure AfterSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        OnNrSetup(TableId, OnDatabaseInsert, OnDatabaseModify, OnDatabaseDelete, OnDatabaseRename);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterOnDatabaseInsert', '', false, false)]
    local procedure AfterInsert(RecRef: RecordRef)
    begin
        OnNrInsert(RecRef);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterOnDatabaseModify', '', false, false)]
    local procedure AfterModify(RecRef: RecordRef)
    begin
        OnNrModify(RecRef);
    end;

    [IntegrationEvent(false, false)]
    procedure OnNrSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnNrInsert(RecRef: RecordRef)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnNrModify(RecRef: RecordRef)
    begin
    end;
}

// The served shape: four Booleans and two temporary records, filled through NR Wrapper with an empty setup, first run in the
// setup ask of the login subscriber's own write.
codeunit 61410 "NR Empty Cache"
{
    SingleInstance = true;

    var
        TempSetup: Record "NR Setup" temporary;
        TempSub: Record "NR Sub" temporary;
        Checked: Boolean;
        Activated: Boolean;
        Loaded: Boolean;
        Disabled: Boolean;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NR Wrapper", 'OnNrSetup', '', false, false)]
    local procedure CacheSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "NR Setup";
    begin
        if TableId <> Database::"NR Log" then
            exit;
        if not Checked then begin
            Checked := true;
            Activated := not Setup.IsEmpty();
        end;
        if not Activated then
            exit;
        if not Loaded then begin
            Loaded := true;
            Load(TableId);
        end;
        if TempSetup.Get(TableId) then
            OnDatabaseInsert := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NR Wrapper", 'OnNrInsert', '', false, false)]
    local procedure CacheWrite(RecRef: RecordRef)
    begin
        if RecRef.Number <> Database::"NR Log" then
            exit;
        if Disabled then
            exit;
        if RecRef.IsTemporary() then
            exit;
        if not Loaded then begin
            Loaded := true;
            Load(RecRef.Number);
        end;
        if not TempSetup.Get(RecRef.Number) then
            exit;
    end;

    local procedure Load(TableId: Integer)
    var
        Setup: Record "NR Setup";
    begin
        TempSetup.DeleteAll();
        if Setup.FindSet() then
            repeat
                TempSetup := Setup;
                TempSetup.Insert();
            until Setup.Next() = 0;
        Clear(TempSub);
        TempSub.SetFilter("Company Name", '=%1', '');
    end;

    procedure Touch()
    begin
        Disabled := true;
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('%1,%2,%3,%4;%5;%6;%7', Checked, Activated, Loaded, Disabled, TempSetup.Count(), TempSub.Count(), TempSub.GetFilters()));
    end;
}

// Read by NR Login before its write (the filling subscriber reads the cache first).
codeunit 61411 "NR Peek Cache"
{
    SingleInstance = true;

    var
        TempSetup: Record "NR Setup" temporary;
        TempSub: Record "NR Sub" temporary;
        Checked: Boolean;
        Activated: Boolean;
        Loaded: Boolean;
        Disabled: Boolean;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NR Wrapper", 'OnNrSetup', '', false, false)]
    local procedure CacheSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "NR Setup";
    begin
        if TableId <> Database::"NR Log" then
            exit;
        if not Checked then begin
            Checked := true;
            Activated := not Setup.IsEmpty();
        end;
        if not Activated then
            exit;
        if not Loaded then begin
            Loaded := true;
            Load(TableId);
        end;
        if TempSetup.Get(TableId) then
            OnDatabaseInsert := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NR Wrapper", 'OnNrInsert', '', false, false)]
    local procedure CacheWrite(RecRef: RecordRef)
    begin
        if RecRef.Number <> Database::"NR Log" then
            exit;
        if Disabled then
            exit;
        if RecRef.IsTemporary() then
            exit;
        if not Loaded then begin
            Loaded := true;
            Load(RecRef.Number);
        end;
        if not TempSetup.Get(RecRef.Number) then
            exit;
    end;

    local procedure Load(TableId: Integer)
    var
        Setup: Record "NR Setup";
    begin
        TempSetup.DeleteAll();
        if Setup.FindSet() then
            repeat
                TempSetup := Setup;
                TempSetup.Insert();
            until Setup.Next() = 0;
        Clear(TempSub);
        TempSub.SetFilter("Company Name", '=%1', '');
    end;

    procedure Touch()
    begin
        Disabled := true;
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('%1,%2,%3,%4;%5;%6;%7', Checked, Activated, Loaded, Disabled, TempSetup.Count(), TempSub.Count(), TempSub.GetFilters()));
    end;
}

// Read by NR Login Early, a login subscriber that writes nothing.
codeunit 61412 "NR Early Cache"
{
    SingleInstance = true;

    var
        TempSetup: Record "NR Setup" temporary;
        TempSub: Record "NR Sub" temporary;
        Checked: Boolean;
        Activated: Boolean;
        Loaded: Boolean;
        Disabled: Boolean;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NR Wrapper", 'OnNrSetup', '', false, false)]
    local procedure CacheSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "NR Setup";
    begin
        if TableId <> Database::"NR Log" then
            exit;
        if not Checked then begin
            Checked := true;
            Activated := not Setup.IsEmpty();
        end;
        if not Activated then
            exit;
        if not Loaded then begin
            Loaded := true;
            Load(TableId);
        end;
        if TempSetup.Get(TableId) then
            OnDatabaseInsert := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NR Wrapper", 'OnNrInsert', '', false, false)]
    local procedure CacheWrite(RecRef: RecordRef)
    begin
        if RecRef.Number <> Database::"NR Log" then
            exit;
        if Disabled then
            exit;
        if RecRef.IsTemporary() then
            exit;
        if not Loaded then begin
            Loaded := true;
            Load(RecRef.Number);
        end;
        if not TempSetup.Get(RecRef.Number) then
            exit;
    end;

    local procedure Load(TableId: Integer)
    var
        Setup: Record "NR Setup";
    begin
        TempSetup.DeleteAll();
        if Setup.FindSet() then
            repeat
                TempSetup := Setup;
                TempSetup.Insert();
            until Setup.Next() = 0;
        Clear(TempSub);
        TempSub.SetFilter("Company Name", '=%1', '');
    end;

    procedure Touch()
    begin
        Disabled := true;
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('%1,%2,%3,%4;%5;%6;%7', Checked, Activated, Loaded, Disabled, TempSetup.Count(), TempSub.Count(), TempSub.GetFilters()));
    end;
}
