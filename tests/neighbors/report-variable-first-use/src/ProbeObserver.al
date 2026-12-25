// Stand-in for the corpus codeunit "Probe Observer": Verify fails with every expected value that differs, and shows the observed one.
codeunit 50349 "Probe Observer"
{
    var
        Seen: Dictionary of [Text, Text];
        Diffs: Text;

    procedure Observe(Name: Text; Value: Text)
    begin
        Seen.Set(Name, Value);
    end;

    procedure Expect(Name: Text; Value: Text)
    var
        Got: Text;
    begin
        if not Seen.Get(Name, Got) then
            Got := '(not observed)';
        if Got <> Value then
            Diffs += Name + ': want [' + Value + '] got [' + Got + '] ';
    end;

    procedure Verify()
    begin
        if Diffs <> '' then
            Error(Diffs);
    end;
}
