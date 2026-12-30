codeunit 79924 "NB TG FiveRows"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TG Row" temporary;
        Setup: Codeunit "NB TG Setup";
        P: TestPage "NB TG Plain";
    begin
        Setup.Set(26, 30);
        P.OpenView();
        P.Filter.SetFilter(Kind, 'YES');
        Row."No." := 26;
        if not P.GoToRecord(Row) then
            Error('row 26 not found');
        if P."No.".AsInteger() <> 26 then
            Error('expected 26, on %1', P."No.".Value());
        Row."No." := 30;
        if not P.GoToRecord(Row) then
            Error('row 30 not found');
        if P."No.".AsInteger() <> 30 then
            Error('expected 30, on %1', P."No.".Value());
        Row."No." := 28;
        if not P.GoToRecord(Row) then
            Error('row 28 not found');
        if P."No.".AsInteger() <> 28 then
            Error('expected 28, on %1', P."No.".Value());
        P.Close();
    end;
}
