namespace NB10494.Split;

// A log of the same name as the main app's "NB10494 Log", in a namespace of its own (review of runner PR 10507, round 4):
// a SingleInstance codeunit of its own, not the walker's log.
codeunit 98150 "NB10494 Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Entries;
        Entries := '';
        exit(Result);
    end;
}
