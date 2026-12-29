codeunit 79928 "NB TG NoRow"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TG Row" temporary;
        Setup: Codeunit "NB TG Setup";
        P: TestPage "NB TG Plain";
    begin
        Setup.Set(99, 99);
        P.OpenView();
        P.Filter.SetFilter(Kind, 'YES');
        if P."No.".Value() <> '' then
            Error('expected no row, on %1', P."No.".Value());
        P.Close();
    end;
}
