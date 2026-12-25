codeunit 78693 "SP 23"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PlusActionGoToKey()
    var
        Head: Record "SP Head";
        Line: Record "SP Line";
        Trace: Codeunit "SP Trace";
        H: TestPage "SP Plus Mark";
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
        H.OpenEdit();
        H.Mark.Invoke();
        H.GoToKey(2);
        Error('log=%1', Trace.Take());
    end;
}
