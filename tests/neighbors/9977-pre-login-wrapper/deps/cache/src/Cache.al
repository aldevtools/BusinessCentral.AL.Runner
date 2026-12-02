// A partner dependency app of the neighbor (al-runner issue 9977, the setup ask before the login with NP Retail's cache
// shape): a wrapper of codeunit 49's events (cell W1 of corpus PR 1715) feeds two caches. "NBPW Cache" sets Checked in the
// first ask of any table and loads on the first insert event (cell W1); "NBPW Two Cache" sets two Booleans in every ask.
// The login subscriber writes one row.
table 72340 "NBPW Setup"
{
    fields
    {
        field(1; "Table Id"; Integer) { }
    }
    keys { key(PK; "Table Id") { } }
}

table 72341 "NBPW Sub"
{
    fields
    {
        field(1; Code; Code[20]) { }
        field(2; "Company Name"; Text[30]) { }
    }
    keys { key(PK; Code, "Company Name") { } }
}

table 72342 "NBPW Log"
{
    fields
    {
        field(1; K; Code[20]) { }
    }
    keys { key(PK; K) { } }
}

codeunit 72343 "NBPW Wrapper"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterGetDatabaseTableTriggerSetup', '', true, true)]
    local procedure AfterSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        OnWSetup(TableId, OnDatabaseInsert, OnDatabaseModify, OnDatabaseDelete, OnDatabaseRename);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterOnDatabaseInsert', '', true, true)]
    local procedure AfterInsert(RecRef: RecordRef)
    begin
        OnWInsert(RecRef);
    end;

    [IntegrationEvent(false, false)]
    procedure OnWSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnWInsert(RecRef: RecordRef)
    begin
    end;
}

codeunit 72344 "NBPW Cache"
{
    SingleInstance = true;

    var
        TempSetup: Record "NBPW Setup" temporary;
        TempSub: Record "NBPW Sub" temporary;
        Checked: Boolean;
        Activated: Boolean;
        Loaded: Boolean;
        Disabled: Boolean;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBPW Wrapper", 'OnWSetup', '', true, false)]
    local procedure WSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "NBPW Setup";
    begin
        if not Checked then begin
            Checked := true;
            Activated := not Setup.IsEmpty();
        end;
        if not Activated then
            exit;
        if TempSetup.Get(TableId) then
            OnDatabaseInsert := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBPW Wrapper", 'OnWInsert', '', true, false)]
    local procedure WInsert(RecRef: RecordRef)
    begin
        if Disabled then
            exit;
        if RecRef.IsTemporary() then
            exit;
        if not Loaded then begin
            Loaded := true;
            Load();
        end;
    end;

    local procedure Load()
    var
        Setup: Record "NBPW Setup";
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

    procedure State(): Text
    begin
        exit(StrSubstNo('%1,%2,%3,%4;%5;%6', Checked, Activated, Loaded, Disabled, TempSetup.Count(), TempSub.GetFilters()));
    end;
}

codeunit 72345 "NBPW Two Cache"
{
    SingleInstance = true;

    var
        TempSetup: Record "NBPW Setup" temporary;
        TempSub: Record "NBPW Sub" temporary;
        Checked: Boolean;
        Seen: Boolean;
        Loaded: Boolean;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBPW Wrapper", 'OnWSetup', '', true, false)]
    local procedure WSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        Checked := true;
        Seen := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBPW Wrapper", 'OnWInsert', '', true, false)]
    local procedure WInsert(RecRef: RecordRef)
    begin
        if RecRef.IsTemporary() then
            exit;
        if not Loaded then begin
            Loaded := true;
            Clear(TempSub);
            TempSub.SetFilter("Company Name", '=%1', '');
        end;
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('%1,%2,%3;%4;%5', Checked, Seen, Loaded, TempSetup.Count(), TempSub.GetFilters()));
    end;
}

codeunit 72346 "NBPW Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', true, true)]
    local procedure OnLogin()
    var
        L: Record "NBPW Log";
    begin
        if CompanyName() = '' then
            exit;
        L.K := Format(L.Count());
        if L.Insert() then;
    end;
}
