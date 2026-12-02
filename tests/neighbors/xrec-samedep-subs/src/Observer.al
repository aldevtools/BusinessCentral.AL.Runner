// A small stand-in for the corpus "Probe Observer" (69160): Expect compares with the value Observe stored; Verify fails
// on the first difference.
codeunit 78298 "Probe Observer"
{
    var
        Observed: Dictionary of [Text, Text];
        Expected: Dictionary of [Text, Text];

    procedure Observe(ObservedName: Text; ObservedValue: Text)
    begin
        Observed.Set(ObservedName, ObservedValue);
    end;

    procedure Expect(ExpectedName: Text; ExpectedValue: Text)
    begin
        Expected.Set(ExpectedName, ExpectedValue);
    end;

    procedure Verify()
    var
        Name: Text;
        Got: Text;
    begin
        foreach Name in Expected.Keys() do begin
            if not Observed.Get(Name, Got) then
                Got := '<missing>';
            if Got <> Expected.Get(Name) then
                Error('%1: expected <%2>, got <%3>', Name, Expected.Get(Name), Got);
        end;
    end;
}
