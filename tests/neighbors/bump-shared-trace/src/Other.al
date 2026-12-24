codeunit 50122 "SH Trace B"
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
        Entry: Record "SH Trace Entry B";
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
        Entry: Record "SH Trace Entry B";
    begin
        if Line <> '' then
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

table 50123 "RLS Line B"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { DataClassification = SystemMetadata; }
        field(2; Description; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

page 50124 "RLS Lines B"
{
    PageType = List;
    SourceTable = "RLS Line B";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Opens; OpenCount) { ApplicationArea = All; Caption = 'Opens'; Editable = false; }
            }
        }
    }

    var
        Log: Codeunit "SH Trace B";
        OpenCount: Integer;

    trigger OnOpenPage()
    begin
        OpenCount += 1;
        Log.Add('open');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr(' + Format(Rec."Line No.") + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('agcr(' + Format(Rec."Line No.") + ')');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('new');
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;
}

table 50125 "SH Trace Entry B"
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

codeunit 50126 "Probe Observer State B"
{
    procedure Raise(Prefix: Text; var Rest: Text)
    var
        Piece: Text;
    begin
        Piece := CopyStr(Rest, 1, 1800);
        Rest := CopyStr(Rest, 1801);
        if Rest <> '' then
            Error('%1:%2<MORE>', Prefix, Piece);
        Error('%1:%2', Prefix, Piece);
    end;
}

codeunit 50127 "RLS Reopen After Switch B"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace B";
        Got: Text;

    local procedure Initialize()
    var
        Line: Record "RLS Line B";
    begin
        Observer.Discard();
        Line.DeleteAll();
        AddLine(10000, 'a');
        AddLine(20000, 'b');
        AddLine(30000, 'c');
        Commit();
        Log.Reset();
        Log.SetSeparator(' ', true);
        ClearLastError();
    end;


    local procedure AddLine(LineNo: Integer; Descr: Text[30])
    var
        Line: Record "RLS Line B";
    begin
        Line.Init();
        Line."Line No." := LineNo;
        Line.Description := Descr;
        Line.Insert();
    end;


    local procedure Step(Name: Text)
    begin
        Observer.Observe(Name, '[' + Log.Take() + ']');
    end;


    local procedure Modes(var P: TestPage "RLS Lines B"; Prefix: Text)
    begin
        Observer.Observe(Prefix + 'page', Format(P.Editable()));
        Observer.Observe(Prefix + 'desc', Format(P.Description.Editable()));
        Observer.Observe(Prefix + 'editEnabled', Format(P.Edit().Enabled()));
        Observer.Observe(Prefix + 'viewEnabled', Format(P.View().Enabled()));
    end;


    local procedure Reads(var P: TestPage "RLS Lines B"; Prefix: Text)
    begin
        Modes(P, Prefix);
        Observer.Observe(Prefix + 'row', P."Line No.".Value() + '/' + P.Description.Value());
        Observer.Observe(Prefix + 'opens', P.Opens.Value());
        Step(Prefix + 'reads log');
    end;


    local procedure OpenSwitchClose(var P: TestPage "RLS Lines B"; WithEdit: Boolean)
    begin
        P.OpenEdit();
        P.First();
        Step('open-1');
        P.View().Invoke();
        Step('view-1');
        if WithEdit then begin
            P.Edit().Invoke();
            Step('edit-1');
        end;
        P.Close();
        Step('close-1');
    end;


    // The reported shape: OpenEdit, View, Edit, Close, then OpenEdit on the same variable.
    [Test]
    procedure ViewEdit_Close_OpenEdit_Reads()
    var
        P: TestPage "RLS Lines B";
    begin
        Log.Reset();
        Log.SetSeparator(' ', true);
        Initialize();
        OpenSwitchClose(P, true);
        P.OpenEdit();
        Step('open-2');
        Reads(P, 'reopened|');
        P.Close();
        Step('close-2');
        Observer.Expect('open-1', '[open agr(10000) agr(20000) agr(30000) agr(10000) agr(10000) agcr(10000)]');
        Observer.Expect('view-1', '[agr(10000) agcr(10000)]');
        Observer.Expect('edit-1', '[agr(10000) agcr(10000)]');
        Observer.Expect('close-1', '[close]');
        Observer.Expect('open-2', '[open agr(10000) agr(20000) agr(30000) agr(10000) agr(10000) agcr(10000)]');
        Observer.Expect('reopened|page', 'Yes');
        Observer.Expect('reopened|desc', 'Yes');
        Observer.Expect('reopened|editEnabled', 'No');
        Observer.Expect('reopened|viewEnabled', 'Yes');
        Observer.Expect('reopened|row', '10000/a');
        Observer.Expect('reopened|opens', '1');
        Observer.Expect('reopened|reads log', '[]');
        Observer.Expect('close-2', '[close]');
        Observer.Verify();
    end;

}
