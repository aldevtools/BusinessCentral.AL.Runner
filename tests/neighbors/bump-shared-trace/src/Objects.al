codeunit 50100 "Probe Observer"
{
    var
        Pairs: Text;
        Expected: Text;
        Ignored: List of [Text];
        Remaining: Text;

    procedure Observe(ObservedName: Text; ObservedValue: Text)
    var
        Rs: Text[1];
        Us: Text[1];
        Cr: Text[1];
        Lf: Text[1];
        Tab: Text[1];
        Escaped: Text;
    begin
        Rs[1] := 9246;
        Us[1] := 9247;
        Cr[1] := 13;
        Lf[1] := 10;
        Tab[1] := 9;
        Escaped := Scrub(ObservedValue).Replace(Rs, '?').Replace(Us, '?').Replace(Cr, '\r').Replace(Lf, '\n').Replace(Tab, '\t');
        Escaped := EscapeControl(Escaped);
        Pairs += ObservedName + Us + Escaped + Rs;
    end;

    // Control characters (and the non characters U+FFFE / U+FFFF) are not valid in the junit XML the runner writes: show them as \uXXXX.
    local procedure EscapeControl(Value: Text): Text
    var
        i: Integer;
        Code: Integer;
        Result: Text;
        Hex: Text;
    begin
        Hex := '0123456789ABCDEF';
        for i := 1 to StrLen(Value) do begin
            Code := Value[i];
            if (Code < 32) or (Code = 65534) or (Code = 65535) or ((Code >= 55296) and (Code <= 57343)) then
                Result += '\u' + CopyStr(Hex, (Code div 4096) + 1, 1) + CopyStr(Hex, ((Code div 256) mod 16) + 1, 1) + CopyStr(Hex, ((Code div 16) mod 16) + 1, 1) + CopyStr(Hex, (Code mod 16) + 1, 1)
            else
                Result += CopyStr(Value, i, 1);
        end;
        exit(Result);
    end;

    // Replaces what changes from run to run (the app version, the run time, the company id, the runner) by a fixed placeholder, so an
    // observed text can be asserted: <ExtensionVersion>, <DateAndTime>, <CompanyId>, <Year>, <MonthNumber>, <DayNumber>, <Hour>, <Minute>,
    // <UserName>, <TenantEntraId>, <EnvironmentName>, <EnvironmentType>, <CompanyName> and <CompanyDisplayName> elements of a report dataset header, and the app version at the end of a call stack frame.
    local procedure Scrub(Value: Text): Text
    begin
        Value := ReplaceBetween(Value, '<ExtensionVersion>', '</ExtensionVersion>', 'x');
        Value := ReplaceBetween(Value, '<DateAndTime>', '</DateAndTime>', 'x');
        Value := ReplaceBetween(Value, '<CompanyId>', '</CompanyId>', 'x');
        Value := ReplaceBetween(Value, '<Year>', '</Year>', 'x');
        Value := ReplaceBetween(Value, '<MonthNumber>', '</MonthNumber>', 'x');
        Value := ReplaceBetween(Value, '<DayNumber>', '</DayNumber>', 'x');
        Value := ReplaceBetween(Value, '<Hour>', '</Hour>', 'x');
        Value := ReplaceBetween(Value, '<Minute>', '</Minute>', 'x');
        Value := ReplaceBetween(Value, '<UserName>', '</UserName>', 'x');
        Value := ReplaceBetween(Value, '<TenantEntraId>', '</TenantEntraId>', 'x');
        Value := ReplaceBetween(Value, '<EnvironmentName>', '</EnvironmentName>', 'x');
        Value := ReplaceBetween(Value, '<EnvironmentType>', '</EnvironmentType>', 'x');
        Value := ReplaceBetween(Value, '<CompanyName>', '</CompanyName>', 'x');
        Value := ReplaceBetween(Value, '<CompanyDisplayName>', '</CompanyDisplayName>', 'x');
        Value := ReplaceBetween(Value, 'AL Language Coverage Tests by AL Language version ', '\', 'x');
        Value := ReplaceBetween(Value, '<BCReportInformation>', '</BCReportInformation>', 'x');
        Value := ReplaceBetween(Value, 'Correlation ID: ', '\', 'x');
        Value := ReplaceBetween(Value, 'with ID = ', ' ', 'n');
        Value := ReplaceBetween(Value, 'compiled with emit version ', '.', 'n');
        Value := ReplaceBetween(Value, 'could not be found in app ''AL Language Coverage Tests by AL Language ', '''', 'x');
        if CompanyName() <> '' then begin
            Value := Value.Replace(CompanyName(), '<Company>');
            Value := Value.Replace(CompanyName().Replace(' ', '%20'), '<Company>');
        end;
        Value := ReplaceBetween(Value, 'Identification fields and values: {', '}', 'x');
        Value := ReplaceBetween(Value, 'App Package ID={', '}', 'x');
        Value := ReplaceBetween(Value, 'App Runtime Package ID={', '}', 'x');
        Value := ReplaceBetween(Value, 'Originating Package ID={', '}', 'x');
        Value := ReplaceBetween(Value, 'Link ID=', ' |', 'x');
        Value := ReplaceBetween(Value, 'Created=', ' |', 'x');
        exit(Value);
    end;

    // Every occurrence of Start ... End becomes Start + With + End (End = '\' also matches the end of the text).
    local procedure ReplaceBetween(Value: Text; StartTag: Text; EndTag: Text; Replacement: Text): Text
    var
        Result: Text;
        Rest: Text;
        StartAt: Integer;
        EndAt: Integer;
    begin
        Rest := Value;
        while true do begin
            StartAt := Rest.IndexOf(StartTag);
            if StartAt = 0 then
                break;
            Result += Rest.Substring(1, StartAt + StrLen(StartTag) - 1);
            Rest := Rest.Substring(StartAt + StrLen(StartTag));
            EndAt := Rest.IndexOf(EndTag);
            if EndAt = 0 then begin
                Result += Replacement;
                Rest := '';
                break;
            end;
            Result += Replacement;
            Rest := Rest.Substring(EndAt);
        end;
        exit(Result + Rest);
    end;

    procedure ObserveError(ObservedName: Text)
    begin
        Observe(ObservedName + '|text', GetLastErrorText());
        Observe(ObservedName + '|code', GetLastErrorCode());
        ClearLastError();
    end;

    // The final form of an observed test: the script that turns Finish() into Expect(...) calls and Verify() writes the values BC produced.
    procedure Expect(ExpectedName: Text; ExpectedValue: Text)
    var
        Rs: Text[1];
        Us: Text[1];
    begin
        Rs[1] := 9246;
        Us[1] := 9247;
        Expected += ExpectedName + Us + ExpectedValue + Rs;
    end;

    local procedure KeepAsserted(All: List of [Text]) Kept: List of [Text]
    var
        Pair: Text;
        Us: Text[1];
    begin
        Us[1] := 9247;
        foreach Pair in All do
            if not Ignored.Contains(CopyStr(Pair, 1, StrPos(Pair + Us, Us) - 1)) then
                Kept.Add(Pair);
    end;

    // Names of observations that are computed but not asserted (a dump, environment data).
    procedure Ignore(IgnoredName: Text)
    begin
        Ignored.Add(IgnoredName);
    end;

    procedure Verify()
    var
        Rs: Text[1];
        Us: Text[1];
        Got: Text;
        Want: Text;
        GotPair: Text;
        WantPair: Text;
        GotList: List of [Text];
        WantList: List of [Text];
        Index: Integer;
    begin
        Rs[1] := 9246;
        Us[1] := 9247;
        Got := Pairs;
        Want := Expected;
        Pairs := '';
        Expected := '';
        if (Ignored.Count() = 0) and (Got = Want) then
            exit;
        GotList := KeepAsserted(Got.Split(Rs));
        Clear(Ignored);
        WantList := Want.Split(Rs);
        for Index := 1 to WantList.Count() do begin
            WantPair := WantList.Get(Index);
            if Index > GotList.Count() then
                Error('observation %1 missing: expected [%2]', Index, WantPair.Replace(Us, ' = '));
            GotPair := GotList.Get(Index);
            if GotPair <> WantPair then
                Error('observation %1: expected [%2] but was [%3]', Index, Around(WantPair.Replace(Us, ' = '), GotPair.Replace(Us, ' = ')), Around(GotPair.Replace(Us, ' = '), WantPair.Replace(Us, ' = ')));
        end;
        if GotList.Count() > WantList.Count() then
            Error('%1 more observation(s) than expected, the first [%2]', GotList.Count() - WantList.Count(), GotList.Get(WantList.Count() + 1).Replace(Us, ' = '));
    end;

    // The part of Value around the first character that differs from Other (a long observation would be cut by the message limit).
    local procedure Around(Value: Text; Other: Text): Text
    var
        At: Integer;
    begin
        if (StrLen(Value) <= 300) and (StrLen(Other) <= 300) then
            exit(Value);
        At := 1;
        while (At <= StrLen(Value)) and (At <= StrLen(Other)) and (Value[At] = Other[At]) do
            At += 1;
        exit('(at ' + Format(At) + ') ' + CopyStr(Value, Maximum(1, At - 100), 300));
    end;

    local procedure Maximum(A: Integer; B: Integer): Integer
    begin
        if A > B then
            exit(A);
        exit(B);
    end;

    // For a test whose values depend on the tier (they are recorded, not asserted).
    procedure Discard()
    begin
        Clear(Ignored);
        Pairs := '';
        Expected := '';
    end;

    procedure Finish()
    var
        State: Codeunit "Probe Observer State";
    begin
        Remaining := Pairs;
        Pairs := '';
        State.Raise('OBSERVE', Remaining);
    end;

    procedure More()
    var
        State: Codeunit "Probe Observer State";
    begin
        State.Raise('OBSERVEMORE', Remaining);
    end;
}

codeunit 50101 "SH Trace"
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

table 50102 "LT NU Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('H.OnInsert:' + "No.");
    end;
}

table 50103 "LT NNS Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { DataClassification = SystemMetadata; }
        field(2; Note; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

page 50104 "LT NU ListPlus"
{
    PageType = ListPlus;
    SourceTable = "LT NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
            part(Lines; "LT NU Lines") { ApplicationArea = All; }
        }
    }
}

page 50105 "LT NU Lines"
{
    PageType = ListPart;
    SourceTable = "LT NNS Line";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

table 50106 "SH Trace Entry"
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

codeunit 50107 "Probe Observer State"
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

table 50108 "RLS Line"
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

page 50109 "RLS Lines"
{
    PageType = List;
    SourceTable = "RLS Line";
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
        Log: Codeunit "SH Trace";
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

codeunit 50110 "LT CR Day Walker"
{
    // SingleInstance: the list and the test share the range a test sets with SetDays (rows on every day 1 to LastDayNo,
    // the first read on StartDayNo); 60 and 30 until a test sets it. The position stays in each page's own Pos.
    SingleInstance = true;

    var
        Log: Codeunit "SH Trace";
        LastDayNo: Integer;
        StartDayNo: Integer;

    procedure SetDays(NewLastDayNo: Integer; NewStartDayNo: Integer)
    begin
        LastDayNo := NewLastDayNo;
        StartDayNo := NewStartDayNo;
    end;

    procedure DayNo(Day: Date): Integer
    begin
        if Day = 0D then
            exit(0);
        exit(Day - 20291231D);
    end;

    local procedure FirstDay(): Date
    begin
        exit(20300101D);
    end;

    local procedure LastDay(): Date
    begin
        if LastDayNo = 0 then
            exit(20300301D);
        exit(20291231D + LastDayNo);
    end;

    local procedure StartDay(): Date
    begin
        if StartDayNo = 0 then
            exit(20300130D);
        exit(20291231D + StartDayNo);
    end;

    procedure Find(var Row: Record "LT SF Day Row" temporary; var Pos: Date; Which: Text): Boolean
    var
        i: Integer;
        Found: Boolean;
    begin
        if Pos = 0D then
            Pos := StartDay();
        for i := 1 to StrLen(Which) do
            if not Found then
                case Which[i] of
                    '=':
                        Found := (Pos >= FirstDay()) and (Pos <= LastDay());
                    '>':
                        if Pos < LastDay() then begin
                            Pos := Pos + 1;
                            Found := true;
                        end;
                    '<':
                        if Pos > FirstDay() then begin
                            Pos := Pos - 1;
                            Found := true;
                        end;
                    '-':
                        begin
                            Pos := FirstDay();
                            Found := true;
                        end;
                    '+':
                        begin
                            Pos := LastDay();
                            Found := true;
                        end;
                end;
        if Found then
            Fill(Row, Pos);
        Log.Add('F(' + Which + ')=' + YesNo(Found) + ':' + Format(DayNo(Pos)));
        exit(Found);
    end;

    procedure Next(var Row: Record "LT SF Day Row" temporary; var Pos: Date; Steps: Integer): Integer
    var
        Target: Date;
        Result: Integer;
    begin
        if Row.Day <> Pos then
            Pos := Row.Day;
        Target := Pos + Steps;
        if Target < FirstDay() then
            Target := FirstDay();
        if Target > LastDay() then
            Target := LastDay();
        Result := Target - Pos;
        if Result <> 0 then begin
            Pos := Target;
            Fill(Row, Pos);
        end;
        Log.Add('N(' + Format(Steps) + ')=' + Format(Result) + ':' + Format(DayNo(Pos)));
        exit(Result);
    end;

    procedure Read(var Row: Record "LT SF Day Row" temporary; var Pos: Date)
    begin
        Pos := Row.Day;
        Log.Add('R' + Format(DayNo(Row.Day)));
    end;

    local procedure Fill(var Row: Record "LT SF Day Row" temporary; Day: Date)
    begin
        if not Row.Get(Day) then begin
            Row.Init();
            Row.Day := Day;
            Row."Day No." := DayNo(Day);
            Row.Insert();
        end;
    end;

    local procedure YesNo(Value: Boolean): Text
    begin
        if Value then
            exit('Y');
        exit('N');
    end;
}

page 50111 "LT CR Day List"
{
    PageType = List;
    SourceTable = "LT SF Day Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Walker.Find(Rec, Pos, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Walker.Next(Rec, Pos, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Read(Rec, Pos);
    end;

    var
        Walker: Codeunit "LT CR Day Walker";
        Pos: Date;
}

table 50112 "LT SF Day Row"
{
    TableType = Temporary;

    fields
    {
        field(1; Day; Date) { }
        field(2; "Day No."; Integer) { }
    }

    keys
    {
        key(PK; Day) { Clustered = true; }
    }
}

table 50113 "PG SK Head"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

table 50114 "PG SR Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Head Code"; Code[10]) { DataClassification = SystemMetadata; }
        field(2; "Line No."; Integer) { DataClassification = SystemMetadata; }
        field(3; "Seq No."; Integer) { DataClassification = SystemMetadata; }
        field(4; Descr; Text[30]) { DataClassification = SystemMetadata; }
        field(5; Qty; Decimal) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "Head Code", "Line No.") { Clustered = true; }
        key(Seq; "Head Code", "Seq No.") { }
    }

    trigger OnInsert()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('T-I ' + Format("Line No."));
    end;
}

table 50115 "PG ST Line W"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Head Code"; Code[10]) { DataClassification = SystemMetadata; }
        field(2; "Line No."; Integer) { DataClassification = SystemMetadata; }
        field(3; "Seq No."; Integer)
        {
            DataClassification = SystemMetadata;

            trigger OnValidate()
            var
                Log: Codeunit "SH Trace";
            begin
                Log.Add('T-V Seq ' + Format("Line No."));
                Qty := Qty + 1;
            end;
        }
        field(4; Descr; Text[30])
        {
            DataClassification = SystemMetadata;

            trigger OnValidate()
            var
                Log: Codeunit "SH Trace";
            begin
                Log.Add('T-V Descr ' + Format("Line No."));
                Qty := 7;
            end;
        }
        field(5; Qty; Decimal) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "Head Code", "Line No.") { Clustered = true; }
        key(Seq; "Head Code", "Seq No.") { }
    }

    trigger OnInsert()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('T-I ' + Format("Line No."));
        Descr := Descr + '+ins';
    end;
}

page 50116 "PG ST Card"
{
    PageType = Card;
    SourceTable = "PG SK Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "PG ST Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
                SubPageView = sorting("Head Code", "Seq No.");
                UpdatePropagation = Both;
            }
        }
    }
}

page 50117 "PG ST Lines"
{
    PageType = ListPart;
    SourceTable = "PG SR Line";
    ApplicationArea = All;
    UsageCategory = None;
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field("Seq No."; Rec."Seq No.") { ApplicationArea = All; }
                field(Descr; Rec.Descr) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('NEW ' + Format(Rec."Line No.") + ' x=' + Format(xRec."Line No.") + ' below=' + Format(BelowxRec));
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('INS ' + Format(Rec."Line No.") + ' x=' + Format(xRec."Line No.") + ' below=' + Format(BelowxRec));
        exit(true);
    end;
}
