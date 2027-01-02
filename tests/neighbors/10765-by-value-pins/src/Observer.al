// Compares what a test saw with what it expects, in the order of the calls.
codeunit 57260 "BP Observer"
{
    var
        Seen: Text;
        Wanted: Text;

    procedure Observe(Name: Text; Value: Text)
    begin
        Seen += Name + '=' + Value + ';';
    end;

    procedure Expect(Name: Text; Value: Text)
    begin
        Wanted += Name + '=' + Value + ';';
    end;

    procedure Verify()
    begin
        if (Seen <> Wanted) or (Seen = '') then
            Error('expected %1 but was %2', Wanted, Seen);
    end;
}
