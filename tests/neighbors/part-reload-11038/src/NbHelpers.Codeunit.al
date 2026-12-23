// Neighbor app helpers (not a pin): an ordered trace and an ordered observer, with no Microsoft code.
codeunit 94756 "NB Trace"
{
    SingleInstance = true;

    var
        Lines: Text;

    procedure Reset()
    begin
        Lines := '';
    end;

    procedure Add(Line: Text)
    begin
        Lines += Line + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Lines;
        Lines := '';
    end;
}

codeunit 94757 "NB Observer"
{
    var
        Got: List of [Text];
        Want: List of [Text];

    procedure Reset()
    begin
        Clear(Got);
        Clear(Want);
    end;

    procedure Observe(Name: Text; Value: Text)
    begin
        Got.Add(Name + ' = ' + Value);
    end;

    procedure ObserveError(Name: Text)
    begin
        Observe(Name + '|text', GetLastErrorText());
        Observe(Name + '|code', GetLastErrorCode());
        ClearLastError();
    end;

    procedure Expect(Name: Text; Value: Text)
    begin
        Want.Add(Name + ' = ' + Value);
    end;

    procedure Verify()
    var
        Index: Integer;
        Seen: List of [Text];
        Wanted: List of [Text];
    begin
        Seen := Got;
        Wanted := Want;
        Clear(Got);
        Clear(Want);
        for Index := 1 to Wanted.Count() do begin
            if Index > Seen.Count() then
                Error('observation %1 missing: expected [%2]', Index, Wanted.Get(Index));
            if Seen.Get(Index) <> Wanted.Get(Index) then
                Error('observation %1: expected [%2] but was [%3]', Index, Wanted.Get(Index), Seen.Get(Index));
        end;
        if Seen.Count() > Wanted.Count() then
            Error('%1 more observation(s) than expected, the first [%2]', Seen.Count() - Wanted.Count(), Seen.Get(Wanted.Count() + 1));
    end;
}
