codeunit 69160 "Probe Observer"
{
    var
        Pairs: Text;

    procedure Observe(ObservedName: Text; ObservedValue: Text)
    var
        Rs: Text[1];
        Us: Text[1];
    begin
        Rs[1] := 9246;
        Us[1] := 9247;
        Pairs += ObservedName + Us + ObservedValue + Rs;
    end;

    procedure Finish()
    var
        P: Text;
    begin
        P := Pairs;
        Pairs := '';
        Error('OBSERVE:' + P);
    end;
}
