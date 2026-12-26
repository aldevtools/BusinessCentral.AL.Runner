codeunit 69160 "Probe Observer"
{
    var
        Wrong: Text;
        Actuals: Dictionary of [Text, Text];

    procedure Observe(Name: Text; Value: Text)
    begin
        Actuals.Set(Name, Value);
    end;

    procedure Expect(Name: Text; Value: Text)
    begin
        if Actuals.Get(Name) <> Value then
            Wrong += StrSubstNo('%1: expected <%2>, actual <%3>; ', Name, Value, Actuals.Get(Name));
    end;

    procedure Verify()
    begin
        if Wrong <> '' then
            Error(Wrong);
    end;
}
