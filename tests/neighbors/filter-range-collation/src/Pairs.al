table 79703 "FRC TKey"
{
    fields
    {
        field(1; Name; Text[50]) { }
        field(2; G; Code[20]) { }
    }
    keys
    {
        key(PK; Name) { }
    }
}

query 79701 "FRC Sorted"
{
    OrderBy = ascending(C);

    elements
    {
        dataitem(R; "FRC Row")
        {
            column(C; C) { }
        }
    }
}

query 79702 "FRC Grouped"
{
    elements
    {
        dataitem(R; "FRC Row")
        {
            column(T; T) { }
            column(N)
            {
                Method = Count;
            }
        }
    }
}

// The pairs are cells of "Filter Collation Pairs" (corpus PR 3114).
codeunit 79701 "FRC Pair Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Same(What: Text; Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1: got %2, want %3', What, Got, Want);
    end;

    local procedure Add(PkValue: Code[20]; Value: Text)
    var
        R: Record "FRC Row";
    begin
        R."Code" := PkValue;
        R.C := CopyStr(Value, 1, 20);
        R.T := CopyStr(Value, 1, 50);
        R.Insert();
    end;

    [Test]
    procedure Rename_Stored_OtherSpelling()
    var
        R: Record "FRC Row";
    begin
        R.DeleteAll();
        Add('AE', 'x');
        R.Get('AE');
        R.Rename('Æ');
        R.Get('AE');
        Same('value', R."Code", 'Æ');
    end;

    [Test]
    procedure Rename_Temporary_OtherSpelling()
    var
        TempR: Record "FRC Row" temporary;
    begin
        TempR."Code" := 'AE';
        TempR.Insert();
        TempR.Rename('Æ');
        TempR.Get('AE');
        Same('value', TempR."Code", 'Æ');
    end;

    [Test]
    procedure Insert_Text_OtherSpellingIsOneKey()
    var
        K: Record "FRC TKey";
    begin
        K.DeleteAll();
        K.Name := 'Baek';
        K.Insert();
        K.Name := 'Bæk';
        if K.Insert() then
            Error('two keys');
    end;

    [Test]
    procedure Query_PunctuationOrder()
    var
        Q: Query "FRC Sorted";
        Got: Text;
    begin
        DeleteRows();
        Add('1', 'A-B');
        Add('2', 'AB');
        Q.Open();
        while Q.Read() do
            Got += Q.C + '|';
        Q.Close();
        Same('order', Got, 'AB|A-B|');
    end;

    [Test]
    procedure Query_TrailingBlanks()
    var
        Q: Query "FRC Query";
        N: Integer;
    begin
        DeleteRows();
        Add('1', 'AB ');
        Add('2', 'AB');
        Q.SetFilter(FT, 'AB');
        Q.Open();
        while Q.Read() do
            N += 1;
        Q.Close();
        Same('count', Format(N), '2');
    end;

    [Test]
    procedure Query_GroupingTwoSpellings()
    var
        Q: Query "FRC Grouped";
        N: Integer;
    begin
        // Not measured: the head refuses it.
        DeleteRows();
        Add('1', 'Strasse');
        Add('2', 'Straße');
        Q.Open();
        while Q.Read() do
            N += 1;
        Q.Close();
        Same('groups', Format(N), '1');
    end;

    [Test]
    procedure Order_Temporary_LeadingHyphen()
    var
        TempK: Record "FRC TKey" temporary;
        Got: Text;
    begin
        // Main's answer (al-runner issue 12598).
        TempK.Name := '-AB';
        TempK.Insert();
        TempK.Name := 'AB';
        TempK.Insert();
        TempK.Name := 'A''B';
        TempK.Insert();
        TempK.FindSet();
        repeat
            Got += TempK.Name + '|';
        until TempK.Next() = 0;
        Same('order', Got, 'AB|A''B|-AB|');
    end;

    local procedure DeleteRows()
    var
        R: Record "FRC Row";
    begin
        R.DeleteAll();
    end;
}

codeunit 79702 "FRC Mark Tests"
{
    // The second test only reads an order that the first one built. Both rest on the letter order.
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Order_A_BuildsAndReads()
    var
        K: Record "FRC TKey";
    begin
        K.Name := 'à1';
        K.Insert();
        K.Name := 'á1';
        K.Insert();
        Commit();
        First('á1');
    end;

    [Test]
    procedure Order_B_ReadsOnly()
    begin
        First('á1');
    end;

    local procedure First(Want: Text)
    var
        K: Record "FRC TKey";
    begin
        K.FindFirst();
        if K.Name <> Want then
            Error('got %1, want %2', K.Name, Want);
    end;
}
