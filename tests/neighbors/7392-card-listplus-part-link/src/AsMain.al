codeunit 78866 "NFL As Main"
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
    local procedure TryOpen1(var P: TestPage "NFL Card Both")
    begin
        P.OpenView();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryOpen2(var P: TestPage "NFL Card Part Read Only")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryOpen3(var P: TestPage "NFL Document Both")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep4(var P: TestPage "NFL Document Both")
    begin
        if not P.Lines.Last() then
            Error(NoRow);
    end;

    [TryFunction]
    local procedure TryStep5(var P: TestPage "NFL Document Both")
    begin
        P.Lines.Descr.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryOpen6(var P: TestPage "NFL Card Both")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [Test]
    procedure OpenView_AsMain()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        Assert(Log.Take(), 'NEW AGCR');
        P.Close();
    end;

    [Test]
    procedure PartReadOnly_AsMain()
    var
        P: TestPage "NFL Card Part Read Only";
    begin
        Seed('error');
        Assert(Format(TryOpen2(P)), 'Yes');
        Assert(Log.Take(), '');
        P.Close();
    end;

    [Test]
    procedure DocumentBoth_AsMain()
    var
        P: TestPage "NFL Document Both";
    begin
        Seed('error');
        Assert(Format(TryOpen3(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
        Assert(Format(TryStep4(P)), 'No');
        Assert(Format(TryStep5(P)), 'No');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardBoth_NoError_AsMain()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('');
        Assert(Format(TryOpen6(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR NEW AGCR V(H1) NEW AGCR');
        P.Close();
    end;
}
