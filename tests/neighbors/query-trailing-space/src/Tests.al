codeunit 50110 "NQT Tests"
{
    Subtype = Test;

    local procedure Add(No: Integer; G: Text; Amt: Integer)
    var
        Row: Record "NQT Row";
    begin
        Row."No." := No;
        Row.G := G;
        Row.C := G;
        Row.Amt := Amt;
        Row.Insert();
    end;

    local procedure Three()
    var
        Row: Record "NQT Row";
    begin
        Row.DeleteAll();
        Add(1, 'A ', 1);
        Add(2, 'A', 2);
        Add(3, 'A  ', 4);
        Add(4, 'B', 8);
    end;

    local procedure Grouped(var Q: Query "NQT Grouped") Out: Text
    begin
        Q.Open();
        while Q.Read() do
            Out += '[' + Q.G + '|' + Format(Q.Cnt) + '|' + Format(Q.Total) + ']';
        Q.Close();
    end;

    [Test]
    procedure Group_Merged()
    var
        Q: Query "NQT Grouped";
    begin
        Three();
        Error(Grouped(Q));
    end;

    [Test]
    procedure Group_SetRange()
    var
        Q: Query "NQT Grouped";
    begin
        Three();
        Q.SetRange(G, 'A');
        Error(Grouped(Q));
    end;

    [Test]
    procedure Group_OrFilter()
    var
        Q: Query "NQT Grouped";
    begin
        Three();
        Q.SetFilter(G, 'A|B');
        Error(Grouped(Q));
    end;

    [Test]
    procedure Group_WildcardKeepsDiffering()
    var
        Q: Query "NQT Grouped";
    begin
        Three();
        Q.SetFilter(G, 'A*');
        Error(Grouped(Q));
    end;

    [Test]
    procedure Group_WildcardCaseInsensitive()
    var
        Q: Query "NQT Grouped";
    begin
        Three();
        Q.SetFilter(G, '@a*');
        Error(Grouped(Q));
    end;

    [Test]
    procedure Group_WildcardInOr()
    var
        Q: Query "NQT Grouped";
    begin
        Three();
        Q.SetFilter(G, 'B|A*');
        Error(Grouped(Q));
    end;

    [Test]
    procedure Group_WildcardKeepsOne()
    var
        Q: Query "NQT Grouped";
    begin
        Three();
        Q.SetFilter(G, '??');
        Error(Grouped(Q));
    end;

    [Test]
    procedure Group_CodeColumn()
    var
        Q: Query "NQT Grouped Code";
        Out: Text;
    begin
        Three();
        Q.Open();
        while Q.Read() do
            Out += '[' + Q.C + '|' + Format(Q.Cnt) + ']';
        Error(Out);
    end;

    [Test]
    procedure Plain_Ties()
    var
        Q: Query "NQT Plain";
        Out: Text;
    begin
        Three();
        Q.Open();
        while Q.Read() do
            Out += Format(Q.No) + ',';
        Error(Out);
    end;

    [Test]
    procedure Plain_WriteInLoop()
    var
        Row: Record "NQT Row";
        Q: Query "NQT Plain";
        Out: Text;
    begin
        Three();
        Q.Open();
        while Q.Read() do begin
            Out += Format(Q.No) + ',';
            Row.Get(Q.No);
            Row.Amt += 1;
            Row.Modify();
        end;
        Error(Out);
    end;

    [Test]
    procedure Join_LinkDiffersBySpaces()
    var
        Head: Record "NQT Head";
        Q: Query "NQT Joined";
        Out: Text;
    begin
        Three();
        Head.DeleteAll();
        Head.Name := 'A';
        Head."No." := 1;
        Head.Insert();
        Q.Open();
        while Q.Read() do
            Out += '[' + Q.Name + '|' + Format(Q.Amt) + ']';
        Error(Out);
    end;

    local procedure Plain(var Q: Query "NQT Plain") Out: Text
    begin
        Q.Open();
        while Q.Read() do
            Out += Format(Q.No) + ',';
    end;

    [Test]
    procedure Plain_WildcardEndsWith()
    var
        Q: Query "NQT Plain";
    begin
        Three();
        Q.SetFilter(G, '*A');
        Error(Plain(Q));
    end;

    [Test]
    procedure Plain_WildcardTwoChars()
    var
        Q: Query "NQT Plain";
    begin
        Three();
        Q.SetFilter(G, '??');
        Error(Plain(Q));
    end;

    [Test]
    procedure Plain_WildcardCaseInsensitive()
    var
        Q: Query "NQT Plain";
    begin
        Three();
        Q.SetFilter(G, '@*a');
        Error(Plain(Q));
    end;

    [Test]
    procedure Plain_WildcardInOr()
    var
        Q: Query "NQT Plain";
    begin
        Three();
        Q.SetFilter(G, 'B|*A');
        Error(Plain(Q));
    end;

    [Test]
    procedure Record_Wildcard()
    var
        Row: Record "NQT Row";
    begin
        Three();
        Row.SetFilter(G, '*A');
        Error(Format(Row.Count()));
    end;

    [Test]
    procedure GroupKey_WildcardOtherColumnDiffers()
    var
        Q: Query "NQT Grouped Key";
        Out: Text;
    begin
        Three();
        Q.SetFilter(G, '*A');
        Q.Open();
        while Q.Read() do
            Out += '[' + Format(Q.Amt) + '|' + Format(Q.G) + '|' + Format(Q.Cnt) + ']';
        Error(Out);
    end;

    [Test]
    procedure Group_StaticColumnFilter()
    var
        Q: Query "NQT Grouped Static";
        Out: Text;
    begin
        Three();
        Q.Open();
        while Q.Read() do
            Out += '[' + Format(Q.G) + '|' + Format(Q.Cnt) + ']';
        Error(Out);
    end;

    [Test]
    procedure Group_ItemFilterRowsFirst()
    var
        Q: Query "NQT Grouped ItemFilter";
        Out: Text;
    begin
        Three();
        Q.Open();
        while Q.Read() do
            Out += '[' + Format(Q.G) + '|' + Format(Q.Cnt) + ']';
        Error(Out);
    end;

    [Test]
    procedure Group_ElementRowsFirst()
    var
        Q: Query "NQT Grouped Element";
        Out: Text;
    begin
        Three();
        Q.SetFilter(RowG, '*A');
        Q.Open();
        while Q.Read() do
            Out += '[' + Format(Q.G) + '|' + Format(Q.Cnt) + ']';
        Error(Out);
    end;

    [Test]
    procedure Group_AtPattern()
    var
        Q: Query "NQT Grouped";
        Out: Text;
    begin
        Three();
        Q.SetFilter(G, '@a');
        Q.Open();
        while Q.Read() do
            Out += '[' + Format(Q.G) + '|' + Format(Q.Cnt) + ']';
        Error(Out);
    end;

    [Test]
    procedure Group_SpacesOnly()
    var
        Q: Query "NQT Grouped";
        Out: Text;
    begin
        Three();
        Add(5, ' ', 1);
        Add(6, '   ', 1);
        Q.SetFilter(G, '?');
        Q.Open();
        while Q.Read() do
            Out += '[' + Format(Q.G) + '|' + Format(Q.Cnt) + ']';
        Error(Out);
    end;

    [Test]
    procedure Record_Temporary()
    var
        Row: Record "NQT Row";
        Temp: Record "NQT Row" temporary;
    begin
        Three();
        Row.FindSet();
        repeat
            Temp := Row;
            Temp.Insert();
        until Row.Next() = 0;
        Temp.SetFilter(G, '*A');
        Error(Format(Temp.Count()));
    end;

    [Test]
    procedure Record_Negated()
    var
        Row: Record "NQT Row";
    begin
        Three();
        Row.SetFilter(G, '<>??');
        Error(Format(Row.Count()));
    end;

    [Test]
    procedure Record_Quoted()
    var
        Row: Record "NQT Row";
    begin
        Three();
        Row.SetFilter(G, '''*A ''');
        Error(Format(Row.Count()));
    end;

    [Test]
    procedure Record_PlainKeepsIgnoring()
    var
        Row: Record "NQT Row";
    begin
        Three();
        Row.SetFilter(G, 'A');
        Error(Format(Row.Count()));
    end;

    [Test]
    procedure FlowField_ConstantFilter()
    var
        Head: Record "NQT Head";
    begin
        Three();
        Head.DeleteAll();
        Head.Name := 'H';
        Head.Insert();
        Head.CalcFields("Ends A");
        Error(Format(Head."Ends A"));
    end;

    [Test]
    procedure FlowField_FlowFilter()
    var
        Head: Record "NQT Head";
    begin
        Three();
        Head.DeleteAll();
        Head.Name := 'H';
        Head.Insert();
        Head.SetFilter("G Filter", '*A');
        Head.CalcFields("Flow Filtered");
        Error(Format(Head."Flow Filtered"));
    end;

    [Test]
    procedure Group_FilterAtOtherAccented()
    var
        Q: Query "NQT Grouped";
        Accented: Text[1];
    begin
        Accented[1] := 201;
        Three();
        Add(5, 'CAF' + Accented, 16);
        Q.SetFilter(G, '@a*');
        Error(Grouped(Q));
    end;

    [Test]
    procedure Group_FilterDropsOverflowingGroup()
    var
        Q: Query "NQT Grouped";
    begin
        Three();
        Add(5, 'B', 2147483647);
        Q.SetFilter(G, 'A*');
        Error(Grouped(Q));
    end;

    [Test]
    procedure Group_FilterDropsTabGroup()
    var
        Q: Query "NQT Grouped";
        Tab: Text[1];
    begin
        Tab[1] := 9;
        Three();
        Add(5, 'B' + Tab, 16);
        Q.SetFilter(G, 'A*');
        Error(Grouped(Q));
    end;

    [Test]
    procedure Relation_Star_NoSpace()
    var
        Ref: Record "NQT Ref";
    begin
        Three();
        Ref.Validate(Star, 2);
        Error('accepted');
    end;

    [Test]
    procedure Relation_Star_Space()
    var
        Ref: Record "NQT Ref";
    begin
        Three();
        Ref.Validate(Star, 1);
        Error('accepted');
    end;

    [Test]
    procedure Relation_Plain_NoSpace()
    var
        Ref: Record "NQT Ref";
    begin
        Three();
        Ref.Validate(Plain, 2);
        Error('accepted');
    end;

    [Test]
    procedure Relation_Plain_Space()
    var
        Ref: Record "NQT Ref";
    begin
        Three();
        Ref.Validate(Plain, 1);
        Error('accepted');
    end;

    [Test]
    procedure Group_LeftOuterChildFilter()
    var
        Head: Record "NQT Head";
        Q: Query "NQT Left Grouped";
        Out: Text;
    begin
        Three();
        Head.DeleteAll();
        Head.Name := 'A';
        Head.Insert();
        Q.SetFilter(G, '*A');
        Q.Open();
        while Q.Read() do
            Out += '[' + Q.G + '|' + Format(Q.Cnt) + ']';
        Error('<%1>', Out);
    end;

    [Test]
    procedure Group_BlankExpression()
    var
        Q: Query "NQT Grouped";
        Out: Text;
    begin
        Three();
        Q.SetFilter(G, ' ');
        Q.Open();
        while Q.Read() do
            Out += '[' + Format(Q.G) + '|' + Format(Q.Cnt) + ']';
        Error(Out);
    end;

    [Test]
    procedure Group_BlankExpressionReadsBack()
    var
        Q: Query "NQT Grouped";
    begin
        Three();
        Q.SetFilter(G, ' ');
        Error('<%1><%2>', Q.GetFilter(G), Q.GetFilters());
    end;

    [Test]
    procedure Group_BlankElement()
    var
        Q: Query "NQT Grouped Element";
        Out: Text;
    begin
        Three();
        Q.SetFilter(RowG, ' ');
        Q.Open();
        while Q.Read() do
            Out += '[' + Q.G + '|' + Format(Q.Cnt) + ']';
        Error('<%1>%2', Q.GetFilters(), Out);
    end;

    [Test]
    procedure Plain_BlankElement()
    var
        Q: Query "NQT Plain";
    begin
        Three();
        Q.SetFilter(RowG, ' ');
        Error(Plain(Q));
    end;

    [Test]
    procedure Group_TabStillRefuses()
    var
        Q: Query "NQT Grouped";
        Tab: Text[1];
    begin
        Three();
        Tab[1] := 9;
        Add(5, 'A' + Tab, 16);
        Error(Grouped(Q));
    end;

    [Test]
    procedure Group_FilterDropsRolledTime()
    var
        Row: Record "NQT Row";
        Q: Query "NQT Grouped";
    begin
        Three();
        Row.Get(4);
        Row.T := 235959.999T;
        Row.Modify();
        Q.SetFilter(G, 'A*');
        Error(Grouped(Q));
    end;
}

// Their own codeunit: no refused test runs before them, so a row with the same answer as on main shows no difference.
codeunit 50111 "NQT Dropped Row Tests"
{
    Subtype = Test;

    local procedure GroupedTwo(var Q: Query "NQT Grouped Two") Out: Text
    begin
        Q.Open();
        while Q.Read() do
            Out += '[' + Q.G + '|' + Q.N + '|' + Format(Q.Cnt) + ']';
        Q.Close();
    end;

    [Test]
    procedure Group_FilterDropsUnmeasuredOtherColumn()
    var
        Row: Record "NQT Row";
        Q: Query "NQT Grouped Two";
        Ae: Text[1];
    begin
        Ae[1] := 230;
        Row.DeleteAll();
        Row."No." := 1;
        Row.G := 'A';
        Row.N := 'x';
        Row.Insert();
        Row."No." := 2;
        Row.G := 'B';
        Row.N := Ae;
        Row.Insert();
        Q.SetFilter(G, 'A*');
        Q.SetFilter(N, '>b');
        Error(GroupedTwo(Q));
    end;

    [Test]
    procedure Group_FilterDropsUnorderedKey()
    var
        Keyed: Record "NQT Keyed";
        Q: Query "NQT Grouped Keyed";
        Out: Text;
        Ae: Text[1];
    begin
        Ae[1] := 230;
        Keyed.DeleteAll();
        Keyed.K := Ae;
        Keyed.G := 'B';
        Keyed.Insert();
        Keyed.K := 'b';
        Keyed.G := 'A';
        Keyed.Insert();
        Q.SetFilter(G, 'A*');
        Q.Open();
        while Q.Read() do
            Out += '[' + Q.G + '|' + Format(Q.Cnt) + ']';
        Q.Close();
        Error(Out);
    end;
}

// A row is admitted by its whole group key.
codeunit 50112 "NQT Group Key Tests"
{
    Subtype = Test;

    local procedure Two(var Q: Query "NQT Grouped Two") Out: Text
    begin
        Q.Open();
        while Q.Read() do
            Out += '[' + Q.G + '|' + Q.N + '|' + Format(Q.Cnt) + ']';
        Q.Close();
    end;

    local procedure Add(No: Integer; G: Text; RolledTime: Boolean)
    var
        Row: Record "NQT Row";
    begin
        Row."No." := No;
        Row.G := G;
        Row.Amt := No;
        if RolledTime then
            Row.T := 235959.999T;
        Row.Insert();
    end;

    local procedure Clear()
    var
        Row: Record "NQT Row";
        Head: Record "NQT Head";
    begin
        Row.DeleteAll();
        Head.DeleteAll();
    end;

    local procedure AddHead(No: Integer; Name: Text)
    var
        Head: Record "NQT Head";
    begin
        Head."No." := No;
        Head.Name := Name;
        Head.Insert();
    end;

    [Test]
    procedure KeyOfAPlatformTable()
    var
        Q: Query "NQT Grouped Virtual";
        Out: Text;
    begin
        Q.SetFilter(Name, '*Grouped Virtual');
        Q.Open();
        while Q.Read() do
            Out += '[' + Q.Name + '|' + Format(Q.Cnt) + ']';
        Error(Out);
    end;

    [Test]
    procedure OtherColumnDiffers()
    var
        Row: Record "NQT Row";
        Q: Query "NQT Grouped Two";
        Tab: Text[1];
    begin
        Tab[1] := 9;
        Row.DeleteAll();
        Row."No." := 1;
        Row.G := 'A';
        Row.N := 'x';
        Row.T := 0T;
        Row.Insert();
        Row."No." := 2;
        Row.G := 'A ';
        Row.N := 'p' + Tab;
        Row.T := 0T;
        Row.Insert();
        Q.SetFilter(G, '*A');
        Error(Two(Q));
    end;

    [Test]
    procedure OtherColumnDiffersRolledTime()
    var
        Row: Record "NQT Row";
        Q: Query "NQT Grouped Two";
        Tab: Text[1];
    begin
        Tab[1] := 9;
        Row.DeleteAll();
        Row."No." := 1;
        Row.G := 'A';
        Row.N := 'x';
        Row.T := 0T;
        Row.Insert();
        Row."No." := 2;
        Row.G := 'A ';
        Row.N := 'p';
        Row.T := 235959.999T;
        Row.Insert();
        Q.SetFilter(G, '*A');
        Error(Two(Q));
    end;

    [Test]
    procedure TwoFiltersCrossedValues()
    var
        Row: Record "NQT Row";
        Q: Query "NQT Grouped Two";
        Tab: Text[1];
    begin
        Tab[1] := 9;
        Row.DeleteAll();
        Row."No." := 1;
        Row.G := 'A';
        Row.N := 'x';
        Row.T := 0T;
        Row.Insert();
        Row."No." := 2;
        Row.G := 'B';
        Row.N := 'y';
        Row.T := 0T;
        Row.Insert();
        Row."No." := 3;
        Row.G := 'A ';
        Row.N := 'y';
        Row.T := 235959.999T;
        Row.Insert();
        Q.SetFilter(G, '*A|*B');
        Q.SetFilter(N, '*x|*y');
        Error(Two(Q));
    end;

    [Test]
    procedure NonTextColumnDiffers()
    var
        Q: Query "NQT Grouped Key";
        Out: Text;
    begin
        Clear();
        Add(1, 'A', false);
        Add(2, 'A ', true);
        Q.SetFilter(G, '*A');
        Q.Open();
        while Q.Read() do
            Out += '[' + Format(Q.Amt) + '|' + Q.G + '|' + Format(Q.Cnt) + ']';
        Error(Out);
    end;

    [Test]
    procedure KeyOverTwoItems()
    var
        Q: Query "NQT Grouped Two Items";
        Out: Text;
    begin
        Clear();
        AddHead(1, 'A');
        Add(1, 'A', false);
        Add(2, 'A ', false);
        Q.SetFilter(G, '*A');
        Q.Open();
        while Q.Read() do
            Out += '[' + Q.Name + '|' + Q.G + '|' + Format(Q.Cnt) + ']';
        Error(Out);
    end;

    [Test]
    procedure KeyOnAParentItem()
    var
        Q: Query "NQT Grouped Parent";
        Out: Text;
    begin
        Clear();
        AddHead(1, 'x');
        AddHead(2, 'y');
        Add(1, 'A', false);
        Add(2, 'A ', false);
        Q.SetFilter(G, '*A');
        Q.Open();
        while Q.Read() do
            Out += '[' + Q.G + '|' + Format(Q.Cnt) + ']';
        Error(Out);
    end;

    [Test]
    procedure KeyHoldsAFlowField()
    var
        Q: Query "NQT Grouped FlowField";
        Out: Text;
    begin
        Clear();
        Add(1, 'A', false);
        Add(2, 'A ', false);
        Q.SetFilter(G, '*A');
        Q.Open();
        while Q.Read() do
            Out += '[' + Q.G + '|' + Format(Q.Heads) + '|' + Format(Q.Cnt) + ']';
        Error(Out);
    end;

    [Test]
    procedure KeyHoldsAnAssignedFlowField()
    var
        Row: Record "NQT Row";
        Q: Query "NQT Grouped FlowField";
        Out: Text;
    begin
        Clear();
        Add(1, 'A', false);
        Row.Init();
        Row."No." := 2;
        Row.G := 'A ';
        Row.Heads := 5;
        Row.Insert();
        Q.SetFilter(G, '*A');
        Q.Open();
        while Q.Read() do
            Out += '[' + Q.G + '|' + Format(Q.Heads) + '|' + Format(Q.Cnt) + ']';
        Error(Out);
    end;
}
