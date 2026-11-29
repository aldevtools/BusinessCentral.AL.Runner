// Partner app (publisher NW Partner Co): its login subscriber writes NW Log (an insert, then a modify), so the test session
// raises the setup ask and the insert and modify events of NW Log in the login; the caches below fill through the app's
// wrappers of codeunit 49's events (each cache answers the ask and the write events of NW Log only, so the test runner's
// ask and writes of its own rows read none of them and a refusal stays with the test that reads the cache), each in one
// neighbor shape of the wrapper cache gate (assumption
// partner-login-wrapper-empty-cache; corpus PR 1571 cells L1 and G3, wrapper probe branch probe-login-wrapper-singleinstance-9512
// cell W1).
table 61400 "NW Setup"
{
    fields { field(1; "Table Id"; Integer) { } }
    keys { key(PK; "Table Id") { Clustered = true; } }
}

table 61401 "NW Sub"
{
    fields { field(1; Code; Code[20]) { } field(2; "Company Name"; Text[30]) { } }
    keys { key(PK; Code, "Company Name") { Clustered = true; } }
}

table 61402 "NW Log"
{
    fields { field(1; K; Code[20]) { } field(2; Tag; Text[30]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 61403 "NW Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Login()
    var
        G: Record "NW Log";
        Manual: Codeunit "NW Manual Wrapper";
    begin
        BindSubscription(Manual);
        G.K := Format(G.Count());
        if G.Insert() then begin
            G.Tag := 'M';
            G.Modify();
        end;
        UnbindSubscription(Manual);
    end;
}

// A second login subscriber of the same app: it changes one cache after the first one filled it.
codeunit 61404 "NW Login Two"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Login()
    var
        C: Codeunit "NW Touched Cache";
    begin
        C.Touch();
    end;
}

codeunit 61405 "NW Wrapper"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterGetDatabaseTableTriggerSetup', '', false, false)]
    local procedure AfterSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        OnNwSetup(TableId, OnDatabaseInsert, OnDatabaseModify, OnDatabaseDelete, OnDatabaseRename);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterOnDatabaseInsert', '', false, false)]
    local procedure AfterInsert(RecRef: RecordRef)
    begin
        OnNwInsert(RecRef);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterOnDatabaseModify', '', false, false)]
    local procedure AfterModify(RecRef: RecordRef)
    begin
        OnNwModify(RecRef);
    end;

    [IntegrationEvent(false, false)]
    procedure OnNwSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnNwInsert(RecRef: RecordRef)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnNwModify(RecRef: RecordRef)
    begin
    end;
}

codeunit 61406 "NW Single Wrapper"
{
    SingleInstance = true;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterGetDatabaseTableTriggerSetup', '', false, false)]
    local procedure AfterSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        OnNwSetup(TableId, OnDatabaseInsert, OnDatabaseModify, OnDatabaseDelete, OnDatabaseRename);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterOnDatabaseInsert', '', false, false)]
    local procedure AfterInsert(RecRef: RecordRef)
    begin
        OnNwInsert(RecRef);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterOnDatabaseModify', '', false, false)]
    local procedure AfterModify(RecRef: RecordRef)
    begin
        OnNwModify(RecRef);
    end;

    [IntegrationEvent(false, false)]
    procedure OnNwSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnNwInsert(RecRef: RecordRef)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnNwModify(RecRef: RecordRef)
    begin
    end;
}

codeunit 61407 "NW Manual Wrapper"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterGetDatabaseTableTriggerSetup', '', false, false)]
    local procedure AfterSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        OnNwSetup(TableId, OnDatabaseInsert, OnDatabaseModify, OnDatabaseDelete, OnDatabaseRename);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterOnDatabaseInsert', '', false, false)]
    local procedure AfterInsert(RecRef: RecordRef)
    begin
        OnNwInsert(RecRef);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterOnDatabaseModify', '', false, false)]
    local procedure AfterModify(RecRef: RecordRef)
    begin
        OnNwModify(RecRef);
    end;

    [IntegrationEvent(false, false)]
    procedure OnNwSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnNwInsert(RecRef: RecordRef)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnNwModify(RecRef: RecordRef)
    begin
    end;
}

codeunit 61408 "NW Busy Wrapper"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterGetDatabaseTableTriggerSetup', '', false, false)]
    local procedure AfterSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = 0 then
            exit;
        OnNwSetup(TableId, OnDatabaseInsert, OnDatabaseModify, OnDatabaseDelete, OnDatabaseRename);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterOnDatabaseInsert', '', false, false)]
    local procedure AfterInsert(RecRef: RecordRef)
    begin
        OnNwInsert(RecRef);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterOnDatabaseModify', '', false, false)]
    local procedure AfterModify(RecRef: RecordRef)
    begin
        OnNwModify(RecRef);
    end;

    [IntegrationEvent(false, false)]
    procedure OnNwSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnNwInsert(RecRef: RecordRef)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnNwModify(RecRef: RecordRef)
    begin
    end;
}

// The measured shape: four Booleans and two temporary records, filled through NW Wrapper with an empty setup.
codeunit 61410 "NW Empty Cache"
{
    SingleInstance = true;

    var
        TempSetup: Record "NW Setup" temporary;
        TempSub: Record "NW Sub" temporary;
        Checked: Boolean;
        Activated: Boolean;
        Loaded: Boolean;
        Disabled: Boolean;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Wrapper", 'OnNwSetup', '', false, false)]
    local procedure CacheSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "NW Setup";
    begin
        if TableId <> Database::"NW Log" then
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

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Wrapper", 'OnNwInsert', '', false, false)]
    local procedure CacheWrite(RecRef: RecordRef)
    begin
        if RecRef.Number <> Database::"NW Log" then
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
        Setup: Record "NW Setup";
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

// A row in the setup copy: the load inserts one row (cell W2 measured a seeded setup with rows).
codeunit 61411 "NW Row Cache"
{
    SingleInstance = true;

    var
        TempSetup: Record "NW Setup" temporary;
        TempSub: Record "NW Sub" temporary;
        Checked: Boolean;
        Activated: Boolean;
        Loaded: Boolean;
        Disabled: Boolean;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Wrapper", 'OnNwSetup', '', false, false)]
    local procedure CacheSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "NW Setup";
    begin
        if TableId <> Database::"NW Log" then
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

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Wrapper", 'OnNwInsert', '', false, false)]
    local procedure CacheWrite(RecRef: RecordRef)
    begin
        if RecRef.Number <> Database::"NW Log" then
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
        Setup: Record "NW Setup";
    begin
        TempSetup.DeleteAll();
        if Setup.FindSet() then
            repeat
                TempSetup := Setup;
                TempSetup.Insert();
            until Setup.Next() = 0;
        Clear(TempSub);
        TempSub.SetFilter("Company Name", '=%1', '');
        TempSetup."Table Id" := 1;
        TempSetup.Insert();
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

// Another filter on the second temporary record: <> '' instead of = ''.
codeunit 61412 "NW Filter Cache"
{
    SingleInstance = true;

    var
        TempSetup: Record "NW Setup" temporary;
        TempSub: Record "NW Sub" temporary;
        Checked: Boolean;
        Activated: Boolean;
        Loaded: Boolean;
        Disabled: Boolean;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Wrapper", 'OnNwSetup', '', false, false)]
    local procedure CacheSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "NW Setup";
    begin
        if TableId <> Database::"NW Log" then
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

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Wrapper", 'OnNwInsert', '', false, false)]
    local procedure CacheWrite(RecRef: RecordRef)
    begin
        if RecRef.Number <> Database::"NW Log" then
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
        Setup: Record "NW Setup";
    begin
        TempSetup.DeleteAll();
        if Setup.FindSet() then
            repeat
                TempSetup := Setup;
                TempSetup.Insert();
            until Setup.Next() = 0;
        Clear(TempSub);
        TempSub.SetFilter("Company Name", '<>%1', '');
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

// An Integer global that notes which table loaded the cache (cell W1's LoadTable).
codeunit 61413 "NW Integer Cache"
{
    SingleInstance = true;

    var
        TempSetup: Record "NW Setup" temporary;
        TempSub: Record "NW Sub" temporary;
        Checked: Boolean;
        Activated: Boolean;
        Loaded: Boolean;
        Disabled: Boolean;
        LoadTable: Integer;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Wrapper", 'OnNwSetup', '', false, false)]
    local procedure CacheSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "NW Setup";
    begin
        if TableId <> Database::"NW Log" then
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

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Wrapper", 'OnNwInsert', '', false, false)]
    local procedure CacheWrite(RecRef: RecordRef)
    begin
        if RecRef.Number <> Database::"NW Log" then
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
        Setup: Record "NW Setup";
    begin
        TempSetup.DeleteAll();
        if Setup.FindSet() then
            repeat
                TempSetup := Setup;
                TempSetup.Insert();
            until Setup.Next() = 0;
        Clear(TempSub);
        TempSub.SetFilter("Company Name", '=%1', '');
        LoadTable := TableId;
    end;

    procedure Touch()
    begin
        Disabled := true;
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('%1,%2,%3,%4;%5;%6;%7', Checked, Activated, Loaded, Disabled, TempSetup.Count(), TempSub.Count(), TempSub.GetFilters()) + Format(LoadTable));
    end;
}

// Loaded on the modify event of the wrapper, not the insert event.
codeunit 61414 "NW Modify Cache"
{
    SingleInstance = true;

    var
        TempSetup: Record "NW Setup" temporary;
        TempSub: Record "NW Sub" temporary;
        Checked: Boolean;
        Activated: Boolean;
        Loaded: Boolean;
        Disabled: Boolean;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Wrapper", 'OnNwSetup', '', false, false)]
    local procedure CacheSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "NW Setup";
    begin
        if TableId <> Database::"NW Log" then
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

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Wrapper", 'OnNwModify', '', false, false)]
    local procedure CacheWrite(RecRef: RecordRef)
    begin
        if RecRef.Number <> Database::"NW Log" then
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
        Setup: Record "NW Setup";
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

// Subscribes to codeunit 49's events directly, with no wrapper of its app in between.
codeunit 61415 "NW Direct Cache"
{
    SingleInstance = true;

    var
        TempSetup: Record "NW Setup" temporary;
        TempSub: Record "NW Sub" temporary;
        Checked: Boolean;
        Activated: Boolean;
        Loaded: Boolean;
        Disabled: Boolean;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterGetDatabaseTableTriggerSetup', '', false, false)]
    local procedure CacheSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "NW Setup";
    begin
        if TableId <> Database::"NW Log" then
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

    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterOnDatabaseInsert', '', false, false)]
    local procedure CacheWrite(RecRef: RecordRef)
    begin
        if RecRef.Number <> Database::"NW Log" then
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
        Setup: Record "NW Setup";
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

// Filled through a SingleInstance wrapper.
codeunit 61416 "NW Single Wrapper Cache"
{
    SingleInstance = true;

    var
        TempSetup: Record "NW Setup" temporary;
        TempSub: Record "NW Sub" temporary;
        Checked: Boolean;
        Activated: Boolean;
        Loaded: Boolean;
        Disabled: Boolean;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Single Wrapper", 'OnNwSetup', '', false, false)]
    local procedure CacheSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "NW Setup";
    begin
        if TableId <> Database::"NW Log" then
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

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Single Wrapper", 'OnNwInsert', '', false, false)]
    local procedure CacheWrite(RecRef: RecordRef)
    begin
        if RecRef.Number <> Database::"NW Log" then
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
        Setup: Record "NW Setup";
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

// Filled through a manual wrapper the login subscriber binds through a local variable (cell W3).
codeunit 61417 "NW Manual Wrapper Cache"
{
    SingleInstance = true;

    var
        TempSetup: Record "NW Setup" temporary;
        TempSub: Record "NW Sub" temporary;
        Checked: Boolean;
        Activated: Boolean;
        Loaded: Boolean;
        Disabled: Boolean;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Manual Wrapper", 'OnNwSetup', '', false, false)]
    local procedure CacheSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "NW Setup";
    begin
        if TableId <> Database::"NW Log" then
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

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Manual Wrapper", 'OnNwInsert', '', false, false)]
    local procedure CacheWrite(RecRef: RecordRef)
    begin
        if RecRef.Number <> Database::"NW Log" then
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
        Setup: Record "NW Setup";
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

// Filled through a wrapper whose setup subscriber runs a statement before it hands the ask on.
codeunit 61418 "NW Busy Wrapper Cache"
{
    SingleInstance = true;

    var
        TempSetup: Record "NW Setup" temporary;
        TempSub: Record "NW Sub" temporary;
        Checked: Boolean;
        Activated: Boolean;
        Loaded: Boolean;
        Disabled: Boolean;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Busy Wrapper", 'OnNwSetup', '', false, false)]
    local procedure CacheSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "NW Setup";
    begin
        if TableId <> Database::"NW Log" then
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

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Busy Wrapper", 'OnNwInsert', '', false, false)]
    local procedure CacheWrite(RecRef: RecordRef)
    begin
        if RecRef.Number <> Database::"NW Log" then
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
        Setup: Record "NW Setup";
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

// A Text global the fill does not change: a type the measured caches did not have.
codeunit 61419 "NW Text Cache"
{
    SingleInstance = true;

    var
        TempSetup: Record "NW Setup" temporary;
        TempSub: Record "NW Sub" temporary;
        Checked: Boolean;
        Activated: Boolean;
        Loaded: Boolean;
        Disabled: Boolean;
        Note: Text;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Wrapper", 'OnNwSetup', '', false, false)]
    local procedure CacheSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "NW Setup";
    begin
        if TableId <> Database::"NW Log" then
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

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Wrapper", 'OnNwInsert', '', false, false)]
    local procedure CacheWrite(RecRef: RecordRef)
    begin
        if RecRef.Number <> Database::"NW Log" then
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
        Setup: Record "NW Setup";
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
        exit(StrSubstNo('%1,%2,%3,%4;%5;%6;%7', Checked, Activated, Loaded, Disabled, TempSetup.Count(), TempSub.Count(), TempSub.GetFilters()) + Note);
    end;
}

// Changed again by the second login subscriber of its app after the fill.
codeunit 61420 "NW Touched Cache"
{
    SingleInstance = true;

    var
        TempSetup: Record "NW Setup" temporary;
        TempSub: Record "NW Sub" temporary;
        Checked: Boolean;
        Activated: Boolean;
        Loaded: Boolean;
        Disabled: Boolean;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Wrapper", 'OnNwSetup', '', false, false)]
    local procedure CacheSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "NW Setup";
    begin
        if TableId <> Database::"NW Log" then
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

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Wrapper", 'OnNwInsert', '', false, false)]
    local procedure CacheWrite(RecRef: RecordRef)
    begin
        if RecRef.Number <> Database::"NW Log" then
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
        Setup: Record "NW Setup";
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

// The filter goes into filter group 2, not group 0.
codeunit 61421 "NW Clear Cache"
{
    SingleInstance = true;

    var
        TempSetup: Record "NW Setup" temporary;
        TempSub: Record "NW Sub" temporary;
        Checked: Boolean;
        Activated: Boolean;
        Loaded: Boolean;
        Disabled: Boolean;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Wrapper", 'OnNwSetup', '', false, false)]
    local procedure CacheSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "NW Setup";
    begin
        if TableId <> Database::"NW Log" then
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

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Wrapper", 'OnNwInsert', '', false, false)]
    local procedure CacheWrite(RecRef: RecordRef)
    begin
        if RecRef.Number <> Database::"NW Log" then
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
        Setup: Record "NW Setup";
    begin
        TempSetup.DeleteAll();
        if Setup.FindSet() then
            repeat
                TempSetup := Setup;
                TempSetup.Insert();
            until Setup.Next() = 0;
        Clear(TempSub);
        TempSub.FilterGroup(2);
        TempSub.SetFilter("Company Name", '=%1', '');
        TempSub.FilterGroup(0);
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
