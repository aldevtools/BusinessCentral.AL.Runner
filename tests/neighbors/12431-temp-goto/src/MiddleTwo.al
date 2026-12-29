codeunit 79922 "NB TG MiddleTwo"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TG Row" temporary;
        Setup: Codeunit "NB TG Setup";
        P: TestPage "NB TG Plain";
    begin
        Setup.Set(5, 6);
        P.OpenView();
        P.Filter.SetFilter(Kind, 'YES');
        Row."No." := 5;
        if not P.GoToRecord(Row) then
            Error('row 5 not found');
        if P."No.".AsInteger() <> 5 then
            Error('expected 5, on %1', P."No.".Value());
        Row."No." := 6;
        if not P.GoToRecord(Row) then
            Error('row 6 not found');
        if P."No.".AsInteger() <> 6 then
            Error('expected 6, on %1', P."No.".Value());
        P.Close();
    end;
}
