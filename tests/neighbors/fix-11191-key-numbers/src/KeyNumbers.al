// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/recordref/recordref-currentkeyindex-method
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-obsoletestate-property
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-tabletype-property
// Scope: in-scope
// Fixtures used: own tables 76440-76452, table extensions 76445 and 76446; test codeunit 76440.
// local object: where the Removed keys are declared and the TableType are what the tests measure.
// Probe (AL Runner issue 11191 and the read number of RecordRef.CurrentKeyIndex): the number RecordRef.CurrentKeyIndex()
//   reads for each key of a table with Removed keys (first, in the middle, last, twice, declared by an extension, next to
//   disabled keys, keys with the same first field), on stored and temporary records, after CurrentKeyIndex(i) and after
//   Record.SetCurrentKey with RecordRef.GetTable. And the keys of a table with TableType = Temporary, which has no SystemId key.
// BC versions: 27, 28, 29 by CI
// no Removed key (control)
table 76440 "LT RKN None"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
    }

    keys
    {
        key(PK; Id) { }
        key(KA; A) { }
        key(KB; B) { }
    }
}

// one Removed key first after the primary key
table 76441 "LT RKN Front1"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; X; Integer) { }
        field(3; A; Integer) { }
        field(4; B; Integer) { }
    }

    keys
    {
        key(PK; Id) { }
        key(KX; X) { ObsoleteState = Removed; ObsoleteReason = 'removed'; ObsoleteTag = '1.0'; }
        key(KA; A) { }
        key(KB; B) { }
    }
}

// two Removed keys first after the primary key
table 76442 "LT RKN Front2"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; X; Integer) { }
        field(3; Y; Integer) { }
        field(4; A; Integer) { }
    }

    keys
    {
        key(PK; Id) { }
        key(KX; X) { ObsoleteState = Removed; ObsoleteReason = 'removed'; ObsoleteTag = '1.0'; }
        key(KY; Y) { ObsoleteState = Removed; ObsoleteReason = 'removed'; ObsoleteTag = '1.0'; }
        key(KA; A) { }
    }
}

// a key between two Removed keys
table 76443 "LT RKN Mid"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; X; Integer) { }
        field(3; A; Integer) { }
        field(4; Y; Integer) { }
        field(5; B; Integer) { }
    }

    keys
    {
        key(PK; Id) { }
        key(KX; X) { ObsoleteState = Removed; ObsoleteReason = 'removed'; ObsoleteTag = '1.0'; }
        key(KA; A) { }
        key(KY; Y) { ObsoleteState = Removed; ObsoleteReason = 'removed'; ObsoleteTag = '1.0'; }
        key(KB; B) { }
    }
}

// two Removed keys last
table 76444 "LT RKN End2"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; X; Integer) { }
        field(3; A; Integer) { }
        field(4; B; Integer) { }
        field(5; Y; Integer) { }
        field(6; Z; Integer) { }
    }

    keys
    {
        key(PK; Id) { }
        key(KX; X) { ObsoleteState = Removed; ObsoleteReason = 'removed'; ObsoleteTag = '1.0'; }
        key(KA; A) { }
        key(KB; B) { }
        key(KY; Y) { ObsoleteState = Removed; ObsoleteReason = 'removed'; ObsoleteTag = '1.0'; }
        key(KZ; Z) { ObsoleteState = Removed; ObsoleteReason = 'removed'; ObsoleteTag = '1.0'; }
    }
}

// the extension's Removed key last
table 76445 "LT RKN ExtEnd"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; X; Integer) { }
        field(3; A; Integer) { }
    }

    keys
    {
        key(PK; Id) { }
        key(KX; X) { ObsoleteState = Removed; ObsoleteReason = 'removed'; ObsoleteTag = '1.0'; }
        key(KA; A) { }
    }
}

tableextension 76445 "LT RKN ExtEnd Ext" extends "LT RKN ExtEnd"
{
    fields
    {
        field(76455; E1; Integer) { }
        field(76456; E2; Integer) { }
    }

    keys
    {
        key(EL; E1) { }
        key(ER; E2) { ObsoleteState = Removed; ObsoleteReason = 'removed'; ObsoleteTag = '1.0'; }
    }
}

// only the extension declares a Removed key
table 76446 "LT RKN ExtOnly"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
    }

    keys
    {
        key(PK; Id) { }
        key(KA; A) { }
        key(KB; B) { }
    }
}

tableextension 76446 "LT RKN ExtOnly Ext" extends "LT RKN ExtOnly"
{
    fields
    {
        field(76458; E1; Integer) { }
        field(76459; E2; Integer) { }
        field(76460; E3; Integer) { }
    }

    keys
    {
        key(ER; E1) { ObsoleteState = Removed; ObsoleteReason = 'removed'; ObsoleteTag = '1.0'; }
        key(EL; E2) { }
        key(EL2; E3) { }
    }
}

// keys with the same first field
table 76447 "LT RKN Same"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; X; Integer) { }
        field(3; A; Integer) { }
        field(4; B; Integer) { }
        field(5; Y; Integer) { }
        field(6; C; Integer) { }
    }

    keys
    {
        key(PK; Id) { }
        key(KX; X) { ObsoleteState = Removed; ObsoleteReason = 'removed'; ObsoleteTag = '1.0'; }
        key(KA; A) { }
        key(KAB; A, B) { }
        key(KY; Y) { ObsoleteState = Removed; ObsoleteReason = 'removed'; ObsoleteTag = '1.0'; }
        key(KAC; A, C) { }
    }
}

// a Removed key that starts with the field of the next key
table 76448 "LT RKN SameGone"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
    }

    keys
    {
        key(PK; Id) { }
        key(KGA; A, B) { ObsoleteState = Removed; ObsoleteReason = 'removed'; ObsoleteTag = '1.0'; }
        key(KA; A) { }
        key(KGB; B) { ObsoleteState = Removed; ObsoleteReason = 'removed'; ObsoleteTag = '1.0'; }
    }
}

// disabled keys, one of them Removed
table 76449 "LT RKN Dis"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; X; Integer) { }
        field(3; A; Integer) { }
        field(4; Y; Integer) { }
        field(5; B; Integer) { }
        field(6; C; Integer) { }
        field(7; D; Integer) { }
    }

    keys
    {
        key(PK; Id) { }
        key(KX; X) { ObsoleteState = Removed; ObsoleteReason = 'removed'; ObsoleteTag = '1.0'; }
        key(KA; A) { }
        key(KY; Y) { Enabled = false; ObsoleteState = Removed; ObsoleteReason = 'removed'; ObsoleteTag = '1.0'; }
        key(KB; B) { }
        key(KC; C) { Enabled = false; }
        key(KD; D) { }
    }
}

// TableType = Temporary, a Removed key first
table 76450 "LT RKN Temp"
{
    TableType = Temporary;
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; X; Integer) { }
        field(3; A; Integer) { }
        field(4; B; Integer) { }
    }

    keys
    {
        key(PK; Id) { }
        key(KX; X) { ObsoleteState = Removed; ObsoleteReason = 'removed'; ObsoleteTag = '1.0'; }
        key(KA; A) { }
        key(KB; B) { }
    }
}

// TableType = Temporary, a Removed key last
table 76451 "LT RKN TempEnd"
{
    TableType = Temporary;
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; X; Integer) { }
        field(3; A; Integer) { }
        field(4; Y; Integer) { }
    }

    keys
    {
        key(PK; Id) { }
        key(KX; X) { ObsoleteState = Removed; ObsoleteReason = 'removed'; ObsoleteTag = '1.0'; }
        key(KA; A) { }
        key(KY; Y) { ObsoleteState = Removed; ObsoleteReason = 'removed'; ObsoleteTag = '1.0'; }
    }
}

// TableType = Temporary, no Removed key
table 76452 "LT RKN TempNone"
{
    TableType = Temporary;
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
    }

    keys
    {
        key(PK; Id) { }
        key(KA; A) { }
    }
}

codeunit 76440 "LT RKN Key Numbers"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;
        NoActiveKeyErr: Label 'The %1 table does not have an active key at index %2.', Comment = '%1 = table name, %2 = key number', Locked = true;
        OutsideErr: Label 'Index was outside the bounds of the array.', Locked = true;

    [TryFunction]
    local procedure TrySelect(var RR: RecordRef; i: Integer)
    begin
        RR.CurrentKeyIndex(i);
    end;

    // 'C<KeyCount>:' and, for each i from 0 to KeyCount + 2, what CurrentKeyIndex() reads after CurrentKeyIndex(i): the number,
    // 'oob' for the array bounds error, 'nokey<n>' for the error that names key n.
    local procedure Walk(TableNo: Integer; Temp: Boolean): Text
    var
        RR: RecordRef;
        Out: Text;
        i: Integer;
        n: Integer;
    begin
        RR.Open(TableNo, Temp);
        Assert.AreEqual(1, RR.CurrentKeyIndex(), 'CurrentKeyIndex() after Open');
        Out := 'C' + Format(RR.KeyCount()) + ':';
        for i := 0 to RR.KeyCount() + 2 do
            if TrySelect(RR, i) then
                Out += ' ' + Format(RR.CurrentKeyIndex())
            else
                if GetLastErrorText() = OutsideErr then
                    Out += ' oob'
                else begin
                    for n := 0 to 12 do
                        if GetLastErrorText() = StrSubstNo(NoActiveKeyErr, RR.Name(), n) then
                            Out += ' nokey' + Format(n);
                    if not GetLastErrorText().StartsWith('The ') then
                        Out += ' ' + GetLastErrorText();
                end;
        exit(Out);
    end;

    local procedure KeyRows(TableNo: Integer): Text
    var
        KeyRow: Record "Key";
        Found: Text;
    begin
        KeyRow.SetRange(TableNo, TableNo);
        if KeyRow.FindSet() then
            repeat
                Found += StrSubstNo('[%1;%2]', KeyRow."No.", KeyRow."Key");
            until KeyRow.Next() = 0;
        exit(Found);
    end;

    [Test]
    procedure Stored_None()
    begin
        Assert.AreEqual('C4: nokey0 1 2 3 4 nokey5 nokey6', Walk(Database::"LT RKN None", false), 'KeyCount and what CurrentKeyIndex() reads after CurrentKeyIndex(0 .. KeyCount + 2)');
    end;

    [Test]
    procedure Stored_Front1()
    begin
        Assert.AreEqual('C4: oob 1 2 3 5 oob oob', Walk(Database::"LT RKN Front1", false), 'KeyCount and what CurrentKeyIndex() reads after CurrentKeyIndex(0 .. KeyCount + 2)');
    end;

    [Test]
    procedure Stored_Front2()
    begin
        Assert.AreEqual('C3: oob 1 2 5 oob oob', Walk(Database::"LT RKN Front2", false), 'KeyCount and what CurrentKeyIndex() reads after CurrentKeyIndex(0 .. KeyCount + 2)');
    end;

    [Test]
    procedure Stored_Mid()
    begin
        Assert.AreEqual('C4: oob 1 3 3 6 oob oob', Walk(Database::"LT RKN Mid", false), 'KeyCount and what CurrentKeyIndex() reads after CurrentKeyIndex(0 .. KeyCount + 2)');
    end;

    [Test]
    procedure Stored_End2()
    begin
        Assert.AreEqual('C4: oob 1 2 4 7 oob oob', Walk(Database::"LT RKN End2", false), 'KeyCount and what CurrentKeyIndex() reads after CurrentKeyIndex(0 .. KeyCount + 2)');
    end;

    [Test]
    procedure Stored_ExtEnd()
    begin
        Assert.AreEqual('C4: oob 1 2 4 6 oob oob', Walk(Database::"LT RKN ExtEnd", false), 'KeyCount and what CurrentKeyIndex() reads after CurrentKeyIndex(0 .. KeyCount + 2)');
    end;

    [Test]
    procedure Stored_ExtOnly()
    begin
        Assert.AreEqual('C6: oob 1 2 3 4 5 7 oob oob', Walk(Database::"LT RKN ExtOnly", false), 'KeyCount and what CurrentKeyIndex() reads after CurrentKeyIndex(0 .. KeyCount + 2)');
    end;

    [Test]
    procedure Stored_Same()
    begin
        Assert.AreEqual('C5: oob 1 2 4 4 7 oob oob', Walk(Database::"LT RKN Same", false), 'KeyCount and what CurrentKeyIndex() reads after CurrentKeyIndex(0 .. KeyCount + 2)');
    end;

    [Test]
    procedure Stored_SameGone()
    begin
        Assert.AreEqual('C3: oob 1 3 5 oob oob', Walk(Database::"LT RKN SameGone", false), 'KeyCount and what CurrentKeyIndex() reads after CurrentKeyIndex(0 .. KeyCount + 2)');
    end;

    [Test]
    procedure Stored_Dis()
    begin
        Assert.AreEqual('C6: oob 1 3 3 nokey6 5 8 oob oob', Walk(Database::"LT RKN Dis", false), 'KeyCount and what CurrentKeyIndex() reads after CurrentKeyIndex(0 .. KeyCount + 2)');
    end;

    [Test]
    procedure Stored_Temp()
    begin
        Assert.AreEqual('C3: oob 1 2 4 oob oob', Walk(Database::"LT RKN Temp", false), 'KeyCount and what CurrentKeyIndex() reads after CurrentKeyIndex(0 .. KeyCount + 2)');
    end;

    [Test]
    procedure Stored_TempEnd()
    begin
        Assert.AreEqual('C2: oob 1 3 oob oob', Walk(Database::"LT RKN TempEnd", false), 'KeyCount and what CurrentKeyIndex() reads after CurrentKeyIndex(0 .. KeyCount + 2)');
    end;

    [Test]
    procedure Stored_TempNone()
    begin
        Assert.AreEqual('C2: nokey0 1 2 nokey3 nokey4', Walk(Database::"LT RKN TempNone", false), 'KeyCount and what CurrentKeyIndex() reads after CurrentKeyIndex(0 .. KeyCount + 2)');
    end;

    [Test]
    procedure TemporaryOpen_None()
    begin
        Assert.AreEqual('C4: nokey0 1 2 3 4 nokey5 nokey6', Walk(Database::"LT RKN None", true), 'KeyCount and what CurrentKeyIndex() reads after CurrentKeyIndex(0 .. KeyCount + 2)');
    end;

    [Test]
    procedure TemporaryOpen_Front1()
    begin
        Assert.AreEqual('C4: oob 1 2 3 5 oob oob', Walk(Database::"LT RKN Front1", true), 'KeyCount and what CurrentKeyIndex() reads after CurrentKeyIndex(0 .. KeyCount + 2)');
    end;

    [Test]
    procedure TemporaryOpen_Mid()
    begin
        Assert.AreEqual('C4: oob 1 3 3 6 oob oob', Walk(Database::"LT RKN Mid", true), 'KeyCount and what CurrentKeyIndex() reads after CurrentKeyIndex(0 .. KeyCount + 2)');
    end;

    [Test]
    procedure TemporaryOpen_Dis()
    begin
        Assert.AreEqual('C6: oob 1 3 3 nokey6 5 8 oob oob', Walk(Database::"LT RKN Dis", true), 'KeyCount and what CurrentKeyIndex() reads after CurrentKeyIndex(0 .. KeyCount + 2)');
    end;

    [Test]
    procedure TemporaryOpen_Temp()
    begin
        Assert.AreEqual('C3: oob 1 2 4 oob oob', Walk(Database::"LT RKN Temp", true), 'KeyCount and what CurrentKeyIndex() reads after CurrentKeyIndex(0 .. KeyCount + 2)');
    end;

    [Test]
    procedure GetTable_None()
    var
        Row: Record "LT RKN None";
        RR: RecordRef;
        Out: Text;
    begin
        Row.SetCurrentKey(Id);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(A);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(B);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(B, A);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(SystemId);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Assert.AreEqual('1 2 3 -1 4 ', Out, 'CurrentKeyIndex() after SetCurrentKey of Id | A | B | B, A | SystemId');
        Assert.AreEqual(false, RR.IsTemporary(), 'IsTemporary');
    end;

    [Test]
    procedure GetTableTemporary_None()
    var
        Row: Record "LT RKN None" temporary;
        RR: RecordRef;
        Out: Text;
    begin
        Row.SetCurrentKey(Id);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(A);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(B);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(B, A);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(SystemId);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Assert.AreEqual('1 2 3 -1 4 ', Out, 'CurrentKeyIndex() after SetCurrentKey of Id | A | B | B, A | SystemId');
        Assert.AreEqual(true, RR.IsTemporary(), 'IsTemporary');
    end;

    [Test]
    procedure GetTable_Front1()
    var
        Row: Record "LT RKN Front1";
        RR: RecordRef;
        Out: Text;
    begin
        Row.SetCurrentKey(Id);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(A);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(B);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(B, A);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(X);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(SystemId);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Assert.AreEqual('1 2 3 -1 -1 5 ', Out, 'CurrentKeyIndex() after SetCurrentKey of Id | A | B | B, A | X | SystemId');
        Assert.AreEqual(false, RR.IsTemporary(), 'IsTemporary');
    end;

    [Test]
    procedure GetTable_Mid()
    var
        Row: Record "LT RKN Mid";
        RR: RecordRef;
        Out: Text;
    begin
        Row.SetCurrentKey(Id);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(A);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(B);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(Y);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(SystemId);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Assert.AreEqual('1 3 3 -1 6 ', Out, 'CurrentKeyIndex() after SetCurrentKey of Id | A | B | Y | SystemId');
        Assert.AreEqual(false, RR.IsTemporary(), 'IsTemporary');
    end;

    [Test]
    procedure GetTableTemporary_Mid()
    var
        Row: Record "LT RKN Mid" temporary;
        RR: RecordRef;
        Out: Text;
    begin
        Row.SetCurrentKey(Id);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(A);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(B);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(Y);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(SystemId);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Assert.AreEqual('1 3 3 -1 6 ', Out, 'CurrentKeyIndex() after SetCurrentKey of Id | A | B | Y | SystemId');
        Assert.AreEqual(true, RR.IsTemporary(), 'IsTemporary');
    end;

    [Test]
    procedure GetTable_End2()
    var
        Row: Record "LT RKN End2";
        RR: RecordRef;
        Out: Text;
    begin
        Row.SetCurrentKey(A);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(B);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(Z);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(SystemId);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Assert.AreEqual('2 4 -1 7 ', Out, 'CurrentKeyIndex() after SetCurrentKey of A | B | Z | SystemId');
        Assert.AreEqual(false, RR.IsTemporary(), 'IsTemporary');
    end;

    [Test]
    procedure GetTable_ExtEnd()
    var
        Row: Record "LT RKN ExtEnd";
        RR: RecordRef;
        Out: Text;
    begin
        Row.SetCurrentKey(A);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(E1);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(E2);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(SystemId);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Assert.AreEqual('2 4 -1 6 ', Out, 'CurrentKeyIndex() after SetCurrentKey of A | E1 | E2 | SystemId');
        Assert.AreEqual(false, RR.IsTemporary(), 'IsTemporary');
    end;

    [Test]
    procedure GetTable_ExtOnly()
    var
        Row: Record "LT RKN ExtOnly";
        RR: RecordRef;
        Out: Text;
    begin
        Row.SetCurrentKey(A);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(B);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(E2);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(E3);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(E1);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(SystemId);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Assert.AreEqual('2 3 4 5 -1 7 ', Out, 'CurrentKeyIndex() after SetCurrentKey of A | B | E2 | E3 | E1 | SystemId');
        Assert.AreEqual(false, RR.IsTemporary(), 'IsTemporary');
    end;

    [Test]
    procedure GetTable_Same()
    var
        Row: Record "LT RKN Same";
        RR: RecordRef;
        Out: Text;
    begin
        Row.SetCurrentKey(A);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(A, B);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(A, C);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(A, B, C);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(B);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(SystemId);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Assert.AreEqual('2 4 4 -1 -1 7 ', Out, 'CurrentKeyIndex() after SetCurrentKey of A | A, B | A, C | A, B, C | B | SystemId');
        Assert.AreEqual(false, RR.IsTemporary(), 'IsTemporary');
    end;

    [Test]
    procedure GetTable_SameGone()
    var
        Row: Record "LT RKN SameGone";
        RR: RecordRef;
        Out: Text;
    begin
        Row.SetCurrentKey(A);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(B);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(SystemId);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Assert.AreEqual('3 -1 5 ', Out, 'CurrentKeyIndex() after SetCurrentKey of A | B | SystemId');
        Assert.AreEqual(false, RR.IsTemporary(), 'IsTemporary');
    end;

    [Test]
    procedure GetTable_Dis()
    var
        Row: Record "LT RKN Dis";
        RR: RecordRef;
        Out: Text;
    begin
        Row.SetCurrentKey(A);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(B);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(C);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(D);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(Y);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(SystemId);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Assert.AreEqual('3 3 -1 5 -1 8 ', Out, 'CurrentKeyIndex() after SetCurrentKey of A | B | C | D | Y | SystemId');
        Assert.AreEqual(false, RR.IsTemporary(), 'IsTemporary');
    end;

    [Test]
    procedure GetTableTemporary_Dis()
    var
        Row: Record "LT RKN Dis" temporary;
        RR: RecordRef;
        Out: Text;
    begin
        Row.SetCurrentKey(A);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(B);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(C);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(D);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(Y);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(SystemId);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Assert.AreEqual('3 3 -1 5 -1 8 ', Out, 'CurrentKeyIndex() after SetCurrentKey of A | B | C | D | Y | SystemId');
        Assert.AreEqual(true, RR.IsTemporary(), 'IsTemporary');
    end;

    [Test]
    procedure GetTable_Temp()
    var
        Row: Record "LT RKN Temp";
        RR: RecordRef;
        Out: Text;
    begin
        Row.SetCurrentKey(Id);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(A);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(B);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(X);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(SystemId);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Assert.AreEqual('1 2 4 -1 -1 ', Out, 'CurrentKeyIndex() after SetCurrentKey of Id | A | B | X | SystemId');
        Assert.AreEqual(true, RR.IsTemporary(), 'IsTemporary');
    end;

    [Test]
    procedure GetTable_TempEnd()
    var
        Row: Record "LT RKN TempEnd";
        RR: RecordRef;
        Out: Text;
    begin
        Row.SetCurrentKey(Id);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(A);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(Y);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Row.SetCurrentKey(SystemId);
        RR.GetTable(Row);
        Out += Format(RR.CurrentKeyIndex()) + ' ';
        Assert.AreEqual('1 3 -1 -1 ', Out, 'CurrentKeyIndex() after SetCurrentKey of Id | A | Y | SystemId');
        Assert.AreEqual(true, RR.IsTemporary(), 'IsTemporary');
    end;

    [Test]
    procedure TemporaryTable_KeyTableHasNoSystemIdRow()
    begin
        Assert.AreEqual('[1;Id][2;A]', KeyRows(Database::"LT RKN TempNone"), 'TableType = Temporary, no Removed key');
        Assert.AreEqual('[1;Id][2;X][3;A][4;B]', KeyRows(Database::"LT RKN Temp"), 'TableType = Temporary, a Removed key first');
        Assert.AreEqual('[1;Id][2;A][3;B][4;$systemId]', KeyRows(Database::"LT RKN None"), 'a normal table (control)');
    end;

    [Test]
    procedure TemporaryTable_KeyIndexPastTheDeclaredKeysRaises()
    var
        RR: RecordRef;
        KR: KeyRef;
    begin
        RR.Open(Database::"LT RKN TempNone");
        Assert.AreEqual(2, RR.KeyCount(), 'KeyCount()');
        KR := RR.KeyIndex(2);
        Assert.AreEqual('A', KR.FieldIndex(1).Name(), 'the last key');
        asserterror KR := RR.KeyIndex(3);
        Assert.AreNotEqual('', GetLastErrorText(), 'KeyIndex(3) raises');
    end;
}
