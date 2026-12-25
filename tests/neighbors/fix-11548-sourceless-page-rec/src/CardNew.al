codeunit 78669 "SP 14"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CardNew()
    var
        Head: Record "SP Head";
        Line: Record "SP Line";
        Trace: Codeunit "SP Trace";
        H: TestPage "SP Card";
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
        H.New();
        Error('log=%1', Trace.Take());
    end;
}
