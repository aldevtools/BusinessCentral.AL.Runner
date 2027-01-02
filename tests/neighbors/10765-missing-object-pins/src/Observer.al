// Compares the last error with what the test expects, with the emit version masked.
codeunit 50840 "MN Observer"
{
    var
        Seen: Text;
        Wanted: Text;

    procedure ObserveError(Name: Text)
    var
        Message: Text;
        Tail: Text;
    begin
        Message := GetLastErrorText();
        if Message.Contains('emit version ') then begin
            Tail := Message.Substring(Message.IndexOf('emit version ') + 13);
            Message := Message.Substring(1, Message.IndexOf('emit version ') + 12) + 'n' + Tail.Substring(Tail.IndexOf('.'));
        end;
        Seen += Name + '|text=' + Message + ';' + Name + '|code=' + GetLastErrorCode() + ';';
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
