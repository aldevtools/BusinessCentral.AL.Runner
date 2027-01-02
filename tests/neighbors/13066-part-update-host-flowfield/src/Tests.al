codeunit 50101 "NB Tests"
{
    Subtype = Test;

    [Test]
    procedure Served()
    var
        Card: TestPage "NB Host Served";
    begin
        Setup(5);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.Next();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    [Test]
    procedure Decimal()
    var
        Card: TestPage "NB Host Decimal";
    begin
        Setup(5);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.Next();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    [Test]
    procedure Count()
    var
        Card: TestPage "NB Host Count";
    begin
        Setup(5);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.Next();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    [Test]
    procedure Negated()
    var
        Card: TestPage "NB Host Negated";
    begin
        Setup(5);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.Next();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    [Test]
    procedure Document()
    var
        Card: TestPage "NB Host Document";
    begin
        Setup(5);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.Next();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    [Test]
    procedure ListPlus()
    var
        Card: TestPage "NB Host ListPlus";
    begin
        Setup(5);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.Next();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    [Test]
    procedure NoLink()
    var
        Card: TestPage "NB Host NoLink";
    begin
        Setup(5);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.Next();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    [Test]
    procedure SubPart()
    var
        Card: TestPage "NB Host SubPart";
    begin
        Setup(5);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.Next();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    [Test]
    procedure Both()
    var
        Card: TestPage "NB Host Both";
    begin
        Setup(5);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.Next();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    [Test]
    procedure TwoParts()
    var
        Card: TestPage "NB Host TwoParts";
    begin
        Setup(5);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.Next();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    [Test]
    procedure HostCurrRec()
    var
        Card: TestPage "NB Host HostCurrRec";
    begin
        Setup(5);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.Next();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    [Test]
    procedure UpdateFalse()
    var
        Card: TestPage "NB Host UpdateFalse";
    begin
        Setup(5);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.Next();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    [Test]
    procedure StoredPart()
    var
        Card: TestPage "NB Host StoredPart";
    begin
        Setup(5);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.Next();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    [Test]
    procedure PartTrigger()
    var
        Card: TestPage "NB Host PartTrigger";
    begin
        Setup(5);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.Next();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    [Test]
    procedure ValueMoved()
    var
        Card: TestPage "NB Host ValueMoved";
    begin
        Setup(5);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.Next();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    [Test]
    procedure Extended()
    var
        Card: TestPage "NB Host Extended";
    begin
        Setup(5);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.Next();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    [Test]
    procedure Hidden()
    var
        Card: TestPage "NB Host Hidden";
    begin
        Setup(5);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.Next();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    [Test]
    procedure OnOpen()
    var
        Card: TestPage "NB Host OnOpen";
    begin
        Setup(5);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.Next();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    [Test]
    procedure FirstRow()
    var
        Card: TestPage "NB Host Served";
    begin
        Setup(5);
        Card.OpenEdit();
        Card.Lines.First();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    [Test]
    procedure Switched()
    var
        Card: TestPage "NB Host Served";
    begin
        Setup(5);
        Card.OpenView();
        Card.Edit().Invoke();
        Card.Lines.First();
        Card.Lines.Next();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    [Test]
    procedure MovedFromZero()
    var
        Card: TestPage "NB Host ValueMoved";
    begin
        Setup(0);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.Next();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    [Test]
    procedure NewRow()
    var
        Card: TestPage "NB Host NewRow";
    begin
        Setup(5);
        Card.OpenEdit();
        Card.Lines.New();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    local procedure Setup(Qty: Integer)
    var
        Box: Record "NB Box";
        Stock: Record "NB Stock";
        Row: Record "NB Row";
    begin
        Box.DeleteAll();
        Stock.DeleteAll();
        Row.DeleteAll();
        Box."No." := 'H';
        Box.Insert();
        Stock."Box No." := 'H';
        Stock.Line := 1;
        Stock.Qty := Qty;
        Stock.Amt := Qty;
        if Qty <> 0 then
            Stock.Insert();
        Row."Box No." := 'H';
        Row."Line No." := 10000;
        Row.Grp := 'A';
        Row.Qty := 4;
        Row.Insert();
        Row."Line No." := 20000;
        Row.Grp := 'B';
        Row.Qty := 6;
        Row.Insert();
        Commit();
        Log.Take();
    end;

    local procedure Check(Observed: Text)
    begin
        if Observed <> 'validate B;|B=9' then
            Error('%1', Observed);
    end;

    var
        Log: Codeunit "NB Log";
}

codeunit 50103 "NB Zero Tests"
{
    Subtype = Test;

    [Test]
    procedure Zero()
    var
        Card: TestPage "NB Host Zero";
    begin
        Setup(0);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.Next();
        Log.Take();
        Card.Lines.Qty.SetValue(9);
        Check(Log.Take() + '|' + Card.Lines.Grp.Value() + '=' + Card.Lines.Qty.Value());
    end;

    local procedure Setup(Qty: Integer)
    var
        Box: Record "NB Box";
        Stock: Record "NB Stock";
        Row: Record "NB Row";
    begin
        Box.DeleteAll();
        Stock.DeleteAll();
        Row.DeleteAll();
        Box."No." := 'H';
        Box.Insert();
        Stock."Box No." := 'H';
        Stock.Line := 1;
        Stock.Qty := Qty;
        Stock.Amt := Qty;
        if Qty <> 0 then
            Stock.Insert();
        Row."Box No." := 'H';
        Row."Line No." := 10000;
        Row.Grp := 'A';
        Row.Qty := 4;
        Row.Insert();
        Row."Line No." := 20000;
        Row.Grp := 'B';
        Row.Qty := 6;
        Row.Insert();
        Commit();
        Log.Take();
    end;

    local procedure Check(Observed: Text)
    begin
        if Observed <> 'validate B;|B=9' then
            Error('%1', Observed);
    end;

    var
        Log: Codeunit "NB Log";
}
