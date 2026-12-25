codeunit 78865 "NFL Steps Without Try"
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
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [TryFunction]
    local procedure TryStep2(var P: TestPage "NFL Card Both")
    begin
        P.Close();
    end;

    [Test]
    procedure Card_PartLastOutsideTry()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        if P.Lines.Last() then;
    end;

    [Test]
    procedure Card_PartWriteInAssertError()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        asserterror P.Lines.Descr.SetValue('x');
    end;

    [Test]
    procedure Card_HostGoToKeyOutsideTry()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        P.GoToKey('H1');
    end;

    [Test]
    procedure Card_HostCloseInAssertError()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        asserterror begin P.Close(); Error('end'); end;
    end;

    [Test]
    procedure Card_HostCloseInTry()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        if TryStep2(P) then;
    end;
}
