// The shared trace: one ordered list of text lines that a test codeunit fills from its fixtures and reads back. It replaces the
// private SingleInstance log codeunits and log tables of single test codeunits (CONTRIBUTING.md, "Object consolidation").
// It keeps the lines in memory, so they survive an asserterror (a rolled-back table row would not). WriteTable(true) also writes
// every line to table "SH Trace Entry", for a test that asserts the rollback itself or reads the lines from another session.
// A test calls Reset() first: the instance lives as long as the session and every test codeunit of the session shares it.
// Reset() also restores the default format ('a;b;'). A test that asserts another format calls SetSeparator(...) once, after Reset().
// singleinstance-shared-on-purpose: the trace is one fixture for every test codeunit that uses it; each test calls Reset() first.
codeunit 53001 "SH Trace"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        Answers: Dictionary of [Text, Boolean];
        AlsoToTable: Boolean;
        Separator: Text;
        SeparatorBetween: Boolean;
        Custom: Boolean;

    procedure Reset()
    var
        Entry: Record "SH Trace Entry";
        Name: Text;
    begin
        Clear();
        foreach Name in Answers.Keys do
            Answers.Remove(Name);
        Custom := false;
        if AlsoToTable then
            Entry.DeleteAll();
        AlsoToTable := false;
    end;

    /// Sets the format of Joined(), Take() and the aliases below, until the next Reset(). Between = false: every line is followed by
    /// Sep ('a;b;' for ';'). Between = true: Sep is put between the lines only ('a;b' for ';'). The default is Sep ';', Between = false.
    procedure SetSeparator(Sep: Text; Between: Boolean)
    begin
        Separator := Sep;
        SeparatorBetween := Between;
        Custom := true;
    end;

    procedure WriteTable(On: Boolean)
    begin
        AlsoToTable := On;
    end;

    procedure Add(Line: Text)
    var
        Entry: Record "SH Trace Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, MaxStrLen(Entry.Line));
            Entry.Insert();
        end;
    end;

    procedure SetAnswer(Name: Text; Value: Boolean)
    begin
        Answers.Set(Name, Value);
    end;

    procedure Answer(Name: Text): Boolean
    begin
        if Answers.ContainsKey(Name) then
            exit(Answers.Get(Name));
        exit(true);
    end;

    /// The lines joined as 'a;b;c;' (every line ends with a semicolon), or in the format SetSeparator chose.
    procedure Joined() Result: Text
    var
        Line: Text;
    begin
        foreach Line in Lines do
            if not Custom then
                Result += Line + ';'
            else
                if SeparatorBetween then begin
                    if Result <> '' then
                        Result += Separator;
                    Result += Line;
                end else
                    Result += Line + Separator;
    end;

    /// The line at Index (1-based).
    procedure Get(Index: Integer): Text
    begin
        exit(Lines.Get(Index));
    end;

    /// The lines as Joined(), then the trace is emptied (the answers stay).
    procedure Take() Result: Text
    begin
        Result := Joined();
        Clear();
    end;

    // The next members exist so that a test keeps the member names its asserts call (the facts check compares them).
    // Each has the meaning of the private log helper it replaced.

    /// The lines as Joined(), and the trace keeps them.
    procedure Get(): Text
    begin
        exit(Joined());
    end;

    /// The lines as Joined(), and the trace keeps them.
    procedure Dump(): Text
    begin
        exit(Joined());
    end;

    /// The lines as Joined(), and the trace keeps them.
    procedure Text(): Text
    begin
        exit(Joined());
    end;

    /// The number of lines in the trace.
    procedure Count(): Integer
    begin
        exit(Lines.Count());
    end;

    /// Empties the lines. The answers and the table rows stay.
    procedure Clear()
    begin
        if Lines.Count() > 0 then
            Lines.RemoveRange(1, Lines.Count());
    end;

    /// Empties the lines, like Clear().
    procedure Wipe()
    begin
        Clear();
    end;
}

table 53001 "SH Trace Entry"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Seq; Integer) { AutoIncrement = true; }
        field(2; Line; Text[250]) { }
    }

    keys
    {
        key(PK; Seq) { Clustered = true; }
    }
}
