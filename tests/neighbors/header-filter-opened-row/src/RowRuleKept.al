// The neighbors without a rule that main runs. Their own codeunit: no refused test runs before them.
codeunit 77448 "HFN Row Rule Kept Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "HFN Log";

    // No row triggers, and the filter keeps rows: main's answer.
    [Test]
    procedure List_Silent_Rows_Main()
    var
        P: TestPage "HFN Silent List";
    begin
        Log.Start(3, '');
        P.OpenEdit();
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(3);
        Note(P.NoCtl.Value());
        Done();
    end;

    // OnAfterGetRecord and OnAfterGetCurrRecord on a page that cannot insert: main's answer.
    [Test]
    procedure List_CurrNoInsert_Main()
    var
        P: TestPage "HFN Curr NoInsert";
    begin
        Log.Start(3, '');
        P.OpenEdit();
        P.SelCtl.SetValue(3);
        Note(P.NoCtl.Value());
        Done();
    end;

    local procedure Note(Value: Text)
    begin
        Log.Add('[' + Value + ']');
    end;

    local procedure Done()
    var
        Observed: Text;
    begin
        Observed := Log.Take();
        Error(Observed);
    end;
}
