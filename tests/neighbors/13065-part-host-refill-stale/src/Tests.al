codeunit 50110 "NB Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Served_ReadHost_Fewer()
    var
        Card: TestPage "NB Read Card";
    begin
        Initialize();
        Card.OpenEdit();
        Card.RowCount.SetValue(2);
        Error(RowsRead(Card));
    end;

    [Test]
    procedure Served_ReadHost_None()
    var
        Card: TestPage "NB Read Card";
    begin
        Initialize();
        Card.OpenEdit();
        Card.RowCount.SetValue(0);
        Error(RowsRead(Card));
    end;

    [Test]
    procedure Served_ReadHost_NoneThenTwo()
    var
        Card: TestPage "NB Read Card";
    begin
        Initialize();
        Card.OpenEdit();
        Card.RowCount.SetValue(0);
        Card.RowCount.SetValue(2);
        Error(RowsRead(Card));
    end;

    [Test]
    procedure Served_Linked_Fewer()
    var
        Card: TestPage "NB Linked Card";
    begin
        Initialize();
        Card.OpenEdit();
        Card.RowCount.SetValue(2);
        Error(RowsLinked(Card));
    end;

    [Test]
    procedure Served_Linked_Many()
    var
        Card: TestPage "NB Linked Card";
    begin
        Initialize();
        Card.OpenEdit();
        Card.RowCount.SetValue(25);
        Error(RowsLinked(Card));
    end;

    [Test]
    procedure Served_Bare_Lookup()
    var
        Card: TestPage "NB Bare Card";
    begin
        Initialize();
        Card.OpenEdit();
        Card.RowCount.Lookup();
        Error(RowsBare(Card));
    end;

    [Test]
    procedure Kept_SameRows()
    var
        Card: TestPage "NB Read Card";
    begin
        Initialize();
        Card.OpenEdit();
        Card.RowCount.SetValue(-3);
        Error(RowsRead(Card));
    end;

    [Test]
    procedure Chain_NoneThenMany()
    var
        Card: TestPage "NB Read Card";
    begin
        Initialize();
        Card.OpenEdit();
        Card.RowCount.SetValue(0);
        Card.RowCount.SetValue(25);
        Error(RowsRead(Card));
    end;

    [Test]
    procedure Kept_StandsOnSecondRow()
    var
        Card: TestPage "NB Read Card";
    begin
        Initialize();
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.Next();
        Card.RowCount.SetValue(2);
        Error(RowsRead(Card));
    end;

    [Test]
    procedure Kept_HostCurrRecord()
    var
        Card: TestPage "NB Curr Card";
    begin
        Initialize();
        Card.OpenEdit();
        Card.RowCount.SetValue(2);
        Error(RowsCurr(Card));
    end;

    [Test]
    procedure Kept_TwoParts()
    var
        Card: TestPage "NB Two Parts Card";
    begin
        Initialize();
        Card.OpenEdit();
        Card.RowCount.SetValue(2);
        Error(RowsTwo(Card));
    end;

    [Test]
    procedure Kept_ConstLink()
    var
        Card: TestPage "NB Const Link Card";
    begin
        Initialize();
        Card.OpenEdit();
        Card.RowCount.SetValue(2);
        Error(RowsConst(Card));
    end;

    [Test]
    procedure Kept_LookupThenSet()
    var
        Card: TestPage "NB Bare Card";
    begin
        Initialize();
        Card.OpenEdit();
        Card.RowCount.Lookup();
        Card.RowCount.SetValue(3);
        Error(RowsBare(Card));
    end;

    [Test]
    procedure Kept_OpenView()
    var
        Card: TestPage "NB Read Card";
    begin
        Initialize();
        Card.OpenView();
        Card.RowCount.SetValue(2);
        Error(RowsRead(Card));
    end;

    [Test]
    procedure Kept_ReadBeforeSet()
    var
        Card: TestPage "NB Read Card";
    begin
        Initialize();
        Card.OpenEdit();
        RowsRead(Card);
        Card.RowCount.SetValue(2);
        Error(RowsRead(Card));
    end;

    [Test]
    procedure Kept_TwoFieldLink()
    var
        Card: TestPage "NB Two Link Card";
    begin
        Initialize();
        Card.OpenEdit();
        Card.RowCount.SetValue(2);
        Error(RowsTwo(Card));
    end;

    [Test]
    procedure Kept_PartOpenPageTrigger()
    var
        Card: TestPage "NB Open Part Card";
    begin
        Initialize();
        Card.OpenEdit();
        Card.RowCount.SetValue(2);
        Error(RowsOpen(Card));
    end;

    local procedure Initialize()
    var
        Header: Record "NB Header";
    begin
        Header.DeleteAll();
        Header."No." := 'H';
        Header.Insert();
        Commit();
    end;

    local procedure RowsRead(var Card: TestPage "NB Read Card") Result: Text
    begin
        if Card.Lines.First() then
            repeat
                if not (Card.Lines.Num.Value() in ['', '0']) then
                    Result += Card.Lines.Num.Value() + '=' + Card.Lines.Computed.Value() + ' ';
            until not Card.Lines.Next();
        Result := 'rows:' + Result;
    end;

    local procedure RowsLinked(var Card: TestPage "NB Linked Card") Result: Text
    begin
        if Card.Lines.First() then
            repeat
                if not (Card.Lines.Num.Value() in ['', '0']) then
                    Result += Card.Lines.Num.Value() + '=' + Card.Lines.Computed.Value() + ' ';
            until not Card.Lines.Next();
        Result := 'rows:' + Result;
    end;

    local procedure RowsBare(var Card: TestPage "NB Bare Card") Result: Text
    begin
        if Card.Lines.First() then
            repeat
                if not (Card.Lines.Num.Value() in ['', '0']) then
                    Result += Card.Lines.Num.Value() + '=' + Card.Lines.Computed.Value() + ' ';
            until not Card.Lines.Next();
        Result := 'rows:' + Result;
    end;

    local procedure RowsCurr(var Card: TestPage "NB Curr Card") Result: Text
    begin
        if Card.Lines.First() then
            repeat
                if not (Card.Lines.Num.Value() in ['', '0']) then
                    Result += Card.Lines.Num.Value() + '=' + Card.Lines.Computed.Value() + ' ';
            until not Card.Lines.Next();
        Result := 'rows:' + Result;
    end;

    local procedure RowsTwo(var Card: TestPage "NB Two Parts Card") Result: Text
    begin
        if Card.Lines.First() then
            repeat
                if not (Card.Lines.Num.Value() in ['', '0']) then
                    Result += Card.Lines.Num.Value() + '=' + Card.Lines.Computed.Value() + ' ';
            until not Card.Lines.Next();
        Result := 'rows:' + Result;
    end;

    local procedure RowsConst(var Card: TestPage "NB Const Link Card") Result: Text
    begin
        if Card.Lines.First() then
            repeat
                if not (Card.Lines.Num.Value() in ['', '0']) then
                    Result += Card.Lines.Num.Value() + '=' + Card.Lines.Computed.Value() + ' ';
            until not Card.Lines.Next();
        Result := 'rows:' + Result;
    end;

    local procedure RowsTwo(var Card: TestPage "NB Two Link Card") Result: Text
    begin
        if Card.Lines.First() then
            repeat
                if not (Card.Lines.Num.Value() in ['', '0']) then
                    Result += Card.Lines.Num.Value() + '=' + Card.Lines.Computed.Value() + ' ';
            until not Card.Lines.Next();
        Result := 'rows:' + Result;
    end;

    local procedure RowsOpen(var Card: TestPage "NB Open Part Card") Result: Text
    begin
        if Card.Lines.First() then
            repeat
                if not (Card.Lines.Num.Value() in ['', '0']) then
                    Result += Card.Lines.Num.Value() + '=' + Card.Lines.Computed.Value() + ' ';
            until not Card.Lines.Next();
        Result := 'rows:' + Result;
    end;
}
