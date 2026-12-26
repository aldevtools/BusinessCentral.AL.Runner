// The host table holds a Blob: on main a page variable SetValue there counts as an unsaved edit of the host.
codeunit 79903 "PN Validate Tests"
{
    Subtype = Test;
    var Log: Codeunit "PN Log";
    local procedure Setup(var Head: Record "PN Note Head")
    var Line: Record "PN Line"; I: Integer;
    begin
        for I := 1 to 2 do begin Line.Init(); Line.Doc := 'S1'; Line."Line No." := I; Line.Cust := 1; Line.Insert(); end;
        Head.Id := 1; Head.Insert();
    end;
    [ModalPageHandler] procedure H_Idle(var Lookup: TestPage "PN Host Idle")
    var Value: Text;
    begin
        Log.Take();
        Lookup.MenuCtl.SetValue(1);
        Value := Lookup.Lines.DocCtl.Value;
        Error('%1 [%2]', Value, Log.Take());
    end;
    [Test] [HandlerFunctions('H_Idle')] procedure Idle_Validate_Read()
    var Head: Record "PN Note Head"; Lookup: Page "PN Host Idle";
    begin
        Setup(Head);
        Lookup.SetRecord(Head);
        Lookup.LookupMode(true);
        Lookup.RunModal();
    end;
    [ModalPageHandler] procedure H_Asks(var Lookup: TestPage "PN Host Asks")
    var Value: Text;
    begin
        Log.Take();
        Lookup.MenuCtl.SetValue(1);
        Value := Lookup.Lines.DocCtl.Value;
        Error('%1 [%2]', Value, Log.Take());
    end;
    [Test] [HandlerFunctions('H_Asks')] procedure Asks_Validate_Read()
    var Head: Record "PN Note Head"; Lookup: Page "PN Host Asks";
    begin
        Setup(Head);
        Lookup.SetRecord(Head);
        Lookup.LookupMode(true);
        Lookup.RunModal();
    end;
}
