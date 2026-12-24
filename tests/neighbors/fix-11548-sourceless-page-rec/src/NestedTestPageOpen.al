codeunit 78699 "SPM Nested Open Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TestPageOpenedInsideHostGoToKey()
    var
        Head: Record "SP Head";
        Line: Record "SP Line";
        Trace: Codeunit "SP Trace";
        Arm: Codeunit "SPM Arm";
        H: TestPage "SPM Modal Host";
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
        H.OpenView();
        Trace.Take();
        Arm.ArmOpen();
        H.GoToKey(2);
        Error('log=%1', Trace.Take());
    end;

}
