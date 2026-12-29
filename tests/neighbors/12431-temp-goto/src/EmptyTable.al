codeunit 79982 "NB TG EmptyTable"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Setup: Codeunit "NB TG Setup";
        P: TestPage "NB TG Empty";
    begin
        Setup.Set(29, 30);
        P.OpenView();
        P.Filter.SetFilter(Kind, 'YES');
        if P."No.".Value() <> '' then
            Error('expected no row, on %1', P."No.".Value());
        P.Close();
    end;
}
