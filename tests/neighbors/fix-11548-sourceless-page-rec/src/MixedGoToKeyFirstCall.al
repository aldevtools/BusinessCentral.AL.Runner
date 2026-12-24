codeunit 78664 "SP 9"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure MixedGoToKeyFirstCall()
    var
        Head: Record "SP Head";
        Line: Record "SP Line";
        Trace: Codeunit "SP Trace";
        H: TestPage "SP Mixed";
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
        if H.Linked."Line No.".AsInteger() <> 20000 then Error('linked part not read: %1', H.Linked."Line No.".Value);
        Error('log=%1', Trace.Take());
    end;
}
