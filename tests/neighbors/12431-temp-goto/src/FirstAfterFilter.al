codeunit 79966 "NB TG FirstAfterFilter"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Setup: Codeunit "NB TG Setup";
        P: TestPage "NB TG Plain";
    begin
        Setup.Set(29, 30);
        P.OpenView();
        P.Filter.SetFilter(Kind, 'YES');
        P.First();
        if P."No.".AsInteger() <> 29 then
            Error('First: on %1', P."No.".Value());
        P.Close();
    end;
}
