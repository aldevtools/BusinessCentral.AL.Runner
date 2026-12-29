codeunit 79923 "NB TG OneRow"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TG Row" temporary;
        Setup: Codeunit "NB TG Setup";
        P: TestPage "NB TG Plain";
    begin
        Setup.Set(30, 30);
        P.OpenView();
        P.Filter.SetFilter(Kind, 'YES');
        Row."No." := 30;
        if not P.GoToRecord(Row) then
            Error('row 30 not found');
        if P."No.".AsInteger() <> 30 then
            Error('expected 30, on %1', P."No.".Value());
        P.Close();
    end;
}
