table 71305 "Chk RK Rd Get"
{
    fields
    {
        field(1; Id; Integer) { }
    }
}

tableextension 71340 "Chk RK Rd Get Ext" extends "Chk RK Rd Get"
{
    fields
    {
        field(71420; ELive; Integer) { }
    }
    keys
    {
        key(ELiveKey; ELive) { }
    }
}

table 71306 "Chk RK Rd Dup"
{
    fields
    {
        field(1; Id; Integer) { }
    }
}

tableextension 71341 "Chk RK Rd Dup Ext" extends "Chk RK Rd Dup"
{
    fields
    {
        field(71421; ELive; Integer) { }
    }
    keys
    {
        key(ELiveKey; ELive) { }
    }
}

table 71307 "Chk RK Rd Order"
{
    fields
    {
        field(1; Id; Integer) { }
    }
}

tableextension 71342 "Chk RK Rd Order Ext" extends "Chk RK Rd Order"
{
    fields
    {
        field(71422; ELive; Integer) { }
    }
    keys
    {
        key(ELiveKey; ELive) { }
    }
}

table 71308 "Chk RK Rd SetKey"
{
    fields
    {
        field(1; Id; Integer) { }
    }
}

tableextension 71343 "Chk RK Rd SetKey Ext" extends "Chk RK Rd SetKey"
{
    fields
    {
        field(71423; ELive; Integer) { }
    }
    keys
    {
        key(ELiveKey; ELive) { }
    }
}

table 71309 "Chk RK Rd KeyNo"
{
    fields
    {
        field(1; Id; Integer) { }
    }
}

tableextension 71344 "Chk RK Rd KeyNo Ext" extends "Chk RK Rd KeyNo"
{
    fields
    {
        field(71424; ELive; Integer) { }
    }
    keys
    {
        key(ELiveKey; ELive) { }
    }
}

table 71310 "Chk RK Rd CalcCount"
{
    fields
    {
        field(1; Id; Integer) { }
    }
}

tableextension 71345 "Chk RK Rd CalcCount Ext" extends "Chk RK Rd CalcCount"
{
    fields
    {
        field(71425; ELive; Integer) { }
    }
    keys
    {
        key(ELiveKey; ELive) { }
    }
}

table 71311 "Chk RK Rd View"
{
    fields
    {
        field(1; Id; Integer) { }
    }
}

tableextension 71346 "Chk RK Rd View Ext" extends "Chk RK Rd View"
{
    fields
    {
        field(71426; ELive; Integer) { }
    }
    keys
    {
        key(ELiveKey; ELive) { }
    }
}

table 71312 "Chk RK Rd RefKey"
{
    fields
    {
        field(1; Id; Integer) { }
    }
}

tableextension 71347 "Chk RK Rd RefKey Ext" extends "Chk RK Rd RefKey"
{
    fields
    {
        field(71427; ELive; Integer) { }
    }
    keys
    {
        key(ELiveKey; ELive) { }
    }
}

table 71313 "Chk RK Rd Sift"
{
    fields
    {
        field(1; Id; Integer) { }
    }
}

tableextension 71348 "Chk RK Rd Sift Ext" extends "Chk RK Rd Sift"
{
    fields
    {
        field(71428; ELive; Integer) { }
        field(71408; Amount; Decimal) { }
    }
    keys
    {
        key(ELiveKey; ELive) { Enabled = false; SumIndexFields = Amount; }
    }
}

table 71314 "Chk RK Rd Host"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Rows; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("Chk RK Rd CalcCount" where(Id = field(Id)));
        }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 71123 "Chk Removed Key Readers"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Reader_Get_FindsByTheFirstField()
    var
        R: Record "Chk RK Rd Get";
    begin
        R.Id := 1;
        R.ELive := 5;
        R.Insert();
        if not R.Get(1) then
            Error('not found by Id');
    end;

    [Test]
    procedure Reader_Insert_SecondRowOfOneIdIsADuplicate()
    var
        R: Record "Chk RK Rd Dup";
    begin
        R.Id := 1;
        R.ELive := 5;
        R.Insert();
        R.ELive := 6;
        if R.Insert() then
            Error('a second row of Id 1 was stored');
    end;

    [Test]
    procedure Reader_DefaultOrder_IsByTheFirstField()
    var
        R: Record "Chk RK Rd Order";
    begin
        R.Id := 2;
        R.ELive := 1;
        R.Insert();
        R.Id := 1;
        R.ELive := 2;
        R.Insert();
        R.FindFirst();
        if R.Id <> 1 then
            Error('first Id is %1', R.Id);
    end;

    [Test]
    procedure Reader_SetCurrentKey_OnTheExtensionField()
    var
        R: Record "Chk RK Rd SetKey";
    begin
        R.Id := 1;
        R.ELive := 2;
        R.Insert();
        R.Id := 2;
        R.ELive := 1;
        R.Insert();
        R.SetCurrentKey(ELive);
        R.FindFirst();
        if R.Id <> 2 then
            Error('first Id is %1', R.Id);
    end;

    [Test]
    procedure Reader_CurrentKeyIndex_OfTheExtensionKeyIsTwo()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"Chk RK Rd KeyNo");
        RR.CurrentKeyIndex(2);
        if RR.CurrentKeyIndex() <> 2 then
            Error('CurrentKeyIndex is %1', RR.CurrentKeyIndex());
    end;

    [Test]
    procedure Reader_FlowFieldCountOverSuchATable()
    var
        R: Record "Chk RK Rd CalcCount";
        Host: Record "Chk RK Rd Host";
    begin
        R.Id := 1;
        R.ELive := 1;
        R.Insert();
        Host.Id := 1;
        Host.CalcFields(Rows);
        if Host.Rows <> 1 then
            Error('count is %1', Host.Rows);
    end;

    [Test]
    procedure Reader_SetView_SortingOnTheExtensionField()
    var
        R: Record "Chk RK Rd View";
    begin
        R.SetView('SORTING(ELive)');
        if R.CurrentKey() <> 'ELive' then
            Error('CurrentKey is %1', R.CurrentKey());
    end;

    [Test]
    procedure Reader_RecordRefCurrentKey_IsTheFirstField()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"Chk RK Rd RefKey");
        if RR.CurrentKey() <> 'Id' then
            Error('CurrentKey is %1', RR.CurrentKey());
    end;

    [Test]
    procedure DisabledSumKeyOfATableWithoutKeys_SiftIsNo()
    var
        KeyRec: Record "Key";
    begin
        KeyRec.Get(Database::"Chk RK Rd Sift", 2);
        if KeyRec.MaintainSIFTIndex then
            Error('MaintainSIFTIndex is Yes for %1', KeyRec."Key");
    end;
}
