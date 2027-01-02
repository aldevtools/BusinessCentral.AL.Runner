// Last codeunit of the app: a refused test leaves state behind, so nothing runs after these.
codeunit 58703 "NB FC Tests Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Trace: Codeunit "NB FC Log";

    local procedure OneRow()
    var
        Row: Record "NB FC Row";
    begin
        Row.DeleteAll();
        Row.Id := 10;
        Row.Num := 1;
        Row.Insert();
        Trace.Reset();
    end;

    [Test]
    procedure Card_OnFindRecord()
    var
        Card: TestPage "NB FC Find Card";
    begin
        OneRow();
        Card.OpenEdit();
        Card.Delete.Invoke();
        Error(Trace.Get());
    end;

    // Main refuses this one too: a card without a source table whose close subscriber raises.
    [Test]
    procedure NoSource_CloseRaisesOnClose()
    var
        Card: TestPage "NB FC No Source Card";
    begin
        OneRow();
        Card.OpenEdit();
        Trace.SetRaiseClose(true);
        Card.Close();
        Trace.Add(GetLastErrorCode() + '|' + GetLastErrorText());
        Error(Trace.Get());
    end;
}
