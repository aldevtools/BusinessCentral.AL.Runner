table 50140 "HR Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Batch; Integer) { }
        field(3; Note; Text[30]) { }
        field(5; Kind; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 50141 "HR Logged Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Batch; Integer) { }
        field(3; Note; Text[30]) { }
        field(5; Kind; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }

    trigger OnModify()
    var
        Trace: Codeunit "HR Trace";
    begin
        Trace.Add('M_' + Rec."No." + '/' + Rec.Note + '/' + Format(Rec.Kind) + '_x' + xRec."No." + '/' + xRec.Note + '/' + Format(xRec.Kind) + ';');
    end;
}
codeunit 50140 "HR Trace"
{
    SingleInstance = true;

    var
        Log: Text;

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
page 50140 "HR Plain"
{
    PageType = List;
    SourceTable = "HR Row";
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
            action(SaveCloseSave)
            {
                trigger OnAction()
                begin
                    Rec."No." := 'K001A';
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    CurrPage.Close();
                    CurrPage.SaveRecord();
                end;
            }
            action(SaveCloseUpdate)
            {
                trigger OnAction()
                begin
                    Rec."No." := 'K001A';
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    CurrPage.Close();
                    CurrPage.Update(true);
                end;
            }
            action(SaveBlankSave)
            {
                trigger OnAction()
                begin
                    Rec."No." := 'K001A';
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Rec."No." := '';
                    CurrPage.SaveRecord();
                end;
            }
            action(SaveOnly)
            {
                trigger OnAction()
                begin
                    Rec."No." := 'K001A';
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                end;
            }
        }
    }
    trigger OnOpenPage() begin FilterRows(); end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
        Rec.Note := 'new';
        Rec.Kind := 4;
    end;
    trigger OnAfterGetRecord() begin end;
    trigger OnAfterGetCurrRecord() begin end;
    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;

    var
        BatchFilter: Integer;
}
page 50141 "HR Logged"
{
    PageType = List;
    SourceTable = "HR Logged Row";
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
            action(SaveSave)
            {
                trigger OnAction()
                begin
                    Rec."No." := 'K001A';
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    CurrPage.SaveRecord();
                end;
            }
            action(ThirdSave)
            {
                trigger OnAction()
                begin
                    Rec."No." := 'K001A';
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Rec.Note := 'y';
                    CurrPage.SaveRecord();
                    Rec.Note := 'z';
                    CurrPage.SaveRecord();
                end;
            }
        }
    }
    trigger OnOpenPage() begin FilterRows(); end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
        Rec.Note := 'new';
        Rec.Kind := 4;
    end;
    trigger OnAfterGetRecord() begin end;
    trigger OnAfterGetCurrRecord() begin end;
    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;

    var
        BatchFilter: Integer;
}
page 50142 "HR Ext Modify"
{
    PageType = List;
    SourceTable = "HR Logged Row";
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
            action(SaveSave)
            {
                trigger OnAction()
                begin
                    Rec."No." := 'K001A';
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Rec.Note := 'y';
                    CurrPage.SaveRecord();
                end;
            }
            action(SaveOnly)
            {
                trigger OnAction()
                begin
                    Rec."No." := 'K001A';
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                end;
            }
        }
    }
    trigger OnOpenPage() begin FilterRows(); end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
        Rec.Note := 'new';
        Rec.Kind := 4;
    end;
    trigger OnAfterGetRecord() begin end;
    trigger OnAfterGetCurrRecord() begin end;
    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;

    var
        BatchFilter: Integer;
}
pageextension 50140 "HR Ext Modify Ext" extends "HR Ext Modify"
{
    trigger OnModifyRecord(): Boolean
    var
        Trace: Codeunit "HR Trace";
    begin
        Trace.Add('ME_' + Rec."No." + '/' + Rec.Note + '_x' + xRec."No." + '/' + xRec.Note + ';');
        exit(true);
    end;
}
page 50143 "HR Sub Modify"
{
    PageType = List;
    SourceTable = "HR Logged Row";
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
            action(SaveSave)
            {
                trigger OnAction()
                begin
                    Rec."No." := 'K001A';
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Rec.Note := 'y';
                    CurrPage.SaveRecord();
                end;
            }
            action(SaveOnly)
            {
                trigger OnAction()
                begin
                    Rec."No." := 'K001A';
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                end;
            }
        }
    }
    trigger OnOpenPage() begin FilterRows(); end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
        Rec.Note := 'new';
        Rec.Kind := 4;
    end;
    trigger OnAfterGetRecord() begin end;
    trigger OnAfterGetCurrRecord() begin end;
    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;

    var
        BatchFilter: Integer;
}
codeunit 50141 "HR Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"HR Sub Modify", 'OnModifyRecordEvent', '', false, false)]
    local procedure OnModify(var Rec: Record "HR Logged Row"; var xRec: Record "HR Logged Row"; var AllowModify: Boolean)
    var
        Trace: Codeunit "HR Trace";
    begin
        Trace.Add('MS_' + Rec."No." + '/' + Rec.Note + '_x' + xRec."No." + '/' + xRec.Note + ';');
    end;
}
