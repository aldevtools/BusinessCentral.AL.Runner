table 50100 "HF Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Batch; Integer) { }
        field(3; Note; Text[30]) { }
        field(4; Extra; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 50123 "HF XRec Rows"
{
    PageType = List;
    SourceTable = "HF Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            field(BatchCtl; BatchFilter)
            {
                trigger OnValidate()
                begin
                    Rec.SetRange(Batch, BatchFilter);
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Batch, BatchFilter);
    end;

    trigger OnAfterGetRecord()
    begin
        Trace.Add('R' + Rec."No." + '/' + xRec."No." + ';');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Trace.Add('C' + Rec."No." + '/' + xRec."No." + ';');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Trace.Add('N/' + xRec."No." + ';');
    end;

    var
        Trace: Codeunit "HF Trace";
        BatchFilter: Integer;
}

page 50124 "HF New Rows"
{
    PageType = List;
    SourceTable = "HF Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            field(BatchCtl; BatchFilter)
            {
                trigger OnValidate()
                begin
                    Rec.SetRange(Batch, BatchFilter);
                    CurrPage.Update(false);
                end;
            }
            field(PlainCtl; Plain)
            {
                trigger OnValidate()
                begin
                end;
            }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
                field(NoteCtl; Rec.Note) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Batch, BatchFilter);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        if Rec."No." <> '' then
            Rec.Extra := 'agcr ' + Rec."No.";
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;

    var
        BatchFilter: Integer;
        Plain: Integer;
}

codeunit 50101 "HF Trace"
{
    SingleInstance = true;

    var
        Log: Text;
        NewKey: Code[20];

    procedure SetKeyOfNewRow(KeyValue: Code[20])
    begin
        NewKey := KeyValue;
    end;

    procedure KeyOfNewRow(): Code[20]
    begin
        exit(NewKey);
    end;

    procedure Add(Step: Text)
    begin
        Log += Step;
    end;

    procedure Take() Taken: Text
    begin
        Taken := Log;
        Log := '';
    end;
}

codeunit 50130 "HS Trace"
{
    SingleInstance = true;
    var
        Entries: Text;
        Step: Text;
    procedure Start(NewStep: Text) begin Entries := ''; Step := NewStep; end;
    procedure GetStep(): Text begin exit(Step); end;
    procedure Row(Kind: Text; No: Text; Note: Text)
    begin
        if Note <> '' then
            Note := '/' + Note;
        Entries += Kind + No.Replace('K00', '') + Note + ';';
    end;
    procedure Take() Result: Text begin Result := Entries; Entries := ''; end;
}

table 50130 "HS Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Batch; Integer) { }
        field(3; Note; Text[30]) { }
        field(4; Rank; Integer) { }
        field(5; Kind; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
    
}

table 50131 "HS Moved Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Batch; Integer) { }
        field(3; Note; Text[30]) { }
        field(4; Rank; Integer) { }
        field(5; Kind; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
    
    trigger OnInsert()
    var
        Row: Record "HS Moved Row";
        Trace: Codeunit "HS Trace";
    begin
        Trace.Row('I', '', '');
        "No." := 'A5';
        if Trace.GetStep() = 'Empty' then
            Row.ModifyAll(Batch, 9);
    end;

}

page 50130 "HS Plain"
{
    PageType = List;
    SourceTable = "HS Row";
    DelayedInsert = true;
    layout
    {
        area(Content)
        {
            field(BatchCtl; BatchFilter)
            {
                trigger OnValidate()
                begin
                    FilterRows();
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
                field(NoteCtl; Rec.Note) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Act)
            {
                trigger OnAction()
                begin
                    Trace.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'K001A';
                    Rec.Note := 'x';
                    case Trace.GetStep() of
                        'Save', 'SaveRank', 'SaveClose', 'SaveSet', 'SaveSetSave', 'SaveSetClose', 'SaveFalse':
                            CurrPage.SaveRecord();
                        'Update', 'UpdateClose':
                            CurrPage.Update(true);
                        'FalseSave':
                            CurrPage.Update(false);
                        'Insert':
                            Rec.Insert();
                    end;
                    if Trace.GetStep() in ['SaveSet', 'SaveSetSave', 'SaveSetClose'] then
                        Rec.Note := 'y';
                    case Trace.GetStep() of
                        'SaveRank':
                            Rec.SetRange(Rank, 2);
                        'SaveClose', 'UpdateClose', 'SaveSetClose':
                            CurrPage.Close();
                        'SaveSetSave', 'FalseSave':
                            CurrPage.SaveRecord();
                        'SaveFalse':
                            CurrPage.Update(false);
                    end;
                    Trace.Row('a', Rec."No.", Rec.Note);
                end;
            }
        }
    }
    trigger OnOpenPage() begin FilterRows(); end;
    trigger OnAfterGetRecord() begin Trace.Row('R', Rec."No.", Rec.Note); end;
    trigger OnAfterGetCurrRecord() begin Trace.Row('C', Rec."No.", Rec.Note); end;
    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
    var
        Trace: Codeunit "HS Trace";
        BatchFilter: Integer;
}

page 50133 "HS Moved"
{
    PageType = List;
    SourceTable = "HS Moved Row";
    DelayedInsert = true;
    layout
    {
        area(Content)
        {
            field(BatchCtl; BatchFilter)
            {
                trigger OnValidate()
                begin
                    FilterRows();
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
                field(NoteCtl; Rec.Note) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Act)
            {
                trigger OnAction()
                begin
                    Trace.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'K001A';
                    Rec.Note := 'x';
                    case Trace.GetStep() of
                        'Save', 'SaveRank', 'SaveClose', 'SaveSet', 'SaveSetSave', 'SaveSetClose', 'SaveFalse':
                            CurrPage.SaveRecord();
                        'Update', 'UpdateClose':
                            CurrPage.Update(true);
                        'FalseSave':
                            CurrPage.Update(false);
                        'Insert':
                            Rec.Insert();
                    end;
                    if Trace.GetStep() in ['SaveSet', 'SaveSetSave', 'SaveSetClose'] then
                        Rec.Note := 'y';
                    case Trace.GetStep() of
                        'SaveRank':
                            Rec.SetRange(Rank, 2);
                        'SaveClose', 'UpdateClose', 'SaveSetClose':
                            CurrPage.Close();
                        'SaveSetSave', 'FalseSave':
                            CurrPage.SaveRecord();
                        'SaveFalse':
                            CurrPage.Update(false);
                    end;
                    Trace.Row('a', Rec."No.", Rec.Note);
                end;
            }
        }
    }
    trigger OnOpenPage() begin FilterRows(); end;
    trigger OnAfterGetRecord() begin Trace.Row('R', Rec."No.", Rec.Note); end;
    trigger OnAfterGetCurrRecord() begin Trace.Row('C', Rec."No.", Rec.Note); end;
    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
    var
        Trace: Codeunit "HS Trace";
        BatchFilter: Integer;
}

page 50135 "HS Closing"
{
    PageType = List;
    SourceTable = "HS Row";
    DelayedInsert = true;
    layout
    {
        area(Content)
        {
            field(BatchCtl; BatchFilter)
            {
                trigger OnValidate()
                begin
                    FilterRows();
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
                field(NoteCtl; Rec.Note) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Act)
            {
                trigger OnAction()
                begin
                    Trace.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'K001A';
                    Rec.Note := 'x';
                    case Trace.GetStep() of
                        'Save', 'SaveRank', 'SaveClose', 'SaveSet', 'SaveSetSave', 'SaveSetClose', 'SaveFalse':
                            CurrPage.SaveRecord();
                        'Update', 'UpdateClose':
                            CurrPage.Update(true);
                        'FalseSave':
                            CurrPage.Update(false);
                        'Insert':
                            Rec.Insert();
                    end;
                    if Trace.GetStep() in ['SaveSet', 'SaveSetSave', 'SaveSetClose'] then
                        Rec.Note := 'y';
                    case Trace.GetStep() of
                        'SaveRank':
                            Rec.SetRange(Rank, 2);
                        'SaveClose', 'UpdateClose', 'SaveSetClose':
                            CurrPage.Close();
                        'SaveSetSave', 'FalseSave':
                            CurrPage.SaveRecord();
                        'SaveFalse':
                            CurrPage.Update(false);
                    end;
                    Trace.Row('a', Rec."No.", Rec.Note);
                end;
            }
        }
    }
    trigger OnOpenPage() begin FilterRows(); end;
    trigger OnAfterGetRecord() begin Trace.Row('R', Rec."No.", Rec.Note); end;
    trigger OnAfterGetCurrRecord() begin Trace.Row('C', Rec."No.", Rec.Note); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin exit(true); end;
    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
    var
        Trace: Codeunit "HS Trace";
        BatchFilter: Integer;
}

page 50136 "HS Closed"
{
    PageType = List;
    SourceTable = "HS Row";
    DelayedInsert = true;
    layout
    {
        area(Content)
        {
            field(BatchCtl; BatchFilter)
            {
                trigger OnValidate()
                begin
                    FilterRows();
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
                field(NoteCtl; Rec.Note) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Act)
            {
                trigger OnAction()
                begin
                    Trace.Row('A', Rec."No.", Rec.Note);
                    Rec."No." := 'K001A';
                    Rec.Note := 'x';
                    case Trace.GetStep() of
                        'Save', 'SaveRank', 'SaveClose', 'SaveSet', 'SaveSetSave', 'SaveSetClose', 'SaveFalse':
                            CurrPage.SaveRecord();
                        'Update', 'UpdateClose':
                            CurrPage.Update(true);
                        'FalseSave':
                            CurrPage.Update(false);
                        'Insert':
                            Rec.Insert();
                    end;
                    if Trace.GetStep() in ['SaveSet', 'SaveSetSave', 'SaveSetClose'] then
                        Rec.Note := 'y';
                    case Trace.GetStep() of
                        'SaveRank':
                            Rec.SetRange(Rank, 2);
                        'SaveClose', 'UpdateClose', 'SaveSetClose':
                            CurrPage.Close();
                        'SaveSetSave', 'FalseSave':
                            CurrPage.SaveRecord();
                        'SaveFalse':
                            CurrPage.Update(false);
                    end;
                    Trace.Row('a', Rec."No.", Rec.Note);
                end;
            }
        }
    }
    trigger OnOpenPage() begin FilterRows(); end;
    trigger OnAfterGetRecord() begin Trace.Row('R', Rec."No.", Rec.Note); end;
    trigger OnAfterGetCurrRecord() begin Trace.Row('C', Rec."No.", Rec.Note); end;
    trigger OnClosePage() begin end;
    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
    var
        Trace: Codeunit "HS Trace";
        BatchFilter: Integer;
}
