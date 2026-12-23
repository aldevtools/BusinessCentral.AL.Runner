// A minimal stand-in for Probe Observer of the corpus: Observe, Expect, Verify. Not a test codeunit.
codeunit 51901 "Probe Observer"
{
    var
        Seen: Dictionary of [Text, Text];
        Wanted: Dictionary of [Text, Text];

    procedure Observe(Name: Text; Value: Text)
    begin
        Seen.Set(Name, Value);
    end;

    procedure Expect(Name: Text; Value: Text)
    begin
        Wanted.Set(Name, Value);
    end;

    procedure Verify()
    var
        Name: Text;
    begin
        foreach Name in Wanted.Keys() do
            if Seen.Get(Name) <> Wanted.Get(Name) then
                Error('%1: expected [%2] but got [%3]', Name, Wanted.Get(Name), Seen.Get(Name));
    end;
}
