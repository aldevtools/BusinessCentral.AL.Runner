// Neighbors of collections/used_result.rs (corpus PR 1889, CollSetResult.al). One fact flipped per test: the item, key or value
// kind, the list kind (Enum.Names), the statement form, the index whose last error the probe did not read.
codeunit 71880 "NSR Collections"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure ListSet_TwoArgs_IntegerItems()
    var
        L: List of [Integer];
    begin
        L.Add(1);
        Check(Format(L.Set(3, 2)), 'No');
    end;

    [Test]
    procedure ListSetOld_TextInRange_Served()
    var
        L: List of [Text];
        Old: Text;
    begin
        L.Add('a');
        Check(Format(L.Set(1, 'b', Old)) + Old, 'Yesa');
    end;

    [Test]
    procedure ListSetOld_TextPastEnd_LastErrorCode()
    var
        L: List of [Text];
        Old: Text;
    begin
        L.Add('a');
        Old := 'keep';
        Check(Format(L.Set(2, 'b', Old)) + Old + GetLastErrorCode(), 'NokeepArgumentOutOfRange');
    end;

    [Test]
    procedure DictionarySetOld_TextKey_Served()
    var
        D: Dictionary of [Text, Integer];
        Old: Integer;
    begin
        Check(Format(D.Set('a', 1, Old)) + Format(D.Set('a', 2, Old)) + Format(Old), 'NoYes1');
    end;

    [Test]
    procedure ListSetOld_TextFarPastEnd_LastErrorText()
    var
        L: List of [Text];
        Old: Text;
    begin
        L.Add('a');
        Check(Format(L.Set(5, 'b', Old)) + GetLastErrorText(), 'NoAn invalid argument was passed to a ''List'' data type method.');
    end;

    [Test]
    procedure ListSetOld_DecimalItems()
    var
        L: List of [Decimal];
        Old: Decimal;
    begin
        L.Add(1);
        Check(Format(L.Set(3, 2, Old)), 'No');
    end;

    [Test]
    procedure ListSet_TwoArgs_TextIndexZero_LastErrorCode()
    var
        L: List of [Text];
    begin
        L.Add('a');
        Check(Format(L.Set(0, 'b')) + GetLastErrorCode(), 'NoArgumentOutOfRange');
    end;

    [Test]
    procedure ListSet_TwoArgs_EnumNames()
    var
        L: List of [Text];
    begin
        L := Enum::"NSR Kind".Names();
        asserterror if L.Set(1, 'x') then;
        Check(GetLastErrorCode(), 'NotSupportedOperation');
    end;

    [Test]
    procedure ListSet_TwoArgs_Statement_PastEnd()
    var
        L: List of [Text];
    begin
        L.Add('a');
        asserterror L.Set(2, 'b');
        Check(GetLastErrorCode(), 'ArgumentOutOfRange');
    end;

    [Test]
    procedure GetRange_IntegerPastEnd_LastErrorCode()
    var
        L: List of [Integer];
        R: List of [Integer];
    begin
        L.Add(1);
        Check(Format(L.GetRange(3, 1, R)) + GetLastErrorCode(), 'No');
    end;

    [Test]
    procedure GetRange_IndexZeroCountTwo_LastErrorCode()
    var
        L: List of [Integer];
        R: List of [Integer];
    begin
        L.Add(1);
        Check(Format(L.GetRange(0, 2, R)) + GetLastErrorCode(), 'No');
    end;

    [Test]
    procedure GetRange_DecimalItems()
    var
        L: List of [Decimal];
        R: List of [Decimal];
    begin
        L.Add(1);
        Check(Format(L.GetRange(1, 1, R)), 'Yes');
    end;

    [Test]
    procedure GetRange_Statement_CountPlusOneNoItems()
    var
        L: List of [Integer];
        R: List of [Integer];
    begin
        L.Add(1);
        L.GetRange(2, 0, R);
        Check(Format(R.Count()), '0');
    end;

    [Test]
    procedure DictionarySetOld_GuidKey()
    var
        D: Dictionary of [Guid, Integer];
        Old: Integer;
    begin
        Check(Format(D.Set(CreateGuid(), 1, Old)), 'No');
    end;

    [Test]
    procedure DictionarySetOld_BooleanValue()
    var
        D: Dictionary of [Integer, Boolean];
        Old: Boolean;
    begin
        Check(Format(D.Set(1, true, Old)), 'No');
    end;

    [Test]
    procedure ListSet_TwoArgs_TextInRange_Unchanged()
    var
        L: List of [Text];
    begin
        L.Add('a');
        Check(Format(L.Set(1, 'b')), 'Yes');
    end;

    [Test]
    procedure GetRange_EmptyDecimalList_MainsAnswer()
    var
        L: List of [Decimal];
        R: List of [Decimal];
    begin
        Check(Format(L.GetRange(1, 0, R)), 'Yes');
    end;

    [Test]
    procedure GetRange_EmptyTimeList_MainsAnswer()
    var
        L: List of [Time];
        R: List of [Time];
    begin
        Check(Format(L.GetRange(1, 0, R)), 'Yes');
    end;

    [Test]
    procedure GetRange_TimeItems_MainsAnswer()
    var
        L: List of [Time];
        R: List of [Time];
    begin
        L.Add(120000T);
        Check(Format(L.GetRange(1, 1, R)), 'Yes');
    end;

    [Test]
    procedure GetRange_EmptyIntegerList_IndexZeroCountTwo_MainsAnswer()
    var
        L: List of [Integer];
        R: List of [Integer];
    begin
        Check(Format(L.GetRange(0, 2, R)) + GetLastErrorCode(), 'NoArgument');
    end;

    [Test]
    procedure GetRange_EmptyIntegerList_IndexZeroCountZero_MainsAnswer()
    var
        L: List of [Integer];
        R: List of [Integer];
    begin
        Check(Format(L.GetRange(0, 0, R)) + GetLastErrorCode(), 'NoArgumentOutOfRange');
    end;

    [Test]
    procedure ListSet_TwoArgs_PastEnd_InForeach_KeepsEnumerating()
    var
        L: List of [Integer];
        X: Integer;
        Seen: Integer;
    begin
        L.Add(1);
        L.Add(2);
        foreach X in L do begin
            if not L.Set(L.Count + 1, 9) then
                Seen += 1;
        end;
        Check(Format(Seen), '2');
    end;

    [Test]
    procedure ListSet_TwoArgs_InRange_InForeach_Enumerates()
    var
        L: List of [Integer];
        X: Integer;
    begin
        // A Set that writes during a foreach raises on main and on head (pinned: tests/al-language/collections foreach cases).
        L.Add(1);
        L.Add(2);
        asserterror
            foreach X in L do
                if L.Set(1, 5) then;
        Check(GetLastErrorText(), 'Collection was modified; enumeration operation may not execute.');
    end;

    [Test]
    procedure ListSetOld_PastEnd_InForeach_KeepsEnumerating()
    var
        L: List of [Text];
        X: Text;
        Old: Text;
        Seen: Integer;
    begin
        L.Add('a');
        L.Add('b');
        foreach X in L do begin
            if not L.Set(L.Count + 1, 'z', Old) then
                Seen += 1;
        end;
        Check(Format(Seen), '2');
    end;

    [Test]
    procedure ListSet_TwoArgs_InRange_InLoop_EachItem()
    var
        L: List of [Integer];
        i: Integer;
        Ok: Integer;
    begin
        for i := 1 to 50 do
            L.Add(i);
        for i := 1 to 50 do
            if L.Set(i, i * 2) then
                Ok += 1;
        Check(Format(Ok) + Format(L.Get(50)), '50100');
    end;

    [Test]
    procedure GetRange_CountPlusOneCountOne_LastErrorCode()
    var
        L: List of [Guid];
        R: List of [Guid];
    begin
        L.Add(CreateGuid());
        Check(Format(L.GetRange(2, 1, R)) + GetLastErrorCode(), 'NoArgument');
    end;

    [Test]
    procedure ListSet_TwoArgs_DateCountPlusFive_LastErrorCode()
    var
        L: List of [Date];
    begin
        L.Add(0D);
        Check(Format(L.Set(6, 0D)) + GetLastErrorCode(), 'NoArgumentOutOfRange');
    end;

    [Test]
    procedure ListSet_TwoArgs_DateCountPlusSix_LastErrorCode()
    var
        L: List of [Date];
    begin
        L.Add(0D);
        Check(Format(L.Set(7, 0D)) + GetLastErrorCode(), 'NoArgumentOutOfRange');
    end;

    [Test]
    procedure DictionarySetOld_GuidKeyBooleanValue_Served()
    var
        D: Dictionary of [Guid, Boolean];
        Old: Boolean;
        K: Guid;
    begin
        K := CreateGuid();
        Check(Format(D.Set(K, true, Old)) + Format(D.Set(K, false, Old)) + Format(Old), 'NoYesYes');
    end;
}

codeunit 71879 "NSR Collections Unmeasured"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure ListSet_TwoArgs_TimeItems_PastEnd()
    var
        L: List of [Time];
    begin
        L.Add(0T);
        Check(Format(L.Set(3, 0T)), 'No');
    end;

    [Test]
    procedure DictionarySetOld_TimeKey()
    var
        D: Dictionary of [Time, Integer];
        Old: Integer;
    begin
        Check(Format(D.Set(0T, 1, Old)), 'No');
    end;
}

enum 71881 "NSR Kind"
{
    value(0; A) { }
    value(1; B) { }
}
