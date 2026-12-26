codeunit 50900 "NP Observer"
{
    var
        Observed: Text;
        Expected: Text;

    procedure Discard()
    begin
        Observed := '';
        Expected := '';
    end;

    procedure Observe(Name: Text; Value: Text)
    begin
        Observed := Value;
    end;

    procedure Expect(Name: Text; Value: Text)
    begin
        Expected := Value;
    end;

    procedure Verify()
    begin
        if Observed <> Expected then
            Error('%1 expected %2', Observed, Expected);
    end;
}
