// The reporter's shape of issue 9548 as corpus pull request 1669 measures it (Reporter_AsserterrorSetPastAndBack).
codeunit 50527 "NB DVR3 Reporter"
{
    Subtype = Test;

    local procedure SetPastAndBack(var X: Decimal)
    begin
        X := 10000000000000000.0;
        X := 5;
    end;

    [Test]
    procedure Reporter_AsserterrorSetPastAndBack()
    var
        LRow: Record "NB DVR3 Row";
        Check: Record "NB DVR3 Row";
        Got: Text;
    begin
        LRow.DeleteAll();
        LRow.Id := 2;
        LRow.Amount := 1;
        LRow.Insert();
        asserterror SetPastAndBack(LRow.Amount);
        Got := GetLastErrorText() + ' | ' + GetLastErrorCode() + '; amount ' + Format(LRow.Amount) + '; row_after ' + Format(Check.Get(2));
        if Got <> 'The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; amount 1; row_after No' then
            Error('%1', Got);
    end;
}
