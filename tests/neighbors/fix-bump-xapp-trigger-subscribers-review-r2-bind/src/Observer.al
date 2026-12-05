codeunit 69160 "Probe Observer"
{
    var
        Got: Dictionary of [Text, Text];
        Want: Dictionary of [Text, Text];

    procedure Observe(KeyName: Text; Value: Text)
    begin
        Got.Set(KeyName, Value);
    end;

    procedure Expect(KeyName: Text; Value: Text)
    begin
        Want.Set(KeyName, Value);
    end;

    procedure Verify()
    var
        K: Text;
        G: Text;
        Diff: Text;
    begin
        foreach K in Want.Keys() do begin
            if not Got.Get(K, G) then G := '<missing>';
            if G <> Want.Get(K) then
                Diff += K + ': got ' + G + ' want ' + Want.Get(K) + '; ';
        end;
        if Diff <> '' then
            Error(Diff);
    end;
}
