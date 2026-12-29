codeunit 79926 "NB TG NineteenRows"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TG Row" temporary;
        Setup: Codeunit "NB TG Setup";
        P: TestPage "NB TG Plain";
    begin
        Setup.Set(12, 30);
        P.OpenView();
        P.Filter.SetFilter(Kind, 'YES');
        Row."No." := 12;
        if not P.GoToRecord(Row) then
            Error('row 12 not found');
        if P."No.".AsInteger() <> 12 then
            Error('expected 12, on %1', P."No.".Value());
        Row."No." := 30;
        if not P.GoToRecord(Row) then
            Error('row 30 not found');
        if P."No.".AsInteger() <> 30 then
            Error('expected 30, on %1', P."No.".Value());
        P.Close();
    end;
}
