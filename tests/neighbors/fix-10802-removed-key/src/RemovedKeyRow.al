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

table 71123 "Chk RK Sift"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; C; Integer) { }
        field(5; D; Integer) { }
        field(6; E; Integer) { }
        field(7; Amt; Decimal) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ROff; A) { Enabled = false; SumIndexFields = Amt; ObsoleteState = Removed; ObsoleteReason = 'gone'; }
        key(LOff; B) { Enabled = false; SumIndexFields = Amt; }
        key(LOffSift; C) { Enabled = false; SumIndexFields = Amt; MaintainSIFTIndex = true; }
        key(LOffPend; D) { Enabled = false; SumIndexFields = Amt; ObsoleteState = Pending; ObsoleteReason = 'r'; ObsoleteTag = '1.0'; }
        key(LOn; E) { Enabled = true; SumIndexFields = Amt; }
    }
}

table 71129 "Chk RK Sift Temp"
{
    TableType = Temporary;

    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; Amt; Decimal) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(LOff; A) { Enabled = false; SumIndexFields = Amt; }
    }
}

table 71300 "Chk RK Twice"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

tableextension 71311 "Chk RK B Ext" extends "Chk RK Twice"
{
    fields
    {
        field(71311; Gone; Integer) { }
        field(71312; Live; Integer) { }
    }
    keys
    {
        key(GoneKey; Gone) { ObsoleteState = Removed; ObsoleteReason = 'gone'; }
        key(LiveKey; Live) { }
    }
}

tableextension 71310 "Chk RK A Ext" extends "Chk RK Twice"
{
    fields
    {
        field(71313; Gone2; Integer) { }
        field(71314; Live2; Integer) { }
    }
    keys
    {
        key(Gone2Key; Gone2) { ObsoleteState = Removed; ObsoleteReason = 'gone'; }
        key(Live2Key; Live2) { }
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
    procedure RemovedExtensionKeyOfATableWithoutKeys_HasRowAfterThePrimaryKey()
    begin
        Check('1=Id;2=ExtGone;3=$systemId;', Database::"Chk RK No Keys");
    end;

    [Test]
    procedure TableWithoutKeys_LiveThenRemovedExtensionKey()
    begin
        Check('1=Id;2=ELive;3=EGone;4=$systemId;', Database::"Chk RK NK Live Gone");
    end;

    [Test]
    procedure TableWithoutKeys_LiveExtensionKey()
    begin
        Check('1=Id;2=ELive;3=$systemId;', Database::"Chk RK NK Live");
    end;

    [Test]
    procedure TableWithoutKeys_KeyIndexOneIsThePrimaryKey()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"Chk RK NK Live");
        if RR.KeyIndex(1).FieldIndex(1).Name() <> 'Id' then
            Error('KeyIndex 1 is %1', RR.KeyIndex(1).FieldIndex(1).Name());
    end;

    [Test]
    procedure ExtensionsInTwoFiles_KeysComeInPathOrder()
    begin
        Check('1=Id;2=QGone;3=QLive;4=PGone;5=PLive;6=$systemId;', Database::"Chk RK Paths");
    end;

    [Test]
    procedure ExtensionsInTwoFiles_KeyIndexFollowsPathOrder()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"Chk RK Paths");
        if RR.KeyIndex(2).FieldIndex(1).Name() <> 'QLive' then
            Error('KeyIndex 2 is %1', RR.KeyIndex(2).FieldIndex(1).Name());
    end;

    local procedure SiftFlags(TableNo: Integer): Text
    var
        KeyRow: Record "Key";
        Found: Text;
    begin
        KeyRow.SetRange(TableNo, TableNo);
        if KeyRow.FindSet() then
            repeat
                Found += Format(KeyRow.MaintainSIFTIndex, 0, 2);
            until KeyRow.Next() = 0;
        exit(Found);
    end;

    [Test]
    procedure DisabledSumKeys_SiftIsNo()
    begin
        if SiftFlags(Database::"Chk RK Sift") <> '0000010' then
            Error('flags %1', SiftFlags(Database::"Chk RK Sift"));
    end;

    [Test]
    procedure DisabledSumKeyOfATemporaryTable_SiftIsNo()
    begin
        if SiftFlags(Database::"Chk RK Sift Temp") <> '000' then
            Error('flags %1', SiftFlags(Database::"Chk RK Sift Temp"));
    end;

    [Test]
    procedure FilterOnSift_FindsOnlyTheEnabledSumKey()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.SetRange(TableNo, Database::"Chk RK Sift");
        KeyRow.SetRange(MaintainSIFTIndex, true);
        if KeyRow.Count() <> 1 then
            Error('rows %1', KeyRow.Count());
    end;

    [Test]
    procedure TwoExtensionsOfOneApp_KeysComeInFileOrder()
    begin
        Check('1=Id;2=Gone;3=Live;4=Gone2;5=Live2;6=$systemId;', Database::"Chk RK Twice");
    end;
}
