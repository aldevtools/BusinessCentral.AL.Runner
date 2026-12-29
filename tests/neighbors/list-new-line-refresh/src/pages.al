table 78700 "NLR Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Batch; Integer) { }
        field(3; Note; Text[20]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 78701 "NLR Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Batch; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 78702 "NLR Other"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { AutoIncrement = true; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

codeunit 78700 "NLR Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;
}

page 78701 "NLR Part"
{
    PageType = ListPart;
    SourceTable = "NLR Other";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(OtherNo; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
}

page 78710 "NLR RecNew"
{
    PageType = List;
    SourceTable = "NLR Row";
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
                field(RangeCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Rec.SetRange(Batch, BatchFilter, BatchFilter + 1);
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(KeyCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Rec.SetRange(Batch);
                        Rec.SetRange("No.", 'B2');
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(MoveCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        if Rec.FindFirst() then;
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(AssignCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        Rec.Note := 'x';
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(StoreCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        Other.Insert();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(ModOtherCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        if Other.FindFirst() then
                            Other.Modify();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(DelOtherCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        if Other.FindFirst() then
                            Other.Delete();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(StoreOwnCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        AddRow('B9');
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(SameCtl; BatchFilter)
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
                field(ClearCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Rec.FilterGroup(2);
                        Rec.SetRange(Batch);
                        Rec.FilterGroup(0);
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(SaveCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.SaveRecord();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(TrueCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(true);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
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
                    Log.Add('A:' + Format(Rec."No."));
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('Z1');
                    AddRow('Z2');
                    CurrPage.Update(false);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddFirst)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('A0');
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(MoveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Rec.FindLast() then;
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AssignRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.Note := 'x';
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(SaveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.SaveRecord();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(UpdTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.Update(true);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(DeleteRow)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Row: Record "NLR Row";
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Row.Get('B1') then
                        Row.Delete();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(FilterRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.SetRange(Batch, 1);
                    Log.Add('a:' + Format(Rec."No."));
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
        Log.Add('W:' + Format(BatchFilter));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Format(Rec."No."));
    end;

    var
        Other: Record "NLR Other";
        Log: Codeunit "NLR Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;

    local procedure AddRow(No: Code[20])
    var
        Row: Record "NLR Row";
    begin
        Row.Init();
        Row."No." := No;
        Row.Batch := BatchFilter;
        Row.Insert();
    end;
}

page 78711 "NLR Both"
{
    PageType = List;
    SourceTable = "NLR Row";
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
                field(RangeCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Rec.SetRange(Batch, BatchFilter, BatchFilter + 1);
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(KeyCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Rec.SetRange(Batch);
                        Rec.SetRange("No.", 'B2');
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(MoveCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        if Rec.FindFirst() then;
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(AssignCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        Rec.Note := 'x';
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(StoreCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        Other.Insert();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(ModOtherCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        if Other.FindFirst() then
                            Other.Modify();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(DelOtherCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        if Other.FindFirst() then
                            Other.Delete();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(StoreOwnCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        AddRow('B9');
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(SameCtl; BatchFilter)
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
                field(ClearCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Rec.FilterGroup(2);
                        Rec.SetRange(Batch);
                        Rec.FilterGroup(0);
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(SaveCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.SaveRecord();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(TrueCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(true);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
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
                    Log.Add('A:' + Format(Rec."No."));
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('Z1');
                    AddRow('Z2');
                    CurrPage.Update(false);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddFirst)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('A0');
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(MoveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Rec.FindLast() then;
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AssignRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.Note := 'x';
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(SaveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.SaveRecord();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(UpdTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.Update(true);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(DeleteRow)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Row: Record "NLR Row";
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Row.Get('B1') then
                        Row.Delete();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(FilterRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.SetRange(Batch, 1);
                    Log.Add('a:' + Format(Rec."No."));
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
        Log.Add('W:' + Format(BatchFilter));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Format(Rec."No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Format(Rec."No."));
    end;

    var
        Other: Record "NLR Other";
        Log: Codeunit "NLR Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;

    local procedure AddRow(No: Code[20])
    var
        Row: Record "NLR Row";
    begin
        Row.Init();
        Row."No." := No;
        Row.Batch := BatchFilter;
        Row.Insert();
    end;
}

page 78712 "NLR Curr"
{
    PageType = List;
    SourceTable = "NLR Row";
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
                field(RangeCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Rec.SetRange(Batch, BatchFilter, BatchFilter + 1);
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(KeyCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Rec.SetRange(Batch);
                        Rec.SetRange("No.", 'B2');
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(MoveCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        if Rec.FindFirst() then;
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(AssignCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        Rec.Note := 'x';
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(StoreCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        Other.Insert();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(ModOtherCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        if Other.FindFirst() then
                            Other.Modify();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(DelOtherCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        if Other.FindFirst() then
                            Other.Delete();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(StoreOwnCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        AddRow('B9');
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(SameCtl; BatchFilter)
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
                field(ClearCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Rec.FilterGroup(2);
                        Rec.SetRange(Batch);
                        Rec.FilterGroup(0);
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(SaveCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.SaveRecord();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(TrueCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(true);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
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
                    Log.Add('A:' + Format(Rec."No."));
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('Z1');
                    AddRow('Z2');
                    CurrPage.Update(false);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddFirst)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('A0');
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(MoveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Rec.FindLast() then;
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AssignRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.Note := 'x';
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(SaveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.SaveRecord();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(UpdTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.Update(true);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(DeleteRow)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Row: Record "NLR Row";
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Row.Get('B1') then
                        Row.Delete();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(FilterRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.SetRange(Batch, 1);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Format(Rec."No."));
    end;

    var
        Other: Record "NLR Other";
        Log: Codeunit "NLR Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;

    local procedure AddRow(No: Code[20])
    var
        Row: Record "NLR Row";
    begin
        Row.Init();
        Row."No." := No;
        Row.Batch := BatchFilter;
        Row.Insert();
    end;
}

page 78713 "NLR Rec"
{
    PageType = List;
    SourceTable = "NLR Row";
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
                field(RangeCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Rec.SetRange(Batch, BatchFilter, BatchFilter + 1);
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(KeyCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Rec.SetRange(Batch);
                        Rec.SetRange("No.", 'B2');
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(MoveCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        if Rec.FindFirst() then;
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(AssignCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        Rec.Note := 'x';
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(StoreCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        Other.Insert();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(ModOtherCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        if Other.FindFirst() then
                            Other.Modify();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(DelOtherCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        if Other.FindFirst() then
                            Other.Delete();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(StoreOwnCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        AddRow('B9');
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(SameCtl; BatchFilter)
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
                field(ClearCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Rec.FilterGroup(2);
                        Rec.SetRange(Batch);
                        Rec.FilterGroup(0);
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(SaveCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.SaveRecord();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(TrueCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(true);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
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
                    Log.Add('A:' + Format(Rec."No."));
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('Z1');
                    AddRow('Z2');
                    CurrPage.Update(false);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddFirst)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('A0');
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(MoveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Rec.FindLast() then;
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AssignRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.Note := 'x';
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(SaveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.SaveRecord();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(UpdTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.Update(true);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(DeleteRow)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Row: Record "NLR Row";
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Row.Get('B1') then
                        Row.Delete();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(FilterRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.SetRange(Batch, 1);
                    Log.Add('a:' + Format(Rec."No."));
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
        Log.Add('R:' + Format(Rec."No."));
    end;

    var
        Other: Record "NLR Other";
        Log: Codeunit "NLR Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;

    local procedure AddRow(No: Code[20])
    var
        Row: Record "NLR Row";
    begin
        Row.Init();
        Row."No." := No;
        Row.Batch := BatchFilter;
        Row.Insert();
    end;
}

page 78714 "NLR NoTrig"
{
    PageType = List;
    SourceTable = "NLR Row";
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
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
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
                    Log.Add('A:' + Format(Rec."No."));
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('Z1');
                    AddRow('Z2');
                    CurrPage.Update(false);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddFirst)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('A0');
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(MoveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Rec.FindLast() then;
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AssignRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.Note := 'x';
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(SaveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.SaveRecord();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(UpdTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.Update(true);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(DeleteRow)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Row: Record "NLR Row";
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Row.Get('B1') then
                        Row.Delete();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(FilterRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.SetRange(Batch, 1);
                    Log.Add('a:' + Format(Rec."No."));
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
        Log: Codeunit "NLR Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;

    local procedure AddRow(No: Code[20])
    var
        Row: Record "NLR Row";
    begin
        Row.Init();
        Row."No." := No;
        Row.Batch := BatchFilter;
        Row.Insert();
    end;
}

page 78715 "NLR CurrRec"
{
    PageType = List;
    SourceTable = "NLR Row";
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
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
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
                    Log.Add('A:' + Format(Rec."No."));
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('Z1');
                    AddRow('Z2');
                    CurrPage.Update(false);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddFirst)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('A0');
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(MoveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Rec.FindLast() then;
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AssignRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.Note := 'x';
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(SaveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.SaveRecord();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(UpdTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.Update(true);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(DeleteRow)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Row: Record "NLR Row";
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Row.Get('B1') then
                        Row.Delete();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(FilterRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.SetRange(Batch, 1);
                    Log.Add('a:' + Format(Rec."No."));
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
        Log.Add('R:' + Format(Rec."No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Format(Rec."No."));
    end;

    var
        Log: Codeunit "NLR Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;

    local procedure AddRow(No: Code[20])
    var
        Row: Record "NLR Row";
    begin
        Row.Init();
        Row."No." := No;
        Row.Batch := BatchFilter;
        Row.Insert();
    end;
}

page 78716 "NLR New"
{
    PageType = List;
    SourceTable = "NLR Row";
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
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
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
                    Log.Add('A:' + Format(Rec."No."));
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('Z1');
                    AddRow('Z2');
                    CurrPage.Update(false);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddFirst)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('A0');
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(MoveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Rec.FindLast() then;
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AssignRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.Note := 'x';
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(SaveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.SaveRecord();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(UpdTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.Update(true);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(DeleteRow)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Row: Record "NLR Row";
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Row.Get('B1') then
                        Row.Delete();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(FilterRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.SetRange(Batch, 1);
                    Log.Add('a:' + Format(Rec."No."));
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
        Log.Add('W:' + Format(BatchFilter));
    end;

    var
        Log: Codeunit "NLR Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;

    local procedure AddRow(No: Code[20])
    var
        Row: Record "NLR Row";
    begin
        Row.Init();
        Row."No." := No;
        Row.Batch := BatchFilter;
        Row.Insert();
    end;
}

page 78717 "NLR CurrNew"
{
    PageType = List;
    SourceTable = "NLR Row";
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
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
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
                    Log.Add('A:' + Format(Rec."No."));
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('Z1');
                    AddRow('Z2');
                    CurrPage.Update(false);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddFirst)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('A0');
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(MoveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Rec.FindLast() then;
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AssignRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.Note := 'x';
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(SaveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.SaveRecord();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(UpdTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.Update(true);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(DeleteRow)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Row: Record "NLR Row";
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Row.Get('B1') then
                        Row.Delete();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(FilterRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.SetRange(Batch, 1);
                    Log.Add('a:' + Format(Rec."No."));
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
        Log.Add('W:' + Format(BatchFilter));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Format(Rec."No."));
    end;

    var
        Log: Codeunit "NLR Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;

    local procedure AddRow(No: Code[20])
    var
        Row: Record "NLR Row";
    begin
        Row.Init();
        Row."No." := No;
        Row.Batch := BatchFilter;
        Row.Insert();
    end;
}

page 78718 "NLR Sheet"
{
    PageType = Worksheet;
    SourceTable = "NLR Row";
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
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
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
                    Log.Add('A:' + Format(Rec."No."));
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('Z1');
                    AddRow('Z2');
                    CurrPage.Update(false);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddFirst)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('A0');
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(MoveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Rec.FindLast() then;
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AssignRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.Note := 'x';
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(SaveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.SaveRecord();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(UpdTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.Update(true);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(DeleteRow)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Row: Record "NLR Row";
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Row.Get('B1') then
                        Row.Delete();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(FilterRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.SetRange(Batch, 1);
                    Log.Add('a:' + Format(Rec."No."));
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
        Log.Add('W:' + Format(BatchFilter));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Format(Rec."No."));
    end;

    var
        Log: Codeunit "NLR Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;

    local procedure AddRow(No: Code[20])
    var
        Row: Record "NLR Row";
    begin
        Row.Init();
        Row."No." := No;
        Row.Batch := BatchFilter;
        Row.Insert();
    end;
}

page 78719 "NLR NoDelay"
{
    PageType = List;
    SourceTable = "NLR Row";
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
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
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
                    Log.Add('A:' + Format(Rec."No."));
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('Z1');
                    AddRow('Z2');
                    CurrPage.Update(false);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddFirst)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('A0');
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(MoveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Rec.FindLast() then;
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AssignRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.Note := 'x';
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(SaveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.SaveRecord();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(UpdTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.Update(true);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(DeleteRow)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Row: Record "NLR Row";
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Row.Get('B1') then
                        Row.Delete();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(FilterRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.SetRange(Batch, 1);
                    Log.Add('a:' + Format(Rec."No."));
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
        Log.Add('W:' + Format(BatchFilter));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Format(Rec."No."));
    end;

    var
        Log: Codeunit "NLR Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;

    local procedure AddRow(No: Code[20])
    var
        Row: Record "NLR Row";
    begin
        Row.Init();
        Row."No." := No;
        Row.Batch := BatchFilter;
        Row.Insert();
    end;
}

page 78720 "NLR Split"
{
    PageType = List;
    SourceTable = "NLR Line";
    DelayedInsert = true;
    AutoSplitKey = true;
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
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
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
                    Log.Add('A:' + Format(Rec."No."));
                    Log.Add('a:' + Format(Rec."No."));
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
        Log.Add('W:' + Format(BatchFilter));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Format(Rec."No."));
    end;

    var
        Log: Codeunit "NLR Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 78721 "NLR Temp"
{
    PageType = List;
    SourceTable = "NLR Row";
    DelayedInsert = true;
    SourceTableTemporary = true;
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
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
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
                    Log.Add('A:' + Format(Rec."No."));
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('Z1');
                    AddRow('Z2');
                    CurrPage.Update(false);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddFirst)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('A0');
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(MoveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Rec.FindLast() then;
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AssignRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.Note := 'x';
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(SaveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.SaveRecord();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(UpdTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.Update(true);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(DeleteRow)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Row: Record "NLR Row";
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Row.Get('B1') then
                        Row.Delete();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(FilterRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.SetRange(Batch, 1);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec."No." := 'B1';
        Rec.Batch := 3;
        Rec.Insert();
        Clear(Rec);
        Log.Add('O');
        FilterRows();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
        Log.Add('W:' + Format(BatchFilter));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Format(Rec."No."));
    end;

    var
        Log: Codeunit "NLR Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;

    local procedure AddRow(No: Code[20])
    var
        Row: Record "NLR Row";
    begin
        Row.Init();
        Row."No." := No;
        Row.Batch := BatchFilter;
        Row.Insert();
    end;
}

page 78722 "NLR WithPart"
{
    PageType = List;
    SourceTable = "NLR Row";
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
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
            }
            part(Lines; "NLR Part") { ApplicationArea = All; }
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
                    Log.Add('A:' + Format(Rec."No."));
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('Z1');
                    AddRow('Z2');
                    CurrPage.Update(false);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddFirst)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('A0');
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(MoveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Rec.FindLast() then;
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AssignRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.Note := 'x';
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(SaveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.SaveRecord();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(UpdTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.Update(true);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(DeleteRow)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Row: Record "NLR Row";
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Row.Get('B1') then
                        Row.Delete();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(FilterRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.SetRange(Batch, 1);
                    Log.Add('a:' + Format(Rec."No."));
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
        Log.Add('W:' + Format(BatchFilter));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Format(Rec."No."));
    end;

    var
        Log: Codeunit "NLR Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;

    local procedure AddRow(No: Code[20])
    var
        Row: Record "NLR Row";
    begin
        Row.Init();
        Row."No." := No;
        Row.Batch := BatchFilter;
        Row.Insert();
    end;
}

page 78723 "NLR NextRec"
{
    PageType = List;
    SourceTable = "NLR Row";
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
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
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
                    Log.Add('A:' + Format(Rec."No."));
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('Z1');
                    AddRow('Z2');
                    CurrPage.Update(false);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AddFirst)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    AddRow('A0');
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(MoveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Rec.FindLast() then;
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(AssignRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.Note := 'x';
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(SaveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.SaveRecord();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(UpdTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    CurrPage.Update(true);
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(DeleteRow)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Row: Record "NLR Row";
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    if Row.Get('B1') then
                        Row.Delete();
                    Log.Add('a:' + Format(Rec."No."));
                end;
            }
            action(FilterRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Format(Rec."No."));
                    Rec.SetRange(Batch, 1);
                    Log.Add('a:' + Format(Rec."No."));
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
        Log.Add('W:' + Format(BatchFilter));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Format(Rec."No."));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    var
        Log: Codeunit "NLR Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;

    local procedure AddRow(No: Code[20])
    var
        Row: Record "NLR Row";
    begin
        Row.Init();
        Row."No." := No;
        Row.Batch := BatchFilter;
        Row.Insert();
    end;
}
