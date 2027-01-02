codeunit 79830 "NB HVS Tests"
{
    Subtype = Test;

    [Test]
    procedure EmptyList()
    var
        P: TestPage "NB HVS List";
    begin
        Empty();
        P.OpenView();
        Check(P.Quantity.HideValue(), 'EmptyList');
    end;

    [Test]
    procedure EmptyCard()
    var
        P: TestPage "NB HVS Card";
    begin
        Empty();
        P.OpenView();
        Check(P.Quantity.HideValue(), 'EmptyCard');
    end;

    [Test]
    procedure OpenNewList()
    var
        P: TestPage "NB HVS List";
    begin
        Seed();
        P.OpenNew();
        Check(P.Quantity.HideValue(), 'OpenNewList');
    end;

    [Test]
    procedure OpenNewCard()
    var
        P: TestPage "NB HVS Card";
    begin
        Seed();
        P.OpenNew();
        Check(P.Quantity.HideValue(), 'OpenNewCard');
    end;

    local procedure Check(Condition: Boolean; Step: Text)
    begin
        if not Condition then
            Error('%1', Step);
    end;

    local procedure Empty()
    var
        Row: Record "NB HVS Row";
    begin
        Row.DeleteAll();
    end;

    local procedure Seed()
    var
        Row: Record "NB HVS Row";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Flag := true;
        Row.Insert();
    end;
}

codeunit 79831 "NB HVS Unmeasured"
{
    Subtype = Test;

    [Test]
    procedure NewAfterLast()
    var
        P: TestPage "NB HVS List";
    begin
        Seed();
        P.OpenEdit();
        P.Last();
        P.New();
        Check(P.Quantity.HideValue(), 'NewAfterLast');
    end;

    [Test]
    procedure NewWithoutMove()
    var
        P: TestPage "NB HVS List";
    begin
        Seed();
        P.OpenEdit();
        P.New();
        Check(P.Quantity.HideValue(), 'NewWithoutMove');
    end;

    [Test]
    procedure CardNew()
    var
        P: TestPage "NB HVS Card";
    begin
        Seed();
        P.OpenEdit();
        P.New();
        Check(P.Quantity.HideValue(), 'CardNew');
    end;

    [Test]
    procedure EmptyThenFirst()
    var
        P: TestPage "NB HVS List";
    begin
        Empty();
        P.OpenView();
        if P.First() then;
        Check(P.Quantity.HideValue(), 'EmptyThenFirst');
    end;

    [Test]
    procedure EmptyEdit()
    var
        P: TestPage "NB HVS Card";
    begin
        Empty();
        P.OpenEdit();
        Check(P.Quantity.HideValue(), 'EmptyEdit');
    end;

    [Test]
    procedure OpenNewThenWrite()
    var
        P: TestPage "NB HVS Card";
    begin
        Seed();
        P.OpenNew();
        P.NoCtl.SetValue('Z');
        Check(P.Quantity.HideValue(), 'OpenNewThenWrite');
    end;

    local procedure Check(Condition: Boolean; Step: Text)
    begin
        if not Condition then
            Error('%1', Step);
    end;

    local procedure Empty()
    var
        Row: Record "NB HVS Row";
    begin
        Row.DeleteAll();
    end;

    local procedure Seed()
    var
        Row: Record "NB HVS Row";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Flag := true;
        Row.Insert();
    end;
}
