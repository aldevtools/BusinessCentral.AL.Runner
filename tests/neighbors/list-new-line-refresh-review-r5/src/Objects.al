table 80100 "NLM Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Batch; Integer) { }
        field(3; Note; Text[30]) { }
        field(4; Rank; Integer) { }
        field(5; Kind; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

// singleinstance-shared-on-purpose: pages and tests share this log; each test empties it with Start() first.
// Consecutive reads of rows with rising or falling numbers are written as one run: R1-20.
codeunit 80100 "NLM Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        RunKind: Text;
        RunFrom: Integer;
        RunTo: Integer;
        RunStep: Integer;

    procedure Start()
    begin
        Entries := '';
        RunKind := '';
    end;

    procedure Add(Entry: Text)
    begin
        Flush();
        Entries += Entry + ';';
    end;

    procedure Row(Kind: Text; No: Code[20]; Note: Text)
    var
        Number: Integer;
    begin
        if (CopyStr(No, 1, 1) <> 'K') or (Note <> '') then begin
            if Note <> '' then
                Note := '/' + Note;
            Add(Kind + '_' + No + Note);
            exit;
        end;
        Evaluate(Number, CopyStr(No, 2));
        if RunKind = Kind then
            if (Abs(Number - RunTo) = 1) and (RunStep in [0, Number - RunTo]) then begin
                RunStep := Number - RunTo;
                RunTo := Number;
                exit;
            end;
        Flush();
        RunKind := Kind;
        RunFrom := Number;
        RunTo := Number;
        RunStep := 0;
    end;

    local procedure Flush()
    begin
        if RunKind = '' then
            exit;
        Entries += RunKind + Format(RunFrom);
        if RunTo <> RunFrom then
            Entries += '-' + Format(RunTo);
        Entries += ';';
        RunKind := '';
    end;

    procedure Take() Result: Text
    begin
        Flush();
        Result := Entries;
        Entries := '';
    end;

    // The row count, then every row that is not a seeded one: No/Batch/Note/Kind.
    procedure Stored() Result: Text
    var
        NlmRow: Record "NLM Row";
    begin
        Result := Format(NlmRow.Count());
        if NlmRow.FindSet() then
            repeat
                if (CopyStr(NlmRow."No.", 1, 1) <> 'K') or (NlmRow.Note <> '') then
                    Result += StrSubstNo(';%1/%2/%3/%4', NlmRow."No.", NlmRow.Batch, NlmRow.Note, NlmRow.Kind);
            until NlmRow.Next() = 0;
    end;

    procedure Seed(No: Code[20]; Batch: Integer; Rank: Integer; Kind: Integer)
    var
        NlmRow: Record "NLM Row";
    begin
        NlmRow.Init();
        NlmRow."No." := No;
        NlmRow.Batch := Batch;
        NlmRow.Rank := Rank;
        NlmRow.Kind := Kind;
        NlmRow.Insert();
    end;

    // Rows FromNo to ToNo of the batch: K001, K002, ...
    procedure Rows(Batch: Integer; FromNo: Integer; ToNo: Integer)
    var
        I: Integer;
    begin
        for I := FromNo to ToNo do
            Seed(CopyStr('K' + Format(I, 0, '<Integer,3><Filler Character,0>'), 1, 20), Batch, I, 0);
    end;
}

page 80100 "NLM PN"
{
    PageType = List;
    SourceTable = "NLM Row";
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(MFirst)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.FindFirst();
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MFirstU)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.FindFirst();
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MLast)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.FindLast();
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MLastU)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.FindLast();
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MNext)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    if Rec.Next() = 0 then;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MNextU)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    if Rec.Next() = 0 then;
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPrev)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    if Rec.Next(-1) = 0 then;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPrevU)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    if Rec.Next(-1) = 0 then;
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet1)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K001');
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet1U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K001');
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos1)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K001');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos1U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K001');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet3)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K002');
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet3U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K002');
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos3)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K002');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos3U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K002');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet45)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K023');
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet45U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K023');
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos45)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K023');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos45U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K023');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SNote)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SNoteUT)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.Update(true);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SNoteUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SNoteSR)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SKey)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SKeyUT)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    CurrPage.Update(true);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SKeyUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SKeySR)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    CurrPage.SaveRecord();
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SBoth)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    Rec.Note := 'x';
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SBothUT)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    Rec.Note := 'x';
                    CurrPage.Update(true);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SBothUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    Rec.Note := 'x';
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SBothSR)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(CSaveSet)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Rec.Note := 'y';
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(CSaveUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(CSaveSetUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Rec.Note := 'y';
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(CInView)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Batch := 1;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    var
        Log: Codeunit "NLM Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 80101 "NLM PR"
{
    PageType = List;
    SourceTable = "NLM Row";
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Row('R', Rec."No.", Rec.Note);
    end;

    var
        Log: Codeunit "NLM Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 80102 "NLM PC"
{
    PageType = List;
    SourceTable = "NLM Row";
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Row('C', Rec."No.", Rec.Note);
    end;

    var
        Log: Codeunit "NLM Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 80103 "NLM PB"
{
    PageType = List;
    SourceTable = "NLM Row";
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(MFirst)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.FindFirst();
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MFirstU)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.FindFirst();
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MLast)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.FindLast();
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MLastU)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.FindLast();
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MNext)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    if Rec.Next() = 0 then;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MNextU)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    if Rec.Next() = 0 then;
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPrev)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    if Rec.Next(-1) = 0 then;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPrevU)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    if Rec.Next(-1) = 0 then;
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet1)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K001');
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet1U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K001');
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos1)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K001');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos1U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K001');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet3)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K002');
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet3U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K002');
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos3)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K002');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos3U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K002');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet45)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K023');
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet45U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K023');
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos45)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K023');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos45U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K023');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SNote)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SNoteUT)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.Update(true);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SNoteUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SNoteSR)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SKey)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SKeyUT)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    CurrPage.Update(true);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SKeyUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SKeySR)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    CurrPage.SaveRecord();
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SBoth)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    Rec.Note := 'x';
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SBothUT)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    Rec.Note := 'x';
                    CurrPage.Update(true);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SBothUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    Rec.Note := 'x';
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SBothSR)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(CSaveSet)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Rec.Note := 'y';
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(CSaveUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(CSaveSetUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Rec.Note := 'y';
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(CInView)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Batch := 1;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Row('R', Rec."No.", Rec.Note);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Row('C', Rec."No.", Rec.Note);
    end;

    var
        Log: Codeunit "NLM Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 80104 "NLM VN"
{
    PageType = List;
    SourceTable = "NLM Row";
    SourceTableView = where(Kind = const(0));
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    var
        Log: Codeunit "NLM Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 80105 "NLM VB"
{
    PageType = List;
    SourceTable = "NLM Row";
    SourceTableView = where(Kind = const(0));
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Row('R', Rec."No.", Rec.Note);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Row('C', Rec."No.", Rec.Note);
    end;

    var
        Log: Codeunit "NLM Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 80106 "NLM ON"
{
    PageType = List;
    SourceTable = "NLM Row";
    SourceTableView = where(Kind = const(0));
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        Rec.SetFilter(Rank, '<>0');
        FilterRows();
    end;

    var
        Log: Codeunit "NLM Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 80107 "NLM OB"
{
    PageType = List;
    SourceTable = "NLM Row";
    SourceTableView = where(Kind = const(0));
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        Rec.SetFilter(Rank, '<>0');
        FilterRows();
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Row('R', Rec."No.", Rec.Note);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Row('C', Rec."No.", Rec.Note);
    end;

    var
        Log: Codeunit "NLM Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 80108 "NLM MN"
{
    PageType = List;
    SourceTable = "NLM Row";
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
        }
    }

    trigger OnOpenPage()
    var
        NlmRow: Record "NLM Row";
    begin
        Log.Add('O');
        NlmRow.SetRange(Kind, 0);
        if NlmRow.FindSet() then
            repeat
                Rec := NlmRow;
                Rec.Mark(true);
            until NlmRow.Next() = 0;
        Clear(Rec."No.");
        Rec.MarkedOnly(true);
        FilterRows();
    end;

    var
        Log: Codeunit "NLM Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 80109 "NLM MB"
{
    PageType = List;
    SourceTable = "NLM Row";
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
        }
    }

    trigger OnOpenPage()
    var
        NlmRow: Record "NLM Row";
    begin
        Log.Add('O');
        NlmRow.SetRange(Kind, 0);
        if NlmRow.FindSet() then
            repeat
                Rec := NlmRow;
                Rec.Mark(true);
            until NlmRow.Next() = 0;
        Clear(Rec."No.");
        Rec.MarkedOnly(true);
        FilterRows();
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Row('R', Rec."No.", Rec.Note);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Row('C', Rec."No.", Rec.Note);
    end;

    var
        Log: Codeunit "NLM Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 80110 "NLM EC"
{
    PageType = List;
    SourceTable = "NLM Row";
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
        Rec.Note := 'new';
        Log.Add('W' + Format(BelowxRec, 0, 2) + '_' + xRec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Row('C', Rec."No.", Rec.Note);
    end;

    var
        Log: Codeunit "NLM Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 80111 "NLM EB"
{
    PageType = List;
    SourceTable = "NLM Row";
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(MFirst)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.FindFirst();
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MFirstU)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.FindFirst();
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MLast)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.FindLast();
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MLastU)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.FindLast();
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MNext)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    if Rec.Next() = 0 then;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MNextU)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    if Rec.Next() = 0 then;
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPrev)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    if Rec.Next(-1) = 0 then;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPrevU)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    if Rec.Next(-1) = 0 then;
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet1)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K001');
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet1U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K001');
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos1)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K001');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos1U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K001');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet3)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K002');
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet3U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K002');
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos3)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K002');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos3U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K002');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet45)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K023');
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet45U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K023');
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos45)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K023');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos45U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K023');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SNote)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SNoteUT)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.Update(true);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SNoteUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SNoteSR)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SKey)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SKeyUT)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    CurrPage.Update(true);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SKeyUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SKeySR)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    CurrPage.SaveRecord();
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SBoth)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    Rec.Note := 'x';
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SBothUT)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    Rec.Note := 'x';
                    CurrPage.Update(true);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SBothUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    Rec.Note := 'x';
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SBothSR)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(CSaveSet)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Rec.Note := 'y';
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(CSaveUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(CSaveSetUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Rec.Note := 'y';
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(CInView)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Batch := 1;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
        Rec.Note := 'new';
        Log.Add('W' + Format(BelowxRec, 0, 2) + '_' + xRec."No.");
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Row('R', Rec."No.", Rec.Note);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Row('C', Rec."No.", Rec.Note);
    end;

    var
        Log: Codeunit "NLM Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 80112 "NLM IB"
{
    PageType = List;
    SourceTable = "NLM Row";
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(MFirst)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.FindFirst();
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MFirstU)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.FindFirst();
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MLast)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.FindLast();
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MLastU)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.FindLast();
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MNext)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    if Rec.Next() = 0 then;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MNextU)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    if Rec.Next() = 0 then;
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPrev)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    if Rec.Next(-1) = 0 then;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPrevU)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    if Rec.Next(-1) = 0 then;
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet1)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K001');
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet1U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K001');
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos1)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K001');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos1U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K001');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet3)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K002');
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet3U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K002');
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos3)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K002');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos3U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K002');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet45)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K023');
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MGet45U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Get('K023');
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos45)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K023');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(MPos45U)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    NlmRow.Get('K023');
                    Rec.SetPosition(NlmRow.GetPosition());
                    if Rec.Find('=') then;
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SNote)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SNoteUT)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.Update(true);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SNoteUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SNoteSR)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SKey)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SKeyUT)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    CurrPage.Update(true);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SKeyUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SKeySR)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    CurrPage.SaveRecord();
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SBoth)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    Rec.Note := 'x';
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SBothUT)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    Rec.Note := 'x';
                    CurrPage.Update(true);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SBothUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    Rec.Note := 'x';
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(SBothSR)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'Z9';
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(CSaveSet)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Rec.Note := 'y';
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(CSaveUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(CSaveSetUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Rec.Note := 'y';
                    CurrPage.Update(false);
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
            action(CInView)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NlmRow: Record "NLM Row";
                begin
                    Log.Row('A', Rec."No.", Rec.Note);
                    Rec.Batch := 1;
                    Log.Row('a', Rec."No.", Rec.Note);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Row('I', Rec."No.", Rec.Note);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Row('R', Rec."No.", Rec.Note);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Row('C', Rec."No.", Rec.Note);
    end;

    var
        Log: Codeunit "NLM Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}
