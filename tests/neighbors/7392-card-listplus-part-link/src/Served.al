codeunit 78860 "NFL Served"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NFL Log";
        NoRow: Label 'Last answered No.';

    local procedure Seed(Mode: Text)
    var
        Head: Record "NFL Head";
        Line: Record "NFL Line";
        Note: Record "NFL Note";
        NumberHead: Record "NFL Number Head";
    begin
        Line.DeleteAll();
        Note.DeleteAll();
        NumberHead.DeleteAll();
        NumberHead."No." := 7;
        NumberHead.Insert();
        Head.DeleteAll();
        Head."Code" := 'H1';
        Head.Insert();
        Log.Reset(Mode);
    end;

    local procedure Assert(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>.', Expected, Actual);
    end;

    [TryFunction]
    local procedure TryOpen1(var P: TestPage "NFL Card Split")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep2(var P: TestPage "NFL Card Split")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep3(var P: TestPage "NFL Card Split")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen4(var P: TestPage "NFL Card Delayed")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep5(var P: TestPage "NFL Card Delayed")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep6(var P: TestPage "NFL Card Delayed")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen7(var P: TestPage "NFL Card Both")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep8(var P: TestPage "NFL Card Both")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep9(var P: TestPage "NFL Card Both")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen10(var P: TestPage "NFL ListPlus Both")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep11(var P: TestPage "NFL ListPlus Both")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep12(var P: TestPage "NFL ListPlus Both")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [Test]
    procedure CardSplit()
    var
        P: TestPage "NFL Card Split";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep2(P)), 'No');
        Assert(Format(TryStep3(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardDelayed()
    var
        P: TestPage "NFL Card Delayed";
    begin
        Seed('error');
        Assert(Format(TryOpen4(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep5(P)), 'No');
        Assert(Format(TryStep6(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardBoth()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen7(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep8(P)), 'No');
        Assert(Format(TryStep9(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure ListPlusBoth()
    var
        P: TestPage "NFL ListPlus Both";
    begin
        Seed('error');
        Assert(Format(TryOpen10(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep11(P)), 'No');
        Assert(Format(TryStep12(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardBoth_SecondOpenWithoutError()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen7(P)), 'Yes');
        P.Close();
        Log.Reset('');
        P.OpenEdit();
        Assert(Log.Take(), 'V(H1) NEW AGCR NEW AGCR V(H1) NEW AGCR');
        P.Close();
    end;

    [Test]
    procedure CardBoth_TrapAfterClose()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen7(P)), 'Yes');
        P.Close();
        Log.Reset('');
        P.Trap();
        Page.Run(Page::"NFL Card Both");
        Assert(Log.Take(), 'V(H1) NEW AGCR NEW AGCR V(H1) NEW AGCR');
        P.Close();
    end;
}
