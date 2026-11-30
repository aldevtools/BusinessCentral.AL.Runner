// A small stand-in for the corpus fixture "Probe Observer" (69160): Observe and Expect by name, Verify fails on the first mismatch.
codeunit 69160 "Probe Observer"
{
    var
        Seen: Dictionary of [Text, Text];
        Wanted: List of [Text];
        WantedValues: List of [Text];

    procedure Observe(ObservedName: Text; ObservedValue: Text)
    begin
        Seen.Set(ObservedName, ObservedValue);
    end;

    procedure Expect(ObservedName: Text; ExpectedValue: Text)
    begin
        Wanted.Add(ObservedName);
        WantedValues.Add(ExpectedValue);
    end;

    procedure Verify()
    var
        i: Integer;
        Got: Text;
        Diffs: Text;
    begin
        for i := 1 to Wanted.Count() do begin
            if not Seen.Get(Wanted.Get(i), Got) then
                Got := '<none>';
            if Got <> WantedValues.Get(i) then
                Diffs += Wanted.Get(i) + ': ' + Got + ' (expected ' + WantedValues.Get(i) + '); ';
        end;
        if Diffs <> '' then
            Error(Diffs);
    end;
}
