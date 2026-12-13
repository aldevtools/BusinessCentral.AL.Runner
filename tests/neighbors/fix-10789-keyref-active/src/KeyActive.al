table 71110 "Chk Key Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Plain; Integer) { }
        field(3; Off; Integer) { }
        field(4; OffTwo; Integer) { }
        field(5; OffWithSum; Integer) { }
        field(6; Amount; Decimal) { }
        field(7; OnExplicit; Integer) { }
        field(8; ExtOff; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(PlainKey; Plain) { }
        key(OffKey; Off) { Enabled = false; }
        key(OffTwoKey; OffTwo, Plain) { Enabled = false; }
        key(OffSumKey; OffWithSum) { Enabled = false; SumIndexFields = Amount; }
        key(OnKey; OnExplicit) { Enabled = true; }
    }
}

tableextension 71110 "Chk Key Row Ext" extends "Chk Key Row"
{
    keys
    {
        key(ExtOffKey; ExtOff) { Enabled = false; }
    }
}

codeunit 71110 "Chk KeyRef Active"
{
    Subtype = Test;

    local procedure ActiveOf(KeyNo: Integer; Temp: Boolean): Boolean
    var
        Row: Record "Chk Key Row" temporary;
        RR: RecordRef;
    begin
        if Temp then
            RR.GetTable(Row)
        else
            RR.Open(Database::"Chk Key Row");
        exit(RR.KeyIndex(KeyNo).Active());
    end;

    [Test]
    procedure PlainKey_IsActive()
    begin
        if not ActiveOf(2, false) then
            Error('plain key not active');
    end;

    [Test]
    procedure DisabledKey_IsNotActive()
    begin
        if ActiveOf(3, false) then
            Error('disabled key active');
    end;

    [Test]
    procedure DisabledTwoFieldKey_IsNotActive()
    begin
        if ActiveOf(4, false) then
            Error('two field disabled key active');
    end;

    [Test]
    procedure DisabledKeyWithSumIndex_MainsAnswer()
    begin
        if not ActiveOf(5, false) then
            Error('disabled key with SumIndexFields not active (main)');
    end;

    [Test]
    procedure ExplicitEnabledTrue_IsActive()
    begin
        if not ActiveOf(6, false) then
            Error('Enabled = true key not active');
    end;

    [Test]
    procedure DisabledExtensionKey_IsNotActive()
    begin
        if ActiveOf(7, false) then
            Error('disabled extension key active');
    end;

    [Test]
    procedure PrimaryKey_IsActive()
    begin
        if not ActiveOf(1, false) then
            Error('primary key not active');
    end;

    [Test]
    procedure SystemIdKey_IsActive()
    begin
        if not ActiveOf(8, false) then
            Error('SystemId key not active');
    end;

    [Test]
    procedure DisabledKey_TemporaryRecordRef_IsNotActive()
    begin
        if ActiveOf(3, true) then
            Error('disabled key of a temporary RecordRef active');
    end;

    [Test]
    procedure DisabledKey_StillCountedAndListed()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"Chk Key Row");
        if RR.KeyCount() <> 8 then
            Error('KeyCount %1', RR.KeyCount());
        if RR.KeyIndex(3).FieldCount() <> 1 then
            Error('FieldCount');
        if RR.KeyIndex(3).FieldIndex(1).Name() <> 'Off' then
            Error('FieldIndex');
    end;
}

tableextension 71111 "Chk Dep Row Ext" extends "Chk Dep Row"
{
    fields
    {
        field(3; ExtDepOff; Integer) { }
    }
    keys
    {
        key(ExtDepOffKey; ExtDepOff) { Enabled = false; }
    }
}

codeunit 71111 "Chk KeyRef Active Dep"
{
    Subtype = Test;

    [Test]
    procedure DependencyTableDisabledKey_MainsAnswer()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"Chk Dep Row");
        if not RR.KeyIndex(2).Active() then
            Error('disabled key of a dependency table not active (main)');
    end;

    [Test]
    procedure ExtensionOfDependencyTable_MainsAnswer()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"Chk Dep Row");
        if not RR.KeyIndex(3).Active() then
            Error('disabled key of an extension of a dependency table not active (main)');
    end;
}
