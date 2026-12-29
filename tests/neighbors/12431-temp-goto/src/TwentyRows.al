codeunit 79927 "NB TG TwentyRows"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TG Row" temporary;
        Setup: Codeunit "NB TG Setup";
        P: TestPage "NB TG Plain";
    begin
        Setup.Set(11, 30);
        P.OpenView();
        P.Filter.SetFilter(Kind, 'YES');
        Row."No." := 11;
        if not P.GoToRecord(Row) then
            Error('row 11 not found');
        if P."No.".AsInteger() <> 11 then
            Error('expected 11, on %1', P."No.".Value());
        Row."No." := 30;
        if not P.GoToRecord(Row) then
            Error('row 30 not found');
        if P."No.".AsInteger() <> 30 then
            Error('expected 30, on %1', P."No.".Value());
        P.Close();
    end;
}
