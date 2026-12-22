table 71120 "Chk RK Middle"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Gone; Integer) { }
        field(3; Weight; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(GoneKey; Gone) { ObsoleteState = Removed; ObsoleteReason = 'gone'; }
        key(WeightKey; Weight) { }
    }
}

table 71121 "Chk RK Last"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Gone; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(GoneKey; Gone) { ObsoleteState = Removed; ObsoleteReason = 'gone'; }
    }
}

table 71122 "Chk RK Two"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; C; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(AKey; A) { ObsoleteState = Removed; ObsoleteReason = 'gone'; }
        key(BKey; B) { }
        key(CKey; C, A) { ObsoleteState = Removed; ObsoleteReason = 'gone'; }
    }
}

table 71124 "Chk RK Ext Base"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Gone; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

tableextension 71120 "Chk RK Ext" extends "Chk RK Ext Base"
{
    fields
    {
        field(71120; ExtGone; Integer) { }
    }
    keys
    {
        key(ExtGoneKey; ExtGone) { ObsoleteState = Removed; ObsoleteReason = 'gone'; }
    }
}

table 71125 "Chk RK Pending"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Old; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(OldKey; Old) { ObsoleteState = Pending; ObsoleteReason = 'old'; ObsoleteTag = '1.0'; }
    }
}

table 71126 "Chk RK Props"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Off; Integer) { }
        field(3; Sum; Integer) { }
        field(4; Uni; Integer) { }
        field(5; Amt; Decimal) { }
        field(6; Old; Integer) { ObsoleteState = Removed; ObsoleteReason = 'gone'; }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(OffKey; Off) { ObsoleteState = Removed; ObsoleteReason = 'gone'; Enabled = false; }
        key(SumKey; Sum) { ObsoleteState = Removed; ObsoleteReason = 'gone'; SumIndexFields = Amt; }
        key(UniKey; Uni) { ObsoleteState = Removed; ObsoleteReason = 'gone'; Unique = true; }
        key(OldKey; old, id) { ObsoleteState = Removed; ObsoleteReason = 'gone'; }
    }
}

table 71127 "Chk RK Crm"
{
    TableType = ExternalSQL;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Gone; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(GoneKey; Gone) { ObsoleteState = Removed; ObsoleteReason = 'gone'; }
    }
}

table 71128 "Chk RK No Keys"
{
    fields
    {
        field(1; Id; Integer) { }
    }
}

tableextension 71121 "Chk RK No Keys Ext" extends "Chk RK No Keys"
{
    fields
    {
        field(71120; ExtGone; Integer) { }
    }
    keys
    {
        key(ExtGoneKey; ExtGone) { ObsoleteState = Removed; ObsoleteReason = 'gone'; }
    }
}

codeunit 71120 "Chk Removed Key Row"
{
    Subtype = Test;

    local procedure Rows(TableNo: Integer): Text
    var
        KeyRow: Record "Key";
        Found: Text;
    begin
        KeyRow.SetRange(TableNo, TableNo);
        if KeyRow.FindSet() then
            repeat
                Found += Format(KeyRow."No.") + '=' + KeyRow."Key" + ';';
            until KeyRow.Next() = 0;
        exit(Found);
    end;

    local procedure Check(Expected: Text; TableNo: Integer)
    begin
        if Rows(TableNo) <> Expected then
            Error('expected %1 but the rows are %2', Expected, Rows(TableNo));
    end;

    [Test]
    procedure RemovedMiddle_HasRowInDeclarationOrder()
    begin
        Check('1=Id;2=Gone;3=Weight;4=$systemId;', Database::"Chk RK Middle");
    end;

    [Test]
    procedure RemovedMiddle_KeyCountIgnoresIt()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"Chk RK Middle");
        if RR.KeyCount() <> 2 then
            Error('KeyCount %1', RR.KeyCount());
    end;

    [Test]
    procedure RemovedMiddle_EnabledIsYes()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.SetRange(TableNo, Database::"Chk RK Middle");
        KeyRow.SetRange("Key", 'Gone');
        KeyRow.FindFirst();
        if not KeyRow.Enabled then
            Error('Enabled is No');
    end;

    [Test]
    procedure RemovedLast_HasRow()
    begin
        Check('1=Id;2=Gone;3=$systemId;', Database::"Chk RK Last");
    end;

    [Test]
    procedure TwoRemoved_NumberedInDeclarationOrder()
    begin
        Check('1=Id;2=A;3=B;4=C,A;5=$systemId;', Database::"Chk RK Two");
    end;

    [Test]
    procedure RemovedExtensionKey_HasRow()
    begin
        Check('1=Id;2=ExtGone;3=$systemId;', Database::"Chk RK Ext Base");
    end;

    [Test]
    procedure PendingKey_KeepsItsRow()
    begin
        Check('1=Id;2=Old;3=$systemId;', Database::"Chk RK Pending");
    end;

    [Test]
    procedure DeclaredProperties_AreOnTheRow()
    var
        KeyRow: Record "Key";
        Found: Text;
    begin
        KeyRow.SetRange(TableNo, Database::"Chk RK Props");
        if KeyRow.FindSet() then
            repeat
                Found += StrSubstNo('%1:%2:%3:%4:%5;', KeyRow."Key", Format(KeyRow.Enabled, 0, 2), KeyRow.SumIndexFields,
                    Format(KeyRow.MaintainSIFTIndex, 0, 2), Format(KeyRow.Unique, 0, 2));
            until KeyRow.Next() = 0;
        if Found <> 'Id:1::0:0;Off:0::0:0;Sum:1:Amt:1:0;Uni:1::0:1;Old,Id:1::0:0;$systemId:1::0:1;' then
            Error('rows %1', Found);
    end;

    [Test]
    procedure OtherTableType_KeepsNoRow()
    begin
        Check('1=Id;2=$systemId;', Database::"Chk RK Crm");
    end;

    [Test]
    procedure RemovedExtensionKeyOfATableWithoutKeys_KeepsNoRow()
    begin
        Check('1=Id;2=$systemId;', Database::"Chk RK No Keys");
    end;
}
