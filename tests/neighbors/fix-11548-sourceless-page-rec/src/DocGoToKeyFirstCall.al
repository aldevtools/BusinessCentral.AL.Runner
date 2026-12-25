codeunit 78655 "SP 0"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure DocGoToKeyFirstCall()
    var
        Head: Record "SP Head";
        Line: Record "SP Line";
        Trace: Codeunit "SP Trace";
        H: TestPage "SP Doc";
        i: Integer;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        for i := 1 to 3 do begin
            Head."No." := i;
            Head.Insert();
            Line."Head No." := i;
            Line."Line No." := i * 10000;
            Line.Insert();
        end;
        Trace.Take();
        H.OpenView();
        H.GoToKey(2);
        Error('log=%1', Trace.Take());
    end;
}
