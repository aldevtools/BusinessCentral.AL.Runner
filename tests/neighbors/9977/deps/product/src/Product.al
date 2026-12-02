// The higher app (depends on NB9977 Core and NB9977 Base): caches filled while Core's login subscriber runs, each in one
// shape; Tests reads each cache in a test of its own.

codeunit 72020 "NB Nested Bool Memo"
{
    SingleInstance = true;

    var
        Initialized: Boolean;
        Fills: Integer;

    procedure Fill(): Boolean
    begin
        if not Initialized then begin
            Initialized := true;
            Fills += 1;
        end;
        exit(true);
    end;

    procedure Raw(): Text
    begin
        exit(Format(Initialized) + ':' + Format(Fills));
    end;
}

codeunit 72021 "NB Nested Dict Memo"
{
    SingleInstance = true;

    var
        Cache: Dictionary of [Integer, Boolean];

    procedure Fill(): Boolean
    begin
        if not Cache.ContainsKey(1) then
            Cache.Add(1, true);
        exit(true);
    end;

    procedure Raw(): Text
    begin
        exit(Format(Cache.Count()));
    end;
}

codeunit 72022 "NB Direct Dict Memo"
{
    SingleInstance = true;

    var
        Cache: Dictionary of [Integer, Boolean];
        Fills: Integer;

    procedure Fill(): Boolean
    begin
        if not Cache.ContainsKey(1) then begin
            Cache.Add(1, true);
            Fills += 1;
        end;
        exit(true);
    end;

    procedure Raw(): Text
    begin
        exit(Format(Cache.Count()) + ':' + Format(Fills));
    end;
}

codeunit 72023 "NB Typed Memo"
{
    SingleInstance = true;

    var
        ByCode: Dictionary of [Code[20], Decimal];
        ByText: Dictionary of [Text, Text];
        ByGuid: Dictionary of [Guid, Integer];

    procedure Fill(): Boolean
    var
        G: Guid;
    begin
        Evaluate(G, '{8B9C3B52-5B7A-4C51-9E0B-0A6F3B1C2D3E}');
        if ByCode.Count() = 0 then begin
            ByCode.Add('LOGIN', 1.5);
            ByText.Add('who', 'login');
            ByGuid.Add(G, 7);
        end;
        exit(true);
    end;

    procedure Raw(): Text
    begin
        exit(Format(ByCode.Count()) + Format(ByText.Count()) + Format(ByGuid.Count()));
    end;
}

codeunit 72024 "NB Other Type Memo"
{
    SingleInstance = true;

    var
        Cache: Dictionary of [Integer, Text];

    procedure Fill(): Boolean
    begin
        if not Cache.ContainsKey(1) then
            Cache.Add(1, 'login');
        exit(true);
    end;

    procedure Raw(): Text
    begin
        exit(Format(Cache.Count()));
    end;
}

codeunit 72025 "NB Helper Memo"
{
    SingleInstance = true;

    var
        Cache: Dictionary of [Integer, Boolean];

    procedure Fill(): Boolean
    begin
        if not Cache.ContainsKey(1) then
            Cache.Add(1, true);
        exit(true);
    end;

    procedure Raw(): Text
    begin
        exit(Format(Cache.Count()));
    end;
}

codeunit 72026 "NB Param Memo"
{
    SingleInstance = true;

    var
        Cache: Dictionary of [Integer, Boolean];

    procedure Fill(): Boolean
    begin
        if not Cache.ContainsKey(1) then
            Cache.Add(1, true);
        exit(true);
    end;

    procedure Raw(): Text
    begin
        exit(Format(Cache.Count()));
    end;
}

codeunit 72028 "NB Business Memo"
{
    SingleInstance = true;

    var
        Cache: Dictionary of [Integer, Boolean];

    procedure Fill(): Boolean
    begin
        if not Cache.ContainsKey(1) then
            Cache.Add(1, true);
        exit(true);
    end;

    procedure Raw(): Text
    begin
        exit(Format(Cache.Count()));
    end;
}

codeunit 72029 "NB Skip Memo"
{
    SingleInstance = true;

    var
        Cache: Dictionary of [Integer, Boolean];

    procedure Fill(): Boolean
    begin
        if not Cache.ContainsKey(1) then
            Cache.Add(1, true);
        exit(true);
    end;

    procedure Raw(): Text
    begin
        exit(Format(Cache.Count()));
    end;
}

codeunit 72030 "NB Deeper Memo"
{
    SingleInstance = true;

    var
        Cache: Dictionary of [Integer, Boolean];

    procedure Fill(): Boolean
    begin
        if not Cache.ContainsKey(1) then
            Cache.Add(1, true);
        exit(true);
    end;

    procedure Raw(): Text
    begin
        exit(Format(Cache.Count()));
    end;
}

codeunit 72031 "NB Label Memo"
{
    SingleInstance = true;

    var
        Cache: Dictionary of [Integer, Boolean];
        Tag: Label 'tag', Locked = true;

    procedure Fill(): Boolean
    begin
        if not Cache.ContainsKey(1) then
            Cache.Add(1, true);
        exit(true);
    end;

    procedure Raw(): Text
    begin
        exit(Format(Cache.Count()) + Tag);
    end;
}

codeunit 72032 "NB Reporter Memo"
{
    SingleInstance = true;

    var
        Cache: Dictionary of [Integer, Boolean];

    procedure Fill(): Boolean
    begin
        if not Cache.ContainsKey(1) then
            Cache.Add(1, true);
        exit(true);
    end;

    procedure Raw(): Text
    begin
        exit(Format(Cache.Count()));
    end;
}

codeunit 72033 "NB Product Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Core Login", 'OnRelay', '', true, true)]
    local procedure FillOnRelay()
    var
        NestedBool: Codeunit "NB Nested Bool Memo";
        NestedDict: Codeunit "NB Nested Dict Memo";
        Typed: Codeunit "NB Typed Memo";
        OtherType: Codeunit "NB Other Type Memo";
        Lower: Codeunit "NB Core Dict Memo";
        Base: Codeunit "NB Base Memo";
        LabelMemo: Codeunit "NB Label Memo";
        Reporter: Codeunit "NB Reporter Memo";
    begin
        OnDeeper();
        NestedBool.Fill();
        NestedDict.Fill();
        Typed.Fill();
        OtherType.Fill();
        Lower.HasAccess();
        Base.IsOn();
        LabelMemo.Fill();
        Reporter.Fill();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Core Login", 'OnRelayParam', '', true, true)]
    local procedure FillOnRelayParam(Value: Integer)
    var
        Memo: Codeunit "NB Param Memo";
    begin
        Memo.Fill();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Core Login", 'OnRelayBusiness', '', true, true)]
    local procedure FillOnRelayBusiness()
    var
        Memo: Codeunit "NB Business Memo";
    begin
        Memo.Fill();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Core Login", 'OnRelaySkip', '', false, false)]
    local procedure FillOnRelaySkip()
    var
        Memo: Codeunit "NB Skip Memo";
    begin
        Memo.Fill();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Core Login", 'OnRelayHelper', '', true, true)]
    local procedure FillOnRelayHelper()
    var
        Memo: Codeunit "NB Helper Memo";
    begin
        Memo.Fill();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Product Subs", 'OnDeeper', '', true, true)]
    local procedure FillOnDeeper()
    var
        Memo: Codeunit "NB Deeper Memo";
    begin
        Memo.Fill();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnDeeper()
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', true, true)]
    local procedure FillOnAfterLogin()
    var
        Direct: Codeunit "NB Direct Dict Memo";
    begin
        Direct.Fill();
    end;

    // The reporter's shape: the setup ask of every table reads the cache and turns nothing on.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterGetDatabaseTableTriggerSetup', '', true, false)]
    local procedure ReadOnTriggerSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Reporter: Codeunit "NB Reporter Memo";
    begin
        if Reporter.Fill() then
            OnDatabaseInsert := OnDatabaseInsert;
    end;
}

table 72034 "NB Product Item"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 72027 "NB Product Item API"
{
    APIGroup = 'nb';
    APIPublisher = 'nb9977';
    APIVersion = 'v1.0';
    DelayedInsert = true;
    EntityName = 'productItem';
    EntitySetName = 'productItems';
    PageType = API;
    SourceTable = "NB Product Item";

    layout
    {
        area(Content)
        {
            field(number; Rec."No.") { }
        }
    }
}

// Page Metadata in the install of the higher app: the lower app installed before it.
codeunit 72035 "NB Product Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        PageMetadata: Record "Page Metadata";
        L: Record "NB Core Install Log";
    begin
        L.Name := 'product sees earlier page';
        L.Value := Format(PageMetadata.Get(72005));
        L.Insert();
        L.Name := 'product sees own page';
        L.Value := Format(PageMetadata.Get(72027));
        L.Insert();
    end;
}

