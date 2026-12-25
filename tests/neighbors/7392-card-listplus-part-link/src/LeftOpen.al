codeunit 78864 "NFL Left Open"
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

    [Test]
    procedure CardNotClosed()
    var
        P: TestPage "NFL Card Both";
    begin
        Seed('error');
        Assert(Format(TryOpen1(P)), 'Yes');
        Assert(Log.Take(), 'V(H1) NEW AGCR');
    end;
}
