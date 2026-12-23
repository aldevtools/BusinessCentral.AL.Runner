// The number of a key on a table with Removed keys, as measured on a local BC of the 28 series (runner PR 10803): a key is
// selected and read by its KeyIndex position; the SystemId key reads its Key table No.; a disabled key's error names its No.;
// an index outside the keys raises the array bounds error.
table 71111 "Chk Removed Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Gone; Integer) { }
        field(3; Live; Integer) { }
        field(4; OffClu; Integer) { }
        field(5; Gone2; Integer) { }
        field(6; Last; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = false; }
        key(GoneKey; Gone) { ObsoleteState = Removed; ObsoleteReason = 'r'; ObsoleteTag = '1.0'; }
        key(LiveKey; Live) { }
        key(OffCluKey; OffClu) { Enabled = false; Clustered = true; }
        key(Gone2Key; Gone2) { ObsoleteState = Removed; ObsoleteReason = 'r'; ObsoleteTag = '1.0'; }
        key(LastKey; Last) { }
    }
}

tableextension 71112 "Chk Dep Plain Ext" extends "Chk Dep Plain"
{
    fields
    {
        field(71112; ExtGone; Integer) { }
        field(71113; ExtOff; Integer) { }
        field(71114; ExtLive; Integer) { }
    }
    keys
    {
        key(ExtGoneKey; ExtGone) { ObsoleteState = Removed; ObsoleteReason = 'r'; ObsoleteTag = '1.0'; }
        key(ExtOffKey; ExtOff) { Enabled = false; }
        key(ExtLiveKey; ExtLive) { }
    }
}

codeunit 71116 "Chk Key Numbers"
{
    Subtype = Test;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;

    local procedure ExpectError(Code: Text; Message: Text)
    begin
        Check(GetLastErrorCode(), Code);
        Check(GetLastErrorText(), Message);
        ClearLastError();
    end;

    local procedure Select(var RR: RecordRef; Index: Integer): Text
    begin
        RR.CurrentKeyIndex(Index);
        exit(StrSubstNo('%1 %2', RR.CurrentKeyIndex(), RR.CurrentKey()));
    end;

    [Test]
    procedure RemovedKey_Active_DisabledClusteredKey()
    var
        RR: RecordRef;
        Flags: Text;
        i: Integer;
    begin
        RR.Open(Database::"Chk Removed Row");
        for i := 1 to RR.KeyCount() do
            Flags += Format(RR.KeyIndex(i).Active(), 0, 2);
        Check(Flags, '11011');
    end;

    [Test]
    procedure RemovedKey_DeclaredKeysByKeyIndexPosition()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"Chk Removed Row");
        Check(Select(RR, 2), '2 Live');
        Check(Select(RR, 4), '4 Last');
    end;

    [Test]
    procedure RemovedKey_SystemIdKeyReadsItsNumber()
    var
        Row: Record "Chk Removed Row";
        RR: RecordRef;
    begin
        RR.Open(Database::"Chk Removed Row");
        RR.CurrentKeyIndex(5);
        Check(Format(RR.CurrentKeyIndex()), '7');
        RR.Close();
        Row.SetCurrentKey(SystemId);
        RR.GetTable(Row);
        Check(Format(RR.CurrentKeyIndex()), '7');
    end;

    [Test]
    procedure RemovedKey_DisabledKeyErrorNamesItsNumber()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"Chk Removed Row");
        asserterror RR.CurrentKeyIndex(3);
        ExpectError('DB:KeyNotFound', 'The Chk Removed Row table does not have an active key at index 4.');
    end;

    [Test]
    procedure RemovedKey_OutsideTheKeys()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"Chk Removed Row");
        asserterror RR.CurrentKeyIndex(0);
        ExpectError('AL:IndexOutOfRange', 'Index was outside the bounds of the array.');
        asserterror RR.CurrentKeyIndex(6);
        ExpectError('AL:IndexOutOfRange', 'Index was outside the bounds of the array.');
    end;

    [Test]
    procedure NoRemovedKey_OutsideTheKeys()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"Chk Current Row");
        asserterror RR.CurrentKeyIndex(0);
        ExpectError('DB:KeyNotFound', 'The Chk Current Row table does not have an active key at index 0.');
    end;

    [Test]
    procedure RemovedKeyOfAnExtensionOfADependencyTable()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"Chk Dep Plain");
        Check(Select(RR, 4), '4 ExtLive');
        asserterror RR.CurrentKeyIndex(3);
        ExpectError('DB:KeyNotFound', 'The Chk Dep Plain table does not have an active key at index 4.');
        RR.CurrentKeyIndex(5);
        Check(Format(RR.CurrentKeyIndex()), '6');
        asserterror RR.CurrentKeyIndex(6);
        ExpectError('AL:IndexOutOfRange', 'Index was outside the bounds of the array.');
    end;
}
