codeunit 69160 "Probe Observer"
{
    SingleInstance = true;

    var
        Seen: Text;

    procedure Observe(Name: Text; Value: Text)
    begin
        if Seen <> '' then
            Seen += '; ';
        Seen += Name + '=' + Value;
    end;

    procedure Discard()
    begin
        Clear(Seen);
    end;

    /// Compares what the test observed with what BC 28.5 gave for the same test.
    procedure Check(Want: Text)
    var
        Got: Text;
    begin
        Got := Seen;
        Clear(Seen);
        if Got <> Want then
            Error('want [%1] got [%2]', Want, Got);
    end;
}
