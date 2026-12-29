// The observations of one test as one text (name=value|name=value), compared with the expected text.
codeunit 69160 "Probe Observer"
{
    var
        Pairs: Text;

    procedure Observe(ObservedName: Text; ObservedValue: Text)
    begin
        Pairs += ObservedName + '=' + ObservedValue + '|';
    end;

    procedure ObserveError(ObservedName: Text)
    begin
        Pairs += ObservedName + '=' + GetLastErrorCode() + '/' + GetLastErrorText() + '|';
    end;

    procedure Finish(Expected: Text)
    var
        Result: Text;
    begin
        Result := Pairs;
        Pairs := '';
        if Result <> Expected then
            Error('expected [%1] but was [%2]', Expected, Result);
    end;
}
