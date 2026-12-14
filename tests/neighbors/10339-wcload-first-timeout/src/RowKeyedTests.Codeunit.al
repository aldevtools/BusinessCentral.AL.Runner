// What a list shows per row of its repeater (a page-variable control, an Editable expression) after moves, on keys of
// several shapes, and after First steps up over many rows above the rows a list holds.
codeunit 88468 "NB RK Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "NB RK Assert";

    [Test]
    procedure CodeKey_NextNextPrevious_ShowsTheRowsVariable()
    var
        Row: Record "NB RK Code Row";
        P: TestPage "NB RK Code List";
        i: Integer;
    begin
        for i := 1 to 5 do begin
            Row."No." := 'C' + Format(i);
            Row.Amount := i;
            Row.Insert();
        end;
        P.OpenEdit();
        P.Next();
        P.Next();
        P.Previous();
        Assert.Equal('20', P.Shown.Value(), 'Shown on C2');
        Assert.Equal(true, P.AmountCtl.Editable(), 'Editable on C2');
        P.Previous();
        Assert.Equal('10', P.Shown.Value(), 'Shown on C1');
        Assert.Equal(false, P.AmountCtl.Editable(), 'Editable on C1');
        P.Close();
    end;

    [Test]
    procedure OptionDateKey_NextNextPrevious_ShowsTheRowsVariable()
    var
        Row: Record "NB RK Pair Row";
        P: TestPage "NB RK Pair List";
        i: Integer;
    begin
        for i := 1 to 5 do begin
            Row.Kind := Row.Kind::Day;
            Row.Start := DMY2Date(1, 1, 2026) + i;
            Row.Amount := i;
            Row.Insert();
        end;
        Row.Kind := Row.Kind::Week;
        Row.Start := DMY2Date(1, 1, 2026) + 1;
        Row.Amount := 7;
        Row.Insert();
        P.OpenEdit();
        P.Last();
        Assert.Equal('70', P.Shown.Value(), 'Shown on the Week row');
        P.Previous();
        P.Previous();
        P.Next();
        Assert.Equal('50', P.Shown.Value(), 'Shown on day 5');
        Assert.Equal(false, P.AmountCtl.Editable(), 'Editable on day 5');
        P.Close();
    end;

    [Test]
    procedure DecimalKey_NextNextPrevious_ShowsTheRowsVariable()
    var
        Row: Record "NB RK Dec Row";
        P: TestPage "NB RK Dec List";
        i: Integer;
    begin
        for i := 1 to 4 do begin
            Row.Value := i + 0.5;
            Row.Amount := i;
            Row.Insert();
        end;
        P.OpenEdit();
        P.Next();
        P.Next();
        P.Previous();
        Assert.Equal('20', P.Shown.Value(), 'Shown on 2.5');
        Assert.Equal(true, P.AmountCtl.Editable(), 'Editable on 2.5');
        P.Close();
    end;

    [Test]
    procedure ManyRows_NextThroughAll_ShowsTheLastRowsVariable()
    var
        Row: Record "NB RK Int Row";
        P: TestPage "NB RK Int List";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to 3000 do begin
            Row."Entry No." := i;
            Row.Amount := i;
            Row.Insert();
        end;
        P.OpenView();
        for i := 1 to 2999 do
            P.Next();
        Assert.Equal('30000', P.Shown.Value(), 'Shown on the last row');
        P.Previous();
        Assert.Equal('29990', P.Shown.Value(), 'Shown on the row before it');
        P.Close();
    end;

    [Test]
    procedure ManyRowsAbove_RunOnARow_First_StepsUpToTheFirstRow()
    var
        Row: Record "NB RK Int Row";
        P: TestPage "NB RK Int List";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to 3000 do begin
            Row."Entry No." := i;
            Row.Amount := i;
            Row.Insert();
        end;
        Row.Get(2000);
        P.Trap();
        Page.Run(Page::"NB RK Int List", Row);
        Assert.Equal('20000', P.Shown.Value(), 'Shown at the open');
        Assert.Equal(true, P.First(), 'First');
        Assert.Equal('10', P.Shown.Value(), 'Shown on the first row');
        P.Close();
    end;
}

codeunit 88469 "NB RK Assert"
{
    procedure Equal(Expected: Variant; Actual: Variant; What: Text)
    begin
        if Format(Expected) <> Format(Actual) then
            Error('%1: expected %2, got %3', What, Format(Expected), Format(Actual));
    end;
}
