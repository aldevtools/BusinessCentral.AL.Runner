codeunit 51003 "Probe Observer"
{
    var
        Pairs: Text;
        Expected: Text;

    procedure Observe(ObservedName: Text; ObservedValue: Text)
    begin
        Pairs += ObservedName + '=' + ObservedValue + ';';
    end;

    procedure ObserveError(ObservedName: Text)
    begin
        Observe(ObservedName + '|text', GetLastErrorText());
        Observe(ObservedName + '|code', GetLastErrorCode());
        ClearLastError();
    end;

    procedure Expect(ExpectedName: Text; ExpectedValue: Text)
    begin
        Expected += ExpectedName + '=' + ExpectedValue + ';';
    end;

    procedure Verify()
    var
        GotList: List of [Text];
        WantList: List of [Text];
        Pair: Text;
        Got: Text;
        Want: Text;
    begin
        Got := Pairs;
        Want := Expected;
        Pairs := '';
        Expected := '';
        GotList := Got.Split(';');
        WantList := Want.Split(';');
        foreach Pair in WantList do
            if not GotList.Contains(Pair) then
                Error('missing %1; got %2', Pair, Got);
        if GotList.Count() <> WantList.Count() then
            Error('got %1 want %2', Got, Want);
    end;
}
