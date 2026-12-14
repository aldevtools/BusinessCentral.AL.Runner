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

table 71123 "Chk RK First"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Gone; Integer) { }
    }
    keys
    {
        key(GoneKey; Gone) { ObsoleteState = Removed; ObsoleteReason = 'gone'; }
        key(PK; Id) { Clustered = true; }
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
    procedure RemovedFirst_RefusedNotMeasured()
    begin
        Check('1=Gone;2=Id;3=$systemId;', Database::"Chk RK First");
    end;

    [Test]
    procedure RemovedExtensionKey_HasNoRow()
    begin
        Check('1=Id;2=$systemId;', Database::"Chk RK Ext Base");
    end;

    [Test]
    procedure PendingKey_KeepsItsRow()
    begin
        Check('1=Id;2=Old;3=$systemId;', Database::"Chk RK Pending");
    end;
}
