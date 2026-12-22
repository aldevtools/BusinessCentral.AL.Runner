table 71119 "Chk Current Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Off; Integer) { }
        field(3; OffSum; Integer) { }
        field(4; OffUnique; Integer) { }
        field(5; On; Integer) { }
        field(6; Amount; Decimal) { }
        field(7; OffPending; Integer) { }
        field(8; OffPendingBare; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(OffKey; Off) { Enabled = false; }
        key(OffSumKey; OffSum) { Enabled = false; SumIndexFields = Amount; }
        key(OffUniqueKey; OffUnique) { Enabled = false; Unique = true; }
        key(OnKey; On) { }
        key(OffPendingKey; OffPending) { Enabled = false; ObsoleteState = Pending; ObsoleteReason = 'r'; ObsoleteTag = '1.0'; }
        key(OffPendingBareKey; OffPendingBare) { Enabled = false; ObsoleteState = Pending; }
    }
}

codeunit 71113 "Chk Current Key Index"
{
    Subtype = Test;

    // Served: raises, the current key stays.
    [Test]
    procedure CurrentKeyIndex_DisabledKey_Raises()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"Chk Current Row");
        asserterror RR.CurrentKeyIndex(2);
        if GetLastErrorCode() <> 'DB:KeyNotFound' then
            Error('code %1', GetLastErrorCode());
        if RR.CurrentKeyIndex() <> 1 then
            Error('current key index %1', RR.CurrentKeyIndex());
    end;

    // Served: the disabled key set on the record reads -1 after GetTable; CurrentKey still names it.
    [Test]
    procedure SetCurrentKey_DisabledKey_IndexIsMinusOne()
    var
        Row: Record "Chk Current Row";
        RR: RecordRef;
    begin
        Row.SetCurrentKey(Off);
        RR.GetTable(Row);
        if RR.CurrentKeyIndex() <> -1 then
            Error('index %1', RR.CurrentKeyIndex());
        if RR.CurrentKey() <> 'Off' then
            Error('key %1', RR.CurrentKey());
    end;

    // Control: an enabled key.
    [Test]
    procedure CurrentKeyIndex_EnabledKey_Selects()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"Chk Current Row");
        if RR.CurrentKeyIndex(5) <> 5 then
            Error('not selected');
    end;

    // Served: a temporary record.
    [Test]
    procedure CurrentKeyIndex_DisabledKey_Temporary_Raises()
    var
        Row: Record "Chk Current Row" temporary;
        RR: RecordRef;
    begin
        RR.GetTable(Row);
        asserterror RR.CurrentKeyIndex(2);
        if GetLastErrorCode() <> 'DB:KeyNotFound' then
            Error('code %1', GetLastErrorCode());
    end;

    // Served: a disabled key with SumIndexFields.
    [Test]
    procedure CurrentKeyIndex_DisabledSumKey_Raises()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"Chk Current Row");
        asserterror RR.CurrentKeyIndex(3);
        if GetLastErrorCode() <> 'DB:KeyNotFound' then
            Error('code %1', GetLastErrorCode());
    end;

    // Served: a disabled key with Unique.
    [Test]
    procedure CurrentKeyIndex_DisabledUniqueKey_Raises()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"Chk Current Row");
        asserterror RR.CurrentKeyIndex(4);
        if GetLastErrorCode() <> 'DB:KeyNotFound' then
            Error('code %1', GetLastErrorCode());
    end;

    // Neighbor: KeyRef.Active of the disabled Unique key is served by Active (PropertyKeys_Open key 3).
    [Test]
    procedure DisabledUniqueKey_IsNotActive()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"Chk Current Row");
        if RR.KeyIndex(4).Active() then
            Error('disabled unique key active');
    end;

    // Served: the Pending key with its reason and tag (PropertyKeys_Open key 4).
    [Test]
    procedure DisabledPendingKey_IsNotActive()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"Chk Current Row");
        if RR.KeyIndex(6).Active() then
            Error('disabled pending key active');
    end;

    // Served: SetView on the disabled key's field reads -1.
    [Test]
    procedure SetView_DisabledKey_IndexIsMinusOne()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"Chk Current Row");
        RR.SetView('SORTING(Off)');
        if RR.CurrentKeyIndex() <> -1 then
            Error('index %1', RR.CurrentKeyIndex());
    end;

    // Neighbor: Pending without reason and tag is not the measured property set: main's answer.
    [Test]
    procedure DisabledPendingKeyBare_MainsAnswer()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"Chk Current Row");
        if not RR.KeyIndex(7).Active() then
            Error('bare pending key not active (main)');
    end;
}
