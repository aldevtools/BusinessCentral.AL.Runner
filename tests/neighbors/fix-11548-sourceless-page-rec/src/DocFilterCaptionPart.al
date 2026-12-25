codeunit 78687 "SP 21"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure DocFilterCaptionPart()
    var
        Head: Record "SP Head";
        Line: Record "SP Line";
        Trace: Codeunit "SP Trace";
        H: TestPage "SP Doc Caption";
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
        H.Filter.SetFilter("No.", '2..');
        Error('log=%1', Trace.Take());
    end;
}
