// Partner app of the review round 4 own-effect neighbor (publisher NW Partner Co): the wrapper cache gate's kept shape
// (assumption partner-login-wrapper-empty-cache). Asked about table 130450 "Test Method Line" or 130451 "AL Test Suite",
// its setup subscriber reads its Checked latch and a database row of NR Setup, and leaves: the ask then changes the
// Global Triggers setups (its own answer) and the open transaction by its count of database reads, the two rows of the
// ask's own effect (al-testrun `suite_rows.rs` `BeforeAsk::own_effect`; NP Retail's asks have this shape).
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

// The filling login subscriber: an insert of NR Log, then a modify.
codeunit 61403 "NR Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Login()
    var
        G: Record "NR Log";
    begin
        G.K := Format(G.Count());
        if G.Insert() then begin
            G.Tag := 'x';
            G.Modify();
        end;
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

// The kept cache; its setup subscriber reads Checked (and NR Setup) when it is asked about a runner table.
codeunit 61420 "NR Rows Cache"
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
        if (TableId = 130450) or (TableId = 130451) then begin
            if Checked then begin
                if Setup.IsEmpty() then
                    exit;
            end;
            exit;
        end;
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

    procedure State(): Text
    begin
        exit(StrSubstNo('%1,%2,%3,%4;%5;%6;%7', Checked, Activated, Loaded, Disabled, TempSetup.Count(), TempSub.Count(), TempSub.GetFilters()));
    end;
}
