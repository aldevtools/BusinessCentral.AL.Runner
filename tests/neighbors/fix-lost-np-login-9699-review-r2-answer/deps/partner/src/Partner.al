// Partner app of the review round 2 answer neighbor (publisher NW Partner Co): the wrapper cache gate's served shape
// (assumption partner-login-wrapper-empty-cache), and a setup subscriber for table 130450 "Test Method Line" that raises an
// event of its own: that event's subscriber reads the cache through its getter and stores the value in another codeunit,
// which the asking subscriber answers from.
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

// The served shape.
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

    procedure IsChecked(): Boolean
    begin
        exit(Checked);
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('%1,%2,%3,%4;%5;%6;%7', Checked, Activated, Loaded, Disabled, TempSetup.Count(), TempSub.Count(), TempSub.GetFilters()));
    end;
}

// Holds a value between two subscribers, not read in the login.
codeunit 61430 "NR Holder"
{
    SingleInstance = true;

    var
        Held: Boolean;
        Switch: Boolean;

    procedure SwitchOn()
    begin
        Switch := true;
    end;

    procedure SwitchedOn(): Boolean
    begin
        exit(Switch);
    end;

    procedure Put(V: Boolean)
    begin
        Held := V;
    end;

    procedure Get(): Boolean
    begin
        exit(Held);
    end;
}

// Answers the setup of table 130450 from NR Holder, after raising its own event.
codeunit 61431 "NR Asker"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        H: Codeunit "NR Holder";
    begin
        if TableId <> 130450 then
            exit;
        OnAsk();
        OnDatabaseDelete := H.Get();
    end;

    [IntegrationEvent(false, false)]
    procedure OnAsk()
    begin
    end;
}

// Stores the cache's Checked latch in NR Holder, with no var parameter of its own.
codeunit 61432 "NR Relay"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NR Asker", 'OnAsk', '', false, false)]
    local procedure Relay()
    var
        C: Codeunit "NR Rows Cache";
        H: Codeunit "NR Holder";
    begin
        if H.SwitchedOn() then
            H.Put(C.IsChecked());
    end;
}
