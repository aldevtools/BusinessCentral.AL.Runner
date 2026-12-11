// The reporter's three tests (al-runner issue 10709), with a local check in place of Library Assert.
codeunit 50713 "NPX Repros"
{
    Subtype = Test;

    local procedure Check(Got: Boolean; Want: Boolean; What: Text)
    begin
        if Got <> Want then
            Error('%1: got %2, want %3', What, Got, Want);
    end;

    local procedure PrepareTheRow()
    var
        Line: Record "NPX Line";
    begin
        Line.DeleteAll();
        Line."No." := 'L1';
        Line.Quantity := 8;
        Line.Insert();
    end;

    [Test]
    procedure AFieldOfThePartIsNotEditableWhileThePartExpressionIsFalse()
    var
        TP: TestPage "NPX Card";
    begin
        PrepareTheRow();
        TP.OpenEdit();
        Check(TP.Lines.Quantity.Editable(), false, 'Quantity while Reason is blank');
    end;

    [Test]
    procedure AFieldOfThePartIsEditableOnceThePartExpressionIsTrue()
    var
        TP: TestPage "NPX Card";
    begin
        PrepareTheRow();
        TP.OpenEdit();
        TP.ReasonField.SetValue('Winter break');
        Check(TP.Lines.Quantity.Editable(), true, 'Quantity once Reason is typed');
    end;

    [Test]
    procedure AFieldOfThePartIsNotEditableAgainOnceTheReasonIsCleared()
    var
        TP: TestPage "NPX Card";
    begin
        PrepareTheRow();
        TP.OpenEdit();
        TP.ReasonField.SetValue('Winter break');
        TP.ReasonField.SetValue('');
        Check(TP.Lines.Quantity.Editable(), false, 'Quantity once Reason is cleared again');
    end;
}
