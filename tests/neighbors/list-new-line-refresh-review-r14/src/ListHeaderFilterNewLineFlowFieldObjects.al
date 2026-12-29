// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-calcfields-method
// Scope: in-scope
// Objects of ListHeaderFilterNewLineFlowFieldTests.al: Lists on the new, empty line that a header filter leaves, whose actions
//   calculate or assign a FlowField or a FlowFilter field of Rec.
// Pages: N = no row triggers, E = empty OnAfterGetRecord and OnAfterGetCurrRecord, B = both, W = both and OnNewRecord,
//   S = B with a control on the FlowField.
// BC versions: 27-29

// local object: the rows the Lists under test show
table 53069 "NLF Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Batch; Integer) { }
        field(3; Note; Text[30]) { }
        field(4; "Batch Filter"; Integer) { FieldClass = FlowFilter; }
        field(5; Total; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NLF Row");
        }
        field(6; "Batch Total"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NLF Row" where(Batch = field("Batch Filter")));
        }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        Log.Add('I_' + "No.");
    end;

    trigger OnModify()
    begin
        Log.Add('M_' + "No.");
    end;

    var
        Log: Codeunit "NLF FF Log";
}

// singleinstance-shared-on-purpose: pages, table and tests share this log; each test empties it with Start() first.
codeunit 53061 "NLF FF Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Start()
    begin
        Entries := '';
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    // Kind_No/Note, then #Total,Batch Total,Batch Filter when one of them is not 0.
    procedure Row(Kind: Text; No: Code[20]; Note: Text; Total: Integer; BatchTotal: Integer; BatchFilter: Integer)
    var
        Entry: Text;
    begin
        Entry := Kind + '_' + No;
        if Note <> '' then
            Entry += '/' + Note;
        if (Total <> 0) or (BatchTotal <> 0) or (BatchFilter <> 0) then
            Entry += '#' + Format(Total) + ',' + Format(BatchTotal) + ',' + Format(BatchFilter);
        Add(Entry);
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;

    // The row count, then every row as No/Batch/Note.
    procedure Stored() Result: Text
    var
        NlfRow: Record "NLF Row";
    begin
        Result := Format(NlfRow.Count());
        if NlfRow.FindSet() then
            repeat
                Result += StrSubstNo(';%1/%2/%3', NlfRow."No.", NlfRow.Batch, NlfRow.Note);
            until NlfRow.Next() = 0;
    end;

    procedure Seed(No: Code[20])
    var
        NlfRow: Record "NLF Row";
    begin
        NlfRow.Init();
        NlfRow."No." := No;
        NlfRow.Batch := 1;
        NlfRow.Insert();
    end;
}

page 53062 "NLF N"
{
    PageType = List;
    SourceTable = "NLF Row";
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(BatchCtl; BatchFilter)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    Rec.SetFilter(Batch, BatchFilter);
                    CurrPage.Update(false);
                end;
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
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    LogRec('A');
                end;
            }
            action(Calc)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields(Total);
                    LogRec('a');
                end;
            }
            action(CalcF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields("Batch Total");
                    LogRec('a');
                end;
            }
            action(AsgFlow)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Total := 7;
                    LogRec('a');
                end;
            }
            action(AsgFilt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec."Batch Filter" := 7;
                    LogRec('a');
                end;
            }
            action(CalcNote)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields(Total);
                    Rec.Note := 'x';
                    LogRec('a');
                end;
            }
            action(NoteCalc)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Note := 'x';
                    Rec.CalcFields(Total);
                    LogRec('a');
                end;
            }
            action(Same)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Note := Rec.Note;
                    LogRec('a');
                end;
            }
            action(CalcUT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields(Total);
                    CurrPage.Update(true);
                    LogRec('a');
                end;
            }
            action(CalcUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields(Total);
                    CurrPage.Update(false);
                    LogRec('a');
                end;
            }
            action(CalcSR)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields(Total);
                    CurrPage.SaveRecord();
                    LogRec('a');
                end;
            }
            action(InsCalc)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec."No." := 'N1';
                    Rec.Insert(true);
                    Rec.CalcFields(Total);
                    LogRec('a');
                end;
            }
            action(NoteSRCalc)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Rec.CalcFields(Total);
                    LogRec('a');
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        BatchFilter := '9';
        Rec.SetFilter(Batch, BatchFilter);
    end;

    local procedure LogRec(Kind: Text)
    begin
        Log.Row(Kind, Rec."No.", Rec.Note, Rec.Total, Rec."Batch Total", Rec."Batch Filter");
    end;

    var
        Log: Codeunit "NLF FF Log";
        BatchFilter: Text;
}

page 53063 "NLF E"
{
    PageType = List;
    SourceTable = "NLF Row";
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(BatchCtl; BatchFilter)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    Rec.SetFilter(Batch, BatchFilter);
                    CurrPage.Update(false);
                end;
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
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    LogRec('A');
                end;
            }
            action(Calc)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields(Total);
                    LogRec('a');
                end;
            }
            action(CalcF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields("Batch Total");
                    LogRec('a');
                end;
            }
            action(AsgFlow)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Total := 7;
                    LogRec('a');
                end;
            }
            action(AsgFilt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec."Batch Filter" := 7;
                    LogRec('a');
                end;
            }
            action(CalcNote)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields(Total);
                    Rec.Note := 'x';
                    LogRec('a');
                end;
            }
            action(Same)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Note := Rec.Note;
                    LogRec('a');
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        BatchFilter := '9';
        Rec.SetFilter(Batch, BatchFilter);
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    local procedure LogRec(Kind: Text)
    begin
        Log.Row(Kind, Rec."No.", Rec.Note, Rec.Total, Rec."Batch Total", Rec."Batch Filter");
    end;

    var
        Log: Codeunit "NLF FF Log";
        BatchFilter: Text;
}

page 53064 "NLF B"
{
    PageType = List;
    SourceTable = "NLF Row";
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(BatchCtl; BatchFilter)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    Rec.SetFilter(Batch, BatchFilter);
                    CurrPage.Update(false);
                end;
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
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    LogRec('A');
                end;
            }
            action(Calc)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields(Total);
                    LogRec('a');
                end;
            }
            action(CalcF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields("Batch Total");
                    LogRec('a');
                end;
            }
            action(AsgFlow)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Total := 7;
                    LogRec('a');
                end;
            }
            action(AsgFilt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec."Batch Filter" := 7;
                    LogRec('a');
                end;
            }
            action(CalcNote)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields(Total);
                    Rec.Note := 'x';
                    LogRec('a');
                end;
            }
            action(NoteCalc)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Note := 'x';
                    Rec.CalcFields(Total);
                    LogRec('a');
                end;
            }
            action(Same)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Note := Rec.Note;
                    LogRec('a');
                end;
            }
            action(CalcUT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields(Total);
                    CurrPage.Update(true);
                    LogRec('a');
                end;
            }
            action(CalcUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields(Total);
                    CurrPage.Update(false);
                    LogRec('a');
                end;
            }
            action(CalcSR)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields(Total);
                    CurrPage.SaveRecord();
                    LogRec('a');
                end;
            }
            action(InsCalc)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec."No." := 'N1';
                    Rec.Insert(true);
                    Rec.CalcFields(Total);
                    LogRec('a');
                end;
            }
            action(NoteSRCalc)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Rec.CalcFields(Total);
                    LogRec('a');
                end;
            }
            action(FindCalc)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.FindLast();
                    Rec.CalcFields(Total);
                    LogRec('a');
                end;
            }
            action(KeyCalc)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec."No." := 'N1';
                    Rec.CalcFields(Total);
                    LogRec('a');
                end;
            }
            action(KeyCalcUT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec."No." := 'N1';
                    Rec.CalcFields(Total);
                    CurrPage.Update(true);
                    LogRec('a');
                end;
            }
            action(KeyCalcSR)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec."No." := 'N1';
                    Rec.CalcFields(Total);
                    CurrPage.SaveRecord();
                    LogRec('a');
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        BatchFilter := '9';
        Rec.SetFilter(Batch, BatchFilter);
    end;

    trigger OnAfterGetRecord()
    begin
        LogRec('R');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        LogRec('C');
    end;

    local procedure LogRec(Kind: Text)
    begin
        Log.Row(Kind, Rec."No.", Rec.Note, Rec.Total, Rec."Batch Total", Rec."Batch Filter");
    end;

    var
        Log: Codeunit "NLF FF Log";
        BatchFilter: Text;
}

page 53065 "NLF W"
{
    PageType = List;
    SourceTable = "NLF Row";
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(BatchCtl; BatchFilter)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    Rec.SetFilter(Batch, BatchFilter);
                    CurrPage.Update(false);
                end;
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
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    LogRec('A');
                end;
            }
            action(Calc)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields(Total);
                    LogRec('a');
                end;
            }
            action(CalcF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields("Batch Total");
                    LogRec('a');
                end;
            }
            action(AsgFlow)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Total := 7;
                    LogRec('a');
                end;
            }
            action(AsgFilt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec."Batch Filter" := 7;
                    LogRec('a');
                end;
            }
            action(CalcNote)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields(Total);
                    Rec.Note := 'x';
                    LogRec('a');
                end;
            }
            action(NoteCalc)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Note := 'x';
                    Rec.CalcFields(Total);
                    LogRec('a');
                end;
            }
            action(Same)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Note := Rec.Note;
                    LogRec('a');
                end;
            }
            action(CalcUT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields(Total);
                    CurrPage.Update(true);
                    LogRec('a');
                end;
            }
            action(CalcUF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields(Total);
                    CurrPage.Update(false);
                    LogRec('a');
                end;
            }
            action(CalcSR)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields(Total);
                    CurrPage.SaveRecord();
                    LogRec('a');
                end;
            }
            action(KeyCalc)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec."No." := 'N1';
                    Rec.CalcFields(Total);
                    LogRec('a');
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        BatchFilter := '9';
        Rec.SetFilter(Batch, BatchFilter);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        LogRec('W');
    end;

    trigger OnAfterGetRecord()
    begin
        LogRec('R');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        LogRec('C');
    end;

    local procedure LogRec(Kind: Text)
    begin
        Log.Row(Kind, Rec."No.", Rec.Note, Rec.Total, Rec."Batch Total", Rec."Batch Filter");
    end;

    var
        Log: Codeunit "NLF FF Log";
        BatchFilter: Text;
}

page 53066 "NLF S"
{
    PageType = List;
    SourceTable = "NLF Row";
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(BatchCtl; BatchFilter)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    Rec.SetFilter(Batch, BatchFilter);
                    CurrPage.Update(false);
                end;
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
                field(TotalCtl; Rec.Total) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    LogRec('A');
                end;
            }
            action(Calc)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields(Total);
                    LogRec('a');
                end;
            }
            action(AsgFlow)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Total := 7;
                    LogRec('a');
                end;
            }
            action(CalcNote)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.CalcFields(Total);
                    Rec.Note := 'x';
                    LogRec('a');
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        BatchFilter := '9';
        Rec.SetFilter(Batch, BatchFilter);
    end;

    trigger OnAfterGetRecord()
    begin
        LogRec('R');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        LogRec('C');
    end;

    local procedure LogRec(Kind: Text)
    begin
        Log.Row(Kind, Rec."No.", Rec.Note, Rec.Total, Rec."Batch Total", Rec."Batch Filter");
    end;

    var
        Log: Codeunit "NLF FF Log";
        BatchFilter: Text;
}
