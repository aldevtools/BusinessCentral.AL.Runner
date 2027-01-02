codeunit 79810 "NB HV Tests"
{
    Subtype = Test;

    [Test]
    procedure ListServed()
    var
        P: TestPage "NB HV Plain List";
    begin
        Seed();
        P.OpenView();
        Check(P.Quantity.HideValue(), 'row A');
        P.Next();
        Check(not P.Quantity.HideValue(), 'row B');
    end;

    [Test]
    procedure ListServedAfterLast()
    var
        P: TestPage "NB HV Plain List";
    begin
        Seed();
        P.OpenEdit();
        P.Last();
        Check(not P.Quantity.HideValue(), 'Last');
        P.First();
        Check(P.Quantity.HideValue(), 'First');
    end;

    [Test]
    procedure FormsNot()
    var
        P: TestPage "NB HV Forms List";
    begin
        Seed();
        P.OpenView();
        Check(not P.NotCtl.HideValue(), 'FormsNot');
    end;

    [Test]
    procedure FormsZero()
    var
        P: TestPage "NB HV Forms List";
    begin
        Seed();
        P.OpenView();
        Check(P.CmpCtl.HideValue(), 'FormsZero');
    end;

    [Test]
    procedure FormsVariable()
    var
        P: TestPage "NB HV Forms List";
    begin
        Seed();
        P.OpenView();
        Check(P.VarCtl.HideValue(), 'FormsVariable');
    end;

    [Test]
    procedure FormsPrevious()
    var
        P: TestPage "NB HV Forms List";
    begin
        Seed();
        P.OpenView();
        P.Next();
        P.Previous();
        Check(P.VarCtl.HideValue(), 'FormsPrevious');
    end;

    [Test]
    procedure FormsCard()
    var
        P: TestPage "NB HV Forms Card";
    begin
        Seed();
        P.OpenView();
        Check(P.VarCtl.HideValue(), 'FormsCard');
    end;

    local procedure Check(Condition: Boolean; Step: Text)
    begin
        if not Condition then
            Error(Step);
    end;

    local procedure Seed()
    var
        Row: Record "NB HV Row";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Flag := true;
        Row.Insert();
        Row."No." := 'B';
        Row.Flag := false;
        Row.Quantity := 5;
        Row.Insert();
    end;
}

codeunit 79811 "NB HV Unmeasured"
{
    Subtype = Test;

    [Test]
    procedure OneTriggerVariable()
    var
        P: TestPage "NB HV One Trigger List";
    begin
        Seed();
        P.OpenView();
        Check(P.VarCtl.HideValue(), 'OneTriggerVariable');
    end;

    [Test]
    procedure CardEdit()
    var
        P: TestPage "NB HV Plain Card";
    begin
        Seed();
        P.OpenEdit();
        Check(P.Quantity.HideValue(), 'CardEdit');
    end;

    [Test]
    procedure PreviousAnsweredNo()
    var
        P: TestPage "NB HV Plain List";
    begin
        Seed();
        P.OpenView();
        if P.Previous() then;
        Check(P.Quantity.HideValue(), 'PreviousAnsweredNo');
    end;

    [Test]
    procedure BackFromNewLine()
    var
        P: TestPage "NB HV Plain List";
    begin
        Seed();
        P.OpenEdit();
        P.Last();
        P.Next();
        P.First();
        Check(P.Quantity.HideValue(), 'BackFromNewLine');
    end;

    [Test]
    procedure OpenNewThenFirst()
    var
        P: TestPage "NB HV Plain List";
    begin
        Seed();
        P.OpenNew();
        P.First();
        Check(P.Quantity.HideValue(), 'OpenNewThenFirst');
    end;

    [Test]
    procedure LiteralSibling()
    var
        P: TestPage "NB HV Literal Sibling";
    begin
        Seed();
        P.OpenView();
        Check(P.Quantity.HideValue(), 'LiteralSibling');
    end;

    [Test]
    procedure ArithmeticSibling()
    var
        P: TestPage "NB HV Arithmetic Sibling";
    begin
        Seed();
        P.OpenView();
        Check(P.Quantity.HideValue(), 'ArithmeticSibling');
    end;

    [Test]
    procedure XorSibling()
    var
        P: TestPage "NB HV Xor Sibling";
    begin
        Seed();
        P.OpenView();
        Check(P.Quantity.HideValue(), 'XorSibling');
    end;

    [Test]
    procedure ListServedAfterFlagWrite()
    var
        P: TestPage "NB HV List";
    begin
        Seed();
        P.OpenEdit();
        P.FlagCtl.SetValue(false);
        Check(not P.Quantity.HideValue(), 'field live');
    end;

    [Test]
    procedure ListNewFieldServed()
    var
        P: TestPage "NB HV List";
    begin
        Seed();
        P.OpenEdit();
        P.New();
        Check(not P.Quantity.HideValue() and P.NotCtl.HideValue(), 'new line');
    end;

    [Test]
    procedure CardServed()
    var
        P: TestPage "NB HV Card";
    begin
        Seed();
        P.OpenView();
        Check(P.Quantity.HideValue(), 'card row A');
    end;

    [Test]
    procedure ListNot()
    var
        P: TestPage "NB HV List";
    begin
        Seed();
        P.OpenView();
        Check(not P.NotCtl.HideValue(), 'not');
    end;

    [Test]
    procedure ListZero()
    var
        P: TestPage "NB HV List";
    begin
        Seed();
        P.OpenView();
        Check(P.CmpCtl.HideValue(), 'zero');
    end;

    [Test]
    procedure ListPrevious()
    var
        P: TestPage "NB HV List";
    begin
        Seed();
        P.OpenView();
        P.Next();
        P.Previous();
        Check(P.Quantity.HideValue(), 'Previous');
    end;

    [Test]
    procedure ListNotVariable()
    var
        P: TestPage "NB HV List";
    begin
        Seed();
        P.OpenView();
        Check(not P.NotVarCtl.HideValue(), 'not variable');
    end;

    [Test]
    procedure ListGreater()
    var
        P: TestPage "NB HV List";
    begin
        Seed();
        P.OpenView();
        Check(not P.GreaterCtl.HideValue(), 'greater');
    end;

    [Test]
    procedure ListTextEquals()
    var
        P: TestPage "NB HV List";
    begin
        Seed();
        P.OpenView();
        Check(not P.TextCtl.HideValue(), 'text equals');
    end;

    [Test]
    procedure ListWriteOtherField()
    var
        P: TestPage "NB HV List";
    begin
        Seed();
        P.OpenEdit();
        P.NameCtl.SetValue('x');
        Check(P.Quantity.HideValue(), 'after text write');
    end;

    [Test]
    procedure ListPageVariable()
    var
        P: TestPage "NB HV List";
    begin
        Seed();
        P.OpenView();
        Check(P.VarCtl.HideValue(), 'page variable');
    end;

    [Test]
    procedure ListSetFilter()
    var
        P: TestPage "NB HV List";
    begin
        Seed();
        P.OpenView();
        P.Filter.SetFilter("No.", 'A');
        Check(P.Quantity.HideValue(), 'after filter');
    end;

    [Test]
    procedure ListMoveAnsweredNo()
    var
        P: TestPage "NB HV List";
    begin
        Seed();
        P.OpenView();
        P.Last();
        if P.Next() then;
        Check(not P.Quantity.HideValue(), 'after Next answered No');
    end;

    [Test]
    procedure CardGrouped()
    var
        P: TestPage "NB HV Card";
    begin
        Seed();
        P.OpenView();
        Check(P.Grouped.HideValue(), 'grouped');
    end;

    [Test]
    procedure CardAfterAction()
    var
        P: TestPage "NB HV Card";
    begin
        Seed();
        P.OpenView();
        P.Act.Invoke();
        Check(P.Quantity.HideValue(), 'after action');
    end;

    [Test]
    procedure Document()
    var
        P: TestPage "NB HV Document";
    begin
        Seed();
        P.OpenView();
        Check(P.Quantity.HideValue(), 'document');
    end;

    [Test]
    procedure TemporarySource()
    var
        P: TestPage "NB HV Temp List";
    begin
        P.OpenView();
        Check(not P.Quantity.HideValue(), 'temporary');
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure OpenedByAl()
    begin
        Seed();
        Page.RunModal(Page::"NB HV Card");
    end;

    [ModalPageHandler]
    procedure CardHandler(var P: TestPage "NB HV Card")
    begin
        Check(P.Quantity.HideValue(), 'handler');
    end;

    local procedure Check(Condition: Boolean; Step: Text)
    begin
        if not Condition then
            Error(Step);
    end;

    local procedure Seed()
    var
        Row: Record "NB HV Row";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Flag := true;
        Row.Insert();
        Row."No." := 'B';
        Row.Flag := false;
        Row.Quantity := 5;
        Row.Insert();
    end;
}
