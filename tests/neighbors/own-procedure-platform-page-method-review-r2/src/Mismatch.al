// SetSelectionFilter into a record of another table. Its own codeunit with the higher id: it runs after the other
// tests, so a refusal here is not named in their messages.
codeunit 65362 "OPR2 Mismatch Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "OPR2 Log";

    local procedure Selection(Own: Boolean; Rows: Boolean)
    var
        R: Record "OPR2 Row";
        P: TestPage "OPR2 SelOwn";
        N: TestPage "OPR2 SelNone";
    begin
        Log.Take();
        R.DeleteAll();
        if Rows then begin
            R.PK := 1;
            R.Insert();
        end;
        if Own then begin
            P.OpenView();
            P.Go.Invoke();
        end else begin
            N.OpenView();
            N.Go.Invoke();
        end;
        Error('%1', Log.Take());
    end;

    [Test]
    procedure Mismatch_CurrPage_Own_Empty() begin Selection(true, false); end;
    [Test]
    procedure Mismatch_CurrPage_Own_Row() begin Selection(true, true); end;
    [Test]
    procedure Mismatch_CurrPage_NoOwn_Empty() begin Selection(false, false); end;
    [Test]
    procedure Mismatch_CurrPage_NoOwn_Row() begin Selection(false, true); end;

    [Test]
    procedure Mismatch_PageVariable_Own()
    var
        P: Page "OPR2 SelOwn";
        B: Record "OPR2 Other";
    begin
        P.SetSelectionFilter(B);
        Error('returned');
    end;

    [Test]
    procedure Mismatch_PageVariable_NoOwn()
    var
        P: Page "OPR2 SelNone";
        B: Record "OPR2 Other";
    begin
        P.SetSelectionFilter(B);
        Error('returned');
    end;
}
