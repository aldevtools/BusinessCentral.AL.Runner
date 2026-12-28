// The values a test observed, compared with the expected ones in one error that names every difference.
codeunit 50101 "HXG Observer"
{
    var
        Seen: Dictionary of [Text, Text];
        Differences: Text;

    procedure Observe(Name: Text; Value: Text)
    begin
        Seen.Set(Name, Value);
    end;

    procedure ObserveError(Name: Text)
    begin
        Seen.Set(Name, GetLastErrorText());
    end;

    procedure Expect(Name: Text; Value: Text)
    var
        Actual: Text;
    begin
        if not Seen.Get(Name, Actual) then
            Actual := '(not observed)';
        if Actual <> Value then
            Differences += Name + ' expected ' + Value + ' but was ' + Actual + '. ';
        Seen.Remove(Name);
    end;

    procedure Verify()
    var
        Name: Text;
        Found: Text;
    begin
        foreach Name in Seen.Keys() do
            Differences += Name + ' was not expected: ' + Seen.Get(Name) + '. ';
        Found := Differences;
        Clear(Seen);
        Clear(Differences);
        if Found <> '' then
            Error(Found);
    end;
}
