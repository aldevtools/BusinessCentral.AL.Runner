// A stored list of 6 rows whose action turns MarkedOnly on. Every call after it, for each cell of: OnAfterGetRecord alone (G) or
// with OnAfterGetCurrRecord (C); the list on its first row (1u not marked, 1m marked) or a later one (2m, 3u); no Update (N),
// Update(false) (F), Update(true) (T); SaveRecord before it (S); the row deleted (D); Rec moved to row 4 before the save (M).
// A cell main answers asserts main's log, so any other result, refusal or flag of a later build is a difference.

table 64711 "MA Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Descr; Text[30]) { }
    }

    keys
    {
        key(PK; "No.") { }
    }
}
page 64712 "MA Get"
{
    PageType = List;
    SourceTable = "MA Row";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field(Descr; Rec.Descr) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ShowMarked)
            {
                trigger OnAction()
                begin
                    Cell.Run(Rec);
                    if Cell.Saves() then
                        CurrPage.SaveRecord();
                    Cell.Delete(Rec);
                    case Cell.Upd() of
                        'F':
                            CurrPage.Update(false);
                        'T':
                            CurrPage.Update(true);
                    end;
                    Cell.Log('end' + Format(Rec."No."));
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Cell.MarkRows(Rec);
    end;

    trigger OnAfterGetRecord()
    begin
        Cell.Log('R' + Format(Rec."No."));
    end;

    var
        Cell: Codeunit "MA Cell";
}
page 64713 "MA Get Curr"
{
    PageType = List;
    SourceTable = "MA Row";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field(Descr; Rec.Descr) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ShowMarked)
            {
                trigger OnAction()
                begin
                    Cell.Run(Rec);
                    if Cell.Saves() then
                        CurrPage.SaveRecord();
                    Cell.Delete(Rec);
                    case Cell.Upd() of
                        'F':
                            CurrPage.Update(false);
                        'T':
                            CurrPage.Update(true);
                    end;
                    Cell.Log('end' + Format(Rec."No."));
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Cell.MarkRows(Rec);
    end;

    trigger OnAfterGetRecord()
    begin
        Cell.Log('R' + Format(Rec."No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Cell.Log('C' + Format(Rec."No."));
    end;

    var
        Cell: Codeunit "MA Cell";
}
codeunit 64714 "MA Cell"
{
    SingleInstance = true;

    procedure Start(NewPos: Text; NewUpd: Text; NewSave: Boolean; NewDelete: Boolean; NewMove: Boolean)
    var
        Row: Record "MA Row";
        i: Integer;
    begin
        Pos := NewPos;
        UpdText := NewUpd;
        SaveFlag := NewSave;
        DeleteFlag := NewDelete;
        MoveFlag := NewMove;
        LogText := '';
        Row.DeleteAll();
        for i := 1 to 6 do begin
            Row."No." := i;
            Row.Descr := 'r' + Format(i);
            Row.Insert();
        end;
    end;

    procedure MarkRows(var Rec: Record "MA Row")
    var
        i: Integer;
    begin
        for i := 1 to 6 do
            if (i in [4, 6]) or (i = 2) and (Pos <> '1m') or (i = 1) and (Pos = '1m') then begin
                Rec.Get(i);
                Rec.Mark(true);
            end;
        Rec.FindFirst();
    end;

    procedure Run(var Rec: Record "MA Row")
    begin
        LogText := '';
        Rec.MarkedOnly(true);
        if MoveFlag then
            Rec.Get(4);
    end;

    procedure Delete(var Rec: Record "MA Row")
    var
        Other: Record "MA Row";
    begin
        if DeleteFlag and Other.Get(Rec."No.") then
            Other.Delete();
    end;

    procedure Saves(): Boolean
    begin
        exit(SaveFlag);
    end;

    procedure Upd(): Text
    begin
        exit(UpdText);
    end;

    procedure Log(Entry: Text)
    begin
        LogText += Entry + ';';
    end;

    procedure Check(Expected: Text)
    begin
        if LogText <> Expected then
            Error('%1', LogText);
    end;

    var
        Pos: Text;
        UpdText: Text;
        LogText: Text;
        SaveFlag: Boolean;
        DeleteFlag: Boolean;
        MoveFlag: Boolean;
}
codeunit 64715 "MA Get Tests"
{
    Subtype = Test;

    [Test]
    procedure AF_G_1u_Nnnn_First()
    begin
        Go('1u', 'N', false, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Nnnn_Next()
    begin
        Go('1u', 'N', false, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Nnnn_Previous()
    begin
        Go('1u', 'N', false, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Nnnn_Last()
    begin
        Go('1u', 'N', false, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Nnnn_Filter()
    begin
        Go('1u', 'N', false, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Nnnn_GoToRecord()
    begin
        Go('1u', 'N', false, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Nnnn_GoToKey()
    begin
        Go('1u', 'N', false, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Nnnn_Value()
    begin
        Go('1u', 'N', false, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Nnnn_New()
    begin
        Go('1u', 'N', false, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Nnnn_Close()
    begin
        Go('1u', 'N', false, false, false, 'Close');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NnDn_First()
    begin
        Go('1u', 'N', false, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NnDn_Next()
    begin
        Go('1u', 'N', false, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NnDn_Previous()
    begin
        Go('1u', 'N', false, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NnDn_Last()
    begin
        Go('1u', 'N', false, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NnDn_Filter()
    begin
        Go('1u', 'N', false, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NnDn_GoToRecord()
    begin
        Go('1u', 'N', false, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NnDn_GoToKey()
    begin
        Go('1u', 'N', false, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NnDn_Value()
    begin
        Go('1u', 'N', false, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NnDn_New()
    begin
        Go('1u', 'N', false, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NnDn_Close()
    begin
        Go('1u', 'N', false, true, false, 'Close');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;');
    end;

    [Test]
    procedure AF_G_1u_NSnn_First()
    begin
        Go('1u', 'N', true, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NSnn_Next()
    begin
        Go('1u', 'N', true, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NSnn_Previous()
    begin
        Go('1u', 'N', true, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NSnn_Last()
    begin
        Go('1u', 'N', true, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NSnn_Filter()
    begin
        Go('1u', 'N', true, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NSnn_GoToRecord()
    begin
        Go('1u', 'N', true, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NSnn_GoToKey()
    begin
        Go('1u', 'N', true, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NSnn_Value()
    begin
        Go('1u', 'N', true, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NSnn_New()
    begin
        Go('1u', 'N', true, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NSnn_Close()
    begin
        Go('1u', 'N', true, false, false, 'Close');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NSDn_First()
    begin
        Go('1u', 'N', true, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NSDn_Next()
    begin
        Go('1u', 'N', true, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NSDn_Previous()
    begin
        Go('1u', 'N', true, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NSDn_Last()
    begin
        Go('1u', 'N', true, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NSDn_Filter()
    begin
        Go('1u', 'N', true, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NSDn_GoToRecord()
    begin
        Go('1u', 'N', true, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NSDn_GoToKey()
    begin
        Go('1u', 'N', true, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NSDn_Value()
    begin
        Go('1u', 'N', true, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NSDn_New()
    begin
        Go('1u', 'N', true, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_NSDn_Close()
    begin
        Go('1u', 'N', true, true, false, 'Close');
        Cell.Check('end1;R2;call;');
    end;

    [Test]
    procedure AF_G_1u_Fnnn_First()
    begin
        Go('1u', 'F', false, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Fnnn_Next()
    begin
        Go('1u', 'F', false, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Fnnn_Previous()
    begin
        Go('1u', 'F', false, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Fnnn_Last()
    begin
        Go('1u', 'F', false, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Fnnn_Filter()
    begin
        Go('1u', 'F', false, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Fnnn_GoToRecord()
    begin
        Go('1u', 'F', false, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Fnnn_GoToKey()
    begin
        Go('1u', 'F', false, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Fnnn_Value()
    begin
        Go('1u', 'F', false, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Fnnn_New()
    begin
        Go('1u', 'F', false, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Fnnn_Close()
    begin
        Go('1u', 'F', false, false, false, 'Close');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_FnDn_First()
    begin
        Go('1u', 'F', false, true, false, 'First');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;Yes;at2;');
    end;

    [Test]
    procedure AF_G_1u_FnDn_Next()
    begin
        Go('1u', 'F', false, true, false, 'Next');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_1u_FnDn_Previous()
    begin
        Go('1u', 'F', false, true, false, 'Previous');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;No;at2;');
    end;

    [Test]
    procedure AF_G_1u_FnDn_Last()
    begin
        Go('1u', 'F', false, true, false, 'Last');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;Yes;at6;');
    end;

    [Test]
    procedure AF_G_1u_FnDn_Filter()
    begin
        Go('1u', 'F', false, true, false, 'Filter');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;R4;at4;');
    end;

    [Test]
    procedure AF_G_1u_FnDn_GoToRecord()
    begin
        Go('1u', 'F', false, true, false, 'GoToRecord');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_1u_FnDn_GoToKey()
    begin
        Go('1u', 'F', false, true, false, 'GoToKey');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_1u_FnDn_Value()
    begin
        Go('1u', 'F', false, true, false, 'Value');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;at2;');
    end;

    [Test]
    procedure AF_G_1u_FnDn_New()
    begin
        Go('1u', 'F', false, true, false, 'New');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;at0;');
    end;

    [Test]
    procedure AF_G_1u_FnDn_Close()
    begin
        Go('1u', 'F', false, true, false, 'Close');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;');
    end;

    [Test]
    procedure AF_G_1u_FSnn_First()
    begin
        Go('1u', 'F', true, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_FSnn_Next()
    begin
        Go('1u', 'F', true, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_FSnn_Previous()
    begin
        Go('1u', 'F', true, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_FSnn_Last()
    begin
        Go('1u', 'F', true, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_FSnn_Filter()
    begin
        Go('1u', 'F', true, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_FSnn_GoToRecord()
    begin
        Go('1u', 'F', true, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_FSnn_GoToKey()
    begin
        Go('1u', 'F', true, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_FSnn_Value()
    begin
        Go('1u', 'F', true, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_FSnn_New()
    begin
        Go('1u', 'F', true, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_FSnn_Close()
    begin
        Go('1u', 'F', true, false, false, 'Close');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_FSDn_First()
    begin
        Go('1u', 'F', true, true, false, 'First');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;Yes;at2;');
    end;

    [Test]
    procedure AF_G_1u_FSDn_Next()
    begin
        Go('1u', 'F', true, true, false, 'Next');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_1u_FSDn_Previous()
    begin
        Go('1u', 'F', true, true, false, 'Previous');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;No;at2;');
    end;

    [Test]
    procedure AF_G_1u_FSDn_Last()
    begin
        Go('1u', 'F', true, true, false, 'Last');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;Yes;at6;');
    end;

    [Test]
    procedure AF_G_1u_FSDn_Filter()
    begin
        Go('1u', 'F', true, true, false, 'Filter');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;R4;at4;');
    end;

    [Test]
    procedure AF_G_1u_FSDn_GoToRecord()
    begin
        Go('1u', 'F', true, true, false, 'GoToRecord');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_1u_FSDn_GoToKey()
    begin
        Go('1u', 'F', true, true, false, 'GoToKey');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_1u_FSDn_Value()
    begin
        Go('1u', 'F', true, true, false, 'Value');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;at2;');
    end;

    [Test]
    procedure AF_G_1u_FSDn_New()
    begin
        Go('1u', 'F', true, true, false, 'New');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;at0;');
    end;

    [Test]
    procedure AF_G_1u_FSDn_Close()
    begin
        Go('1u', 'F', true, true, false, 'Close');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;');
    end;

    [Test]
    procedure AF_G_1u_Tnnn_First()
    begin
        Go('1u', 'T', false, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Tnnn_Next()
    begin
        Go('1u', 'T', false, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Tnnn_Previous()
    begin
        Go('1u', 'T', false, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Tnnn_Last()
    begin
        Go('1u', 'T', false, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Tnnn_Filter()
    begin
        Go('1u', 'T', false, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Tnnn_GoToRecord()
    begin
        Go('1u', 'T', false, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Tnnn_GoToKey()
    begin
        Go('1u', 'T', false, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Tnnn_Value()
    begin
        Go('1u', 'T', false, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Tnnn_New()
    begin
        Go('1u', 'T', false, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_Tnnn_Close()
    begin
        Go('1u', 'T', false, false, false, 'Close');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TnDn_First()
    begin
        Go('1u', 'T', false, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TnDn_Next()
    begin
        Go('1u', 'T', false, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TnDn_Previous()
    begin
        Go('1u', 'T', false, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TnDn_Last()
    begin
        Go('1u', 'T', false, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TnDn_Filter()
    begin
        Go('1u', 'T', false, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TnDn_GoToRecord()
    begin
        Go('1u', 'T', false, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TnDn_GoToKey()
    begin
        Go('1u', 'T', false, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TnDn_Value()
    begin
        Go('1u', 'T', false, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TnDn_New()
    begin
        Go('1u', 'T', false, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TnDn_Close()
    begin
        Go('1u', 'T', false, true, false, 'Close');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;');
    end;

    [Test]
    procedure AF_G_1u_TSnn_First()
    begin
        Go('1u', 'T', true, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TSnn_Next()
    begin
        Go('1u', 'T', true, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TSnn_Previous()
    begin
        Go('1u', 'T', true, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TSnn_Last()
    begin
        Go('1u', 'T', true, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TSnn_Filter()
    begin
        Go('1u', 'T', true, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TSnn_GoToRecord()
    begin
        Go('1u', 'T', true, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TSnn_GoToKey()
    begin
        Go('1u', 'T', true, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TSnn_Value()
    begin
        Go('1u', 'T', true, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TSnn_New()
    begin
        Go('1u', 'T', true, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TSnn_Close()
    begin
        Go('1u', 'T', true, false, false, 'Close');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TSDn_First()
    begin
        Go('1u', 'T', true, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TSDn_Next()
    begin
        Go('1u', 'T', true, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TSDn_Previous()
    begin
        Go('1u', 'T', true, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TSDn_Last()
    begin
        Go('1u', 'T', true, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TSDn_Filter()
    begin
        Go('1u', 'T', true, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TSDn_GoToRecord()
    begin
        Go('1u', 'T', true, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TSDn_GoToKey()
    begin
        Go('1u', 'T', true, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TSDn_Value()
    begin
        Go('1u', 'T', true, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TSDn_New()
    begin
        Go('1u', 'T', true, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1u_TSDn_Close()
    begin
        Go('1u', 'T', true, true, false, 'Close');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;');
    end;

    [Test]
    procedure AF_G_1m_Nnnn_First()
    begin
        Go('1m', 'N', false, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Nnnn_Next()
    begin
        Go('1m', 'N', false, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Nnnn_Previous()
    begin
        Go('1m', 'N', false, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Nnnn_Last()
    begin
        Go('1m', 'N', false, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Nnnn_Filter()
    begin
        Go('1m', 'N', false, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Nnnn_GoToRecord()
    begin
        Go('1m', 'N', false, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Nnnn_GoToKey()
    begin
        Go('1m', 'N', false, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Nnnn_Value()
    begin
        Go('1m', 'N', false, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Nnnn_New()
    begin
        Go('1m', 'N', false, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Nnnn_Close()
    begin
        Go('1m', 'N', false, false, false, 'Close');
        Cell.Check('end1;R1;R4;R6;R1;R1;call;');
    end;

    [Test]
    procedure AF_G_1m_NnDn_First()
    begin
        Go('1m', 'N', false, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NnDn_Next()
    begin
        Go('1m', 'N', false, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NnDn_Previous()
    begin
        Go('1m', 'N', false, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NnDn_Last()
    begin
        Go('1m', 'N', false, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NnDn_Filter()
    begin
        Go('1m', 'N', false, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NnDn_GoToRecord()
    begin
        Go('1m', 'N', false, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NnDn_GoToKey()
    begin
        Go('1m', 'N', false, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NnDn_Value()
    begin
        Go('1m', 'N', false, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NnDn_New()
    begin
        Go('1m', 'N', false, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NnDn_Close()
    begin
        Go('1m', 'N', false, true, false, 'Close');
        Cell.Check('end1;R4;R4;R6;R4;call;');
    end;

    [Test]
    procedure AF_G_1m_NSnn_First()
    begin
        Go('1m', 'N', true, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NSnn_Next()
    begin
        Go('1m', 'N', true, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NSnn_Previous()
    begin
        Go('1m', 'N', true, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NSnn_Last()
    begin
        Go('1m', 'N', true, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NSnn_Filter()
    begin
        Go('1m', 'N', true, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NSnn_GoToRecord()
    begin
        Go('1m', 'N', true, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NSnn_GoToKey()
    begin
        Go('1m', 'N', true, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NSnn_Value()
    begin
        Go('1m', 'N', true, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NSnn_New()
    begin
        Go('1m', 'N', true, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NSnn_Close()
    begin
        Go('1m', 'N', true, false, false, 'Close');
        Cell.Check('end1;R1;call;');
    end;

    [Test]
    procedure AF_G_1m_NSDn_First()
    begin
        Go('1m', 'N', true, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NSDn_Next()
    begin
        Go('1m', 'N', true, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NSDn_Previous()
    begin
        Go('1m', 'N', true, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NSDn_Last()
    begin
        Go('1m', 'N', true, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NSDn_Filter()
    begin
        Go('1m', 'N', true, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NSDn_GoToRecord()
    begin
        Go('1m', 'N', true, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NSDn_GoToKey()
    begin
        Go('1m', 'N', true, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NSDn_Value()
    begin
        Go('1m', 'N', true, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NSDn_New()
    begin
        Go('1m', 'N', true, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_NSDn_Close()
    begin
        Go('1m', 'N', true, true, false, 'Close');
        Cell.Check('end1;R4;call;');
    end;

    [Test]
    procedure AF_G_1m_Fnnn_First()
    begin
        Go('1m', 'F', false, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Fnnn_Next()
    begin
        Go('1m', 'F', false, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Fnnn_Previous()
    begin
        Go('1m', 'F', false, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Fnnn_Last()
    begin
        Go('1m', 'F', false, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Fnnn_Filter()
    begin
        Go('1m', 'F', false, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Fnnn_GoToRecord()
    begin
        Go('1m', 'F', false, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Fnnn_GoToKey()
    begin
        Go('1m', 'F', false, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Fnnn_Value()
    begin
        Go('1m', 'F', false, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Fnnn_New()
    begin
        Go('1m', 'F', false, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Fnnn_Close()
    begin
        Go('1m', 'F', false, false, false, 'Close');
        Cell.Check('end1;R1;R4;R6;R1;R1;call;');
    end;

    [Test]
    procedure AF_G_1m_FnDn_First()
    begin
        Go('1m', 'F', false, true, false, 'First');
        Cell.Check('end1;R4;R4;R6;R4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_1m_FnDn_Next()
    begin
        Go('1m', 'F', false, true, false, 'Next');
        Cell.Check('end1;R4;R4;R6;R4;call;Yes;at6;');
    end;

    [Test]
    procedure AF_G_1m_FnDn_Previous()
    begin
        Go('1m', 'F', false, true, false, 'Previous');
        Cell.Check('end1;R4;R4;R6;R4;call;No;at4;');
    end;

    [Test]
    procedure AF_G_1m_FnDn_Last()
    begin
        Go('1m', 'F', false, true, false, 'Last');
        Cell.Check('end1;R4;R4;R6;R4;call;Yes;at6;');
    end;

    [Test]
    procedure AF_G_1m_FnDn_Filter()
    begin
        Go('1m', 'F', false, true, false, 'Filter');
        Cell.Check('end1;R4;R4;R6;R4;call;R4;at4;');
    end;

    [Test]
    procedure AF_G_1m_FnDn_GoToRecord()
    begin
        Go('1m', 'F', false, true, false, 'GoToRecord');
        Cell.Check('end1;R4;R4;R6;R4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_1m_FnDn_GoToKey()
    begin
        Go('1m', 'F', false, true, false, 'GoToKey');
        Cell.Check('end1;R4;R4;R6;R4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_1m_FnDn_Value()
    begin
        Go('1m', 'F', false, true, false, 'Value');
        Cell.Check('end1;R4;R4;R6;R4;call;at4;');
    end;

    [Test]
    procedure AF_G_1m_FnDn_New()
    begin
        Go('1m', 'F', false, true, false, 'New');
        Cell.Check('end1;R4;R4;R6;R4;call;at0;');
    end;

    [Test]
    procedure AF_G_1m_FnDn_Close()
    begin
        Go('1m', 'F', false, true, false, 'Close');
        Cell.Check('end1;R4;R4;R6;R4;call;');
    end;

    [Test]
    procedure AF_G_1m_FSnn_First()
    begin
        Go('1m', 'F', true, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_FSnn_Next()
    begin
        Go('1m', 'F', true, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_FSnn_Previous()
    begin
        Go('1m', 'F', true, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_FSnn_Last()
    begin
        Go('1m', 'F', true, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_FSnn_Filter()
    begin
        Go('1m', 'F', true, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_FSnn_GoToRecord()
    begin
        Go('1m', 'F', true, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_FSnn_GoToKey()
    begin
        Go('1m', 'F', true, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_FSnn_Value()
    begin
        Go('1m', 'F', true, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_FSnn_New()
    begin
        Go('1m', 'F', true, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_FSnn_Close()
    begin
        Go('1m', 'F', true, false, false, 'Close');
        Cell.Check('end1;R1;R4;R6;R1;R1;call;');
    end;

    [Test]
    procedure AF_G_1m_FSDn_First()
    begin
        Go('1m', 'F', true, true, false, 'First');
        Cell.Check('end1;R4;R4;R6;R4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_1m_FSDn_Next()
    begin
        Go('1m', 'F', true, true, false, 'Next');
        Cell.Check('end1;R4;R4;R6;R4;call;Yes;at6;');
    end;

    [Test]
    procedure AF_G_1m_FSDn_Previous()
    begin
        Go('1m', 'F', true, true, false, 'Previous');
        Cell.Check('end1;R4;R4;R6;R4;call;No;at4;');
    end;

    [Test]
    procedure AF_G_1m_FSDn_Last()
    begin
        Go('1m', 'F', true, true, false, 'Last');
        Cell.Check('end1;R4;R4;R6;R4;call;Yes;at6;');
    end;

    [Test]
    procedure AF_G_1m_FSDn_Filter()
    begin
        Go('1m', 'F', true, true, false, 'Filter');
        Cell.Check('end1;R4;R4;R6;R4;call;R4;at4;');
    end;

    [Test]
    procedure AF_G_1m_FSDn_GoToRecord()
    begin
        Go('1m', 'F', true, true, false, 'GoToRecord');
        Cell.Check('end1;R4;R4;R6;R4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_1m_FSDn_GoToKey()
    begin
        Go('1m', 'F', true, true, false, 'GoToKey');
        Cell.Check('end1;R4;R4;R6;R4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_1m_FSDn_Value()
    begin
        Go('1m', 'F', true, true, false, 'Value');
        Cell.Check('end1;R4;R4;R6;R4;call;at4;');
    end;

    [Test]
    procedure AF_G_1m_FSDn_New()
    begin
        Go('1m', 'F', true, true, false, 'New');
        Cell.Check('end1;R4;R4;R6;R4;call;at0;');
    end;

    [Test]
    procedure AF_G_1m_FSDn_Close()
    begin
        Go('1m', 'F', true, true, false, 'Close');
        Cell.Check('end1;R4;R4;R6;R4;call;');
    end;

    [Test]
    procedure AF_G_1m_Tnnn_First()
    begin
        Go('1m', 'T', false, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Tnnn_Next()
    begin
        Go('1m', 'T', false, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Tnnn_Previous()
    begin
        Go('1m', 'T', false, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Tnnn_Last()
    begin
        Go('1m', 'T', false, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Tnnn_Filter()
    begin
        Go('1m', 'T', false, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Tnnn_GoToRecord()
    begin
        Go('1m', 'T', false, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Tnnn_GoToKey()
    begin
        Go('1m', 'T', false, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Tnnn_Value()
    begin
        Go('1m', 'T', false, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Tnnn_New()
    begin
        Go('1m', 'T', false, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_Tnnn_Close()
    begin
        Go('1m', 'T', false, false, false, 'Close');
        Cell.Check('end1;R1;R4;R6;R1;R1;call;');
    end;

    [Test]
    procedure AF_G_1m_TnDn_First()
    begin
        Go('1m', 'T', false, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TnDn_Next()
    begin
        Go('1m', 'T', false, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TnDn_Previous()
    begin
        Go('1m', 'T', false, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TnDn_Last()
    begin
        Go('1m', 'T', false, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TnDn_Filter()
    begin
        Go('1m', 'T', false, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TnDn_GoToRecord()
    begin
        Go('1m', 'T', false, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TnDn_GoToKey()
    begin
        Go('1m', 'T', false, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TnDn_Value()
    begin
        Go('1m', 'T', false, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TnDn_New()
    begin
        Go('1m', 'T', false, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TnDn_Close()
    begin
        Go('1m', 'T', false, true, false, 'Close');
        Cell.Check('end1;R4;R4;R6;R4;call;');
    end;

    [Test]
    procedure AF_G_1m_TSnn_First()
    begin
        Go('1m', 'T', true, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TSnn_Next()
    begin
        Go('1m', 'T', true, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TSnn_Previous()
    begin
        Go('1m', 'T', true, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TSnn_Last()
    begin
        Go('1m', 'T', true, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TSnn_Filter()
    begin
        Go('1m', 'T', true, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TSnn_GoToRecord()
    begin
        Go('1m', 'T', true, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TSnn_GoToKey()
    begin
        Go('1m', 'T', true, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TSnn_Value()
    begin
        Go('1m', 'T', true, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TSnn_New()
    begin
        Go('1m', 'T', true, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TSnn_Close()
    begin
        Go('1m', 'T', true, false, false, 'Close');
        Cell.Check('end1;R1;R4;R6;R1;R1;call;');
    end;

    [Test]
    procedure AF_G_1m_TSDn_First()
    begin
        Go('1m', 'T', true, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TSDn_Next()
    begin
        Go('1m', 'T', true, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TSDn_Previous()
    begin
        Go('1m', 'T', true, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TSDn_Last()
    begin
        Go('1m', 'T', true, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TSDn_Filter()
    begin
        Go('1m', 'T', true, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TSDn_GoToRecord()
    begin
        Go('1m', 'T', true, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TSDn_GoToKey()
    begin
        Go('1m', 'T', true, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TSDn_Value()
    begin
        Go('1m', 'T', true, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TSDn_New()
    begin
        Go('1m', 'T', true, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_1m_TSDn_Close()
    begin
        Go('1m', 'T', true, true, false, 'Close');
        Cell.Check('end1;R4;R4;R6;R4;call;');
    end;

    [Test]
    procedure AF_G_2m_Nnnn_First()
    begin
        Go('2m', 'N', false, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_Nnnn_Next()
    begin
        Go('2m', 'N', false, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_Nnnn_Previous()
    begin
        Go('2m', 'N', false, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_Nnnn_Last()
    begin
        Go('2m', 'N', false, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_Nnnn_Filter()
    begin
        Go('2m', 'N', false, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_Nnnn_GoToRecord()
    begin
        Go('2m', 'N', false, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_Nnnn_GoToKey()
    begin
        Go('2m', 'N', false, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_Nnnn_Value()
    begin
        Go('2m', 'N', false, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_Nnnn_New()
    begin
        Go('2m', 'N', false, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_Nnnn_Close()
    begin
        Go('2m', 'N', false, false, false, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;');
    end;

    [Test]
    procedure AF_G_2m_NnnM_First()
    begin
        Go('2m', 'N', false, false, true, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NnnM_Next()
    begin
        Go('2m', 'N', false, false, true, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NnnM_Previous()
    begin
        Go('2m', 'N', false, false, true, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NnnM_Last()
    begin
        Go('2m', 'N', false, false, true, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NnnM_Filter()
    begin
        Go('2m', 'N', false, false, true, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NnnM_GoToRecord()
    begin
        Go('2m', 'N', false, false, true, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NnnM_GoToKey()
    begin
        Go('2m', 'N', false, false, true, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NnnM_Value()
    begin
        Go('2m', 'N', false, false, true, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NnnM_New()
    begin
        Go('2m', 'N', false, false, true, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NnnM_Close()
    begin
        Go('2m', 'N', false, false, true, 'Close');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;');
    end;

    [Test]
    procedure AF_G_2m_NnDn_First()
    begin
        Go('2m', 'N', false, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NnDn_Next()
    begin
        Go('2m', 'N', false, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NnDn_Previous()
    begin
        Go('2m', 'N', false, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NnDn_Last()
    begin
        Go('2m', 'N', false, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NnDn_Filter()
    begin
        Go('2m', 'N', false, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NnDn_GoToRecord()
    begin
        Go('2m', 'N', false, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NnDn_GoToKey()
    begin
        Go('2m', 'N', false, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NnDn_Value()
    begin
        Go('2m', 'N', false, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NnDn_New()
    begin
        Go('2m', 'N', false, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NnDn_Close()
    begin
        Go('2m', 'N', false, true, false, 'Close');
        Cell.Check('end2;R4;R4;R6;R4;call;');
    end;

    [Test]
    procedure AF_G_2m_NSnn_First()
    begin
        Go('2m', 'N', true, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSnn_Next()
    begin
        Go('2m', 'N', true, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSnn_Previous()
    begin
        Go('2m', 'N', true, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSnn_Last()
    begin
        Go('2m', 'N', true, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSnn_Filter()
    begin
        Go('2m', 'N', true, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSnn_GoToRecord()
    begin
        Go('2m', 'N', true, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSnn_GoToKey()
    begin
        Go('2m', 'N', true, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSnn_Value()
    begin
        Go('2m', 'N', true, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSnn_New()
    begin
        Go('2m', 'N', true, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSnn_Close()
    begin
        Go('2m', 'N', true, false, false, 'Close');
        Cell.Check('end2;R2;call;');
    end;

    [Test]
    procedure AF_G_2m_NSnM_First()
    begin
        Go('2m', 'N', true, false, true, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSnM_Next()
    begin
        Go('2m', 'N', true, false, true, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSnM_Previous()
    begin
        Go('2m', 'N', true, false, true, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSnM_Last()
    begin
        Go('2m', 'N', true, false, true, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSnM_Filter()
    begin
        Go('2m', 'N', true, false, true, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSnM_GoToRecord()
    begin
        Go('2m', 'N', true, false, true, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSnM_GoToKey()
    begin
        Go('2m', 'N', true, false, true, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSnM_Value()
    begin
        Go('2m', 'N', true, false, true, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSnM_New()
    begin
        Go('2m', 'N', true, false, true, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSnM_Close()
    begin
        Go('2m', 'N', true, false, true, 'Close');
        Cell.Check('end4;R4;call;');
    end;

    [Test]
    procedure AF_G_2m_NSDn_First()
    begin
        Go('2m', 'N', true, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSDn_Next()
    begin
        Go('2m', 'N', true, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSDn_Previous()
    begin
        Go('2m', 'N', true, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSDn_Last()
    begin
        Go('2m', 'N', true, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSDn_Filter()
    begin
        Go('2m', 'N', true, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSDn_GoToRecord()
    begin
        Go('2m', 'N', true, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSDn_GoToKey()
    begin
        Go('2m', 'N', true, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSDn_Value()
    begin
        Go('2m', 'N', true, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSDn_New()
    begin
        Go('2m', 'N', true, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_NSDn_Close()
    begin
        Go('2m', 'N', true, true, false, 'Close');
        Cell.Check('end2;R4;call;');
    end;

    [Test]
    procedure AF_G_2m_Fnnn_First()
    begin
        Go('2m', 'F', false, false, false, 'First');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;Yes;at2;');
    end;

    [Test]
    procedure AF_G_2m_Fnnn_Next()
    begin
        Go('2m', 'F', false, false, false, 'Next');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_2m_Fnnn_Previous()
    begin
        Go('2m', 'F', false, false, false, 'Previous');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;No;at2;');
    end;

    [Test]
    procedure AF_G_2m_Fnnn_Last()
    begin
        Go('2m', 'F', false, false, false, 'Last');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;Yes;at6;');
    end;

    [Test]
    procedure AF_G_2m_Fnnn_Filter()
    begin
        Go('2m', 'F', false, false, false, 'Filter');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;R4;at4;');
    end;

    [Test]
    procedure AF_G_2m_Fnnn_GoToRecord()
    begin
        Go('2m', 'F', false, false, false, 'GoToRecord');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_2m_Fnnn_GoToKey()
    begin
        Go('2m', 'F', false, false, false, 'GoToKey');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_2m_Fnnn_Value()
    begin
        Go('2m', 'F', false, false, false, 'Value');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;at2;');
    end;

    [Test]
    procedure AF_G_2m_Fnnn_New()
    begin
        Go('2m', 'F', false, false, false, 'New');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;at0;');
    end;

    [Test]
    procedure AF_G_2m_Fnnn_Close()
    begin
        Go('2m', 'F', false, false, false, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;');
    end;

    [Test]
    procedure AF_G_2m_FnnM_First()
    begin
        Go('2m', 'F', false, false, true, 'First');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;Yes;at2;');
    end;

    [Test]
    procedure AF_G_2m_FnnM_Next()
    begin
        Go('2m', 'F', false, false, true, 'Next');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;Yes;at6;');
    end;

    [Test]
    procedure AF_G_2m_FnnM_Previous()
    begin
        Go('2m', 'F', false, false, true, 'Previous');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;Yes;at2;');
    end;

    [Test]
    procedure AF_G_2m_FnnM_Last()
    begin
        Go('2m', 'F', false, false, true, 'Last');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;Yes;at6;');
    end;

    [Test]
    procedure AF_G_2m_FnnM_Filter()
    begin
        Go('2m', 'F', false, false, true, 'Filter');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;R4;at4;');
    end;

    [Test]
    procedure AF_G_2m_FnnM_GoToRecord()
    begin
        Go('2m', 'F', false, false, true, 'GoToRecord');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_2m_FnnM_GoToKey()
    begin
        Go('2m', 'F', false, false, true, 'GoToKey');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_2m_FnnM_Value()
    begin
        Go('2m', 'F', false, false, true, 'Value');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;at4;');
    end;

    [Test]
    procedure AF_G_2m_FnnM_New()
    begin
        Go('2m', 'F', false, false, true, 'New');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;at0;');
    end;

    [Test]
    procedure AF_G_2m_FnnM_Close()
    begin
        Go('2m', 'F', false, false, true, 'Close');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;');
    end;

    [Test]
    procedure AF_G_2m_FnDn_First()
    begin
        Go('2m', 'F', false, true, false, 'First');
        Cell.Check('end2;R4;R4;R6;R4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_2m_FnDn_Next()
    begin
        Go('2m', 'F', false, true, false, 'Next');
        Cell.Check('end2;R4;R4;R6;R4;call;Yes;at6;');
    end;

    [Test]
    procedure AF_G_2m_FnDn_Previous()
    begin
        Go('2m', 'F', false, true, false, 'Previous');
        Cell.Check('end2;R4;R4;R6;R4;call;No;at4;');
    end;

    [Test]
    procedure AF_G_2m_FnDn_Last()
    begin
        Go('2m', 'F', false, true, false, 'Last');
        Cell.Check('end2;R4;R4;R6;R4;call;Yes;at6;');
    end;

    [Test]
    procedure AF_G_2m_FnDn_Filter()
    begin
        Go('2m', 'F', false, true, false, 'Filter');
        Cell.Check('end2;R4;R4;R6;R4;call;R4;at4;');
    end;

    [Test]
    procedure AF_G_2m_FnDn_GoToRecord()
    begin
        Go('2m', 'F', false, true, false, 'GoToRecord');
        Cell.Check('end2;R4;R4;R6;R4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_2m_FnDn_GoToKey()
    begin
        Go('2m', 'F', false, true, false, 'GoToKey');
        Cell.Check('end2;R4;R4;R6;R4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_2m_FnDn_Value()
    begin
        Go('2m', 'F', false, true, false, 'Value');
        Cell.Check('end2;R4;R4;R6;R4;call;at4;');
    end;

    [Test]
    procedure AF_G_2m_FnDn_New()
    begin
        Go('2m', 'F', false, true, false, 'New');
        Cell.Check('end2;R4;R4;R6;R4;call;at0;');
    end;

    [Test]
    procedure AF_G_2m_FnDn_Close()
    begin
        Go('2m', 'F', false, true, false, 'Close');
        Cell.Check('end2;R4;R4;R6;R4;call;');
    end;

    [Test]
    procedure AF_G_2m_FSnn_First()
    begin
        Go('2m', 'F', true, false, false, 'First');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;Yes;at2;');
    end;

    [Test]
    procedure AF_G_2m_FSnn_Next()
    begin
        Go('2m', 'F', true, false, false, 'Next');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_2m_FSnn_Previous()
    begin
        Go('2m', 'F', true, false, false, 'Previous');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;No;at2;');
    end;

    [Test]
    procedure AF_G_2m_FSnn_Last()
    begin
        Go('2m', 'F', true, false, false, 'Last');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;Yes;at6;');
    end;

    [Test]
    procedure AF_G_2m_FSnn_Filter()
    begin
        Go('2m', 'F', true, false, false, 'Filter');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;R4;at4;');
    end;

    [Test]
    procedure AF_G_2m_FSnn_GoToRecord()
    begin
        Go('2m', 'F', true, false, false, 'GoToRecord');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_2m_FSnn_GoToKey()
    begin
        Go('2m', 'F', true, false, false, 'GoToKey');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_2m_FSnn_Value()
    begin
        Go('2m', 'F', true, false, false, 'Value');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;at2;');
    end;

    [Test]
    procedure AF_G_2m_FSnn_New()
    begin
        Go('2m', 'F', true, false, false, 'New');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;at0;');
    end;

    [Test]
    procedure AF_G_2m_FSnn_Close()
    begin
        Go('2m', 'F', true, false, false, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;');
    end;

    [Test]
    procedure AF_G_2m_FSnM_First()
    begin
        Go('2m', 'F', true, false, true, 'First');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;Yes;at2;');
    end;

    [Test]
    procedure AF_G_2m_FSnM_Next()
    begin
        Go('2m', 'F', true, false, true, 'Next');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;Yes;at6;');
    end;

    [Test]
    procedure AF_G_2m_FSnM_Previous()
    begin
        Go('2m', 'F', true, false, true, 'Previous');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;Yes;at2;');
    end;

    [Test]
    procedure AF_G_2m_FSnM_Last()
    begin
        Go('2m', 'F', true, false, true, 'Last');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;Yes;at6;');
    end;

    [Test]
    procedure AF_G_2m_FSnM_Filter()
    begin
        Go('2m', 'F', true, false, true, 'Filter');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;R4;at4;');
    end;

    [Test]
    procedure AF_G_2m_FSnM_GoToRecord()
    begin
        Go('2m', 'F', true, false, true, 'GoToRecord');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_2m_FSnM_GoToKey()
    begin
        Go('2m', 'F', true, false, true, 'GoToKey');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_2m_FSnM_Value()
    begin
        Go('2m', 'F', true, false, true, 'Value');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;at4;');
    end;

    [Test]
    procedure AF_G_2m_FSnM_New()
    begin
        Go('2m', 'F', true, false, true, 'New');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;at0;');
    end;

    [Test]
    procedure AF_G_2m_FSnM_Close()
    begin
        Go('2m', 'F', true, false, true, 'Close');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;');
    end;

    [Test]
    procedure AF_G_2m_FSDn_First()
    begin
        Go('2m', 'F', true, true, false, 'First');
        Cell.Check('end2;R4;R4;R6;R4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_2m_FSDn_Next()
    begin
        Go('2m', 'F', true, true, false, 'Next');
        Cell.Check('end2;R4;R4;R6;R4;call;Yes;at6;');
    end;

    [Test]
    procedure AF_G_2m_FSDn_Previous()
    begin
        Go('2m', 'F', true, true, false, 'Previous');
        Cell.Check('end2;R4;R4;R6;R4;call;No;at4;');
    end;

    [Test]
    procedure AF_G_2m_FSDn_Last()
    begin
        Go('2m', 'F', true, true, false, 'Last');
        Cell.Check('end2;R4;R4;R6;R4;call;Yes;at6;');
    end;

    [Test]
    procedure AF_G_2m_FSDn_Filter()
    begin
        Go('2m', 'F', true, true, false, 'Filter');
        Cell.Check('end2;R4;R4;R6;R4;call;R4;at4;');
    end;

    [Test]
    procedure AF_G_2m_FSDn_GoToRecord()
    begin
        Go('2m', 'F', true, true, false, 'GoToRecord');
        Cell.Check('end2;R4;R4;R6;R4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_2m_FSDn_GoToKey()
    begin
        Go('2m', 'F', true, true, false, 'GoToKey');
        Cell.Check('end2;R4;R4;R6;R4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_2m_FSDn_Value()
    begin
        Go('2m', 'F', true, true, false, 'Value');
        Cell.Check('end2;R4;R4;R6;R4;call;at4;');
    end;

    [Test]
    procedure AF_G_2m_FSDn_New()
    begin
        Go('2m', 'F', true, true, false, 'New');
        Cell.Check('end2;R4;R4;R6;R4;call;at0;');
    end;

    [Test]
    procedure AF_G_2m_FSDn_Close()
    begin
        Go('2m', 'F', true, true, false, 'Close');
        Cell.Check('end2;R4;R4;R6;R4;call;');
    end;

    [Test]
    procedure AF_G_2m_Tnnn_First()
    begin
        Go('2m', 'T', false, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_Tnnn_Next()
    begin
        Go('2m', 'T', false, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_Tnnn_Previous()
    begin
        Go('2m', 'T', false, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_Tnnn_Last()
    begin
        Go('2m', 'T', false, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_Tnnn_Filter()
    begin
        Go('2m', 'T', false, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_Tnnn_GoToRecord()
    begin
        Go('2m', 'T', false, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_Tnnn_GoToKey()
    begin
        Go('2m', 'T', false, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_Tnnn_Value()
    begin
        Go('2m', 'T', false, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_Tnnn_New()
    begin
        Go('2m', 'T', false, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_Tnnn_Close()
    begin
        Go('2m', 'T', false, false, false, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;');
    end;

    [Test]
    procedure AF_G_2m_TnnM_First()
    begin
        Go('2m', 'T', false, false, true, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TnnM_Next()
    begin
        Go('2m', 'T', false, false, true, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TnnM_Previous()
    begin
        Go('2m', 'T', false, false, true, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TnnM_Last()
    begin
        Go('2m', 'T', false, false, true, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TnnM_Filter()
    begin
        Go('2m', 'T', false, false, true, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TnnM_GoToRecord()
    begin
        Go('2m', 'T', false, false, true, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TnnM_GoToKey()
    begin
        Go('2m', 'T', false, false, true, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TnnM_Value()
    begin
        Go('2m', 'T', false, false, true, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TnnM_New()
    begin
        Go('2m', 'T', false, false, true, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TnnM_Close()
    begin
        Go('2m', 'T', false, false, true, 'Close');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;');
    end;

    [Test]
    procedure AF_G_2m_TnDn_First()
    begin
        Go('2m', 'T', false, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TnDn_Next()
    begin
        Go('2m', 'T', false, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TnDn_Previous()
    begin
        Go('2m', 'T', false, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TnDn_Last()
    begin
        Go('2m', 'T', false, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TnDn_Filter()
    begin
        Go('2m', 'T', false, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TnDn_GoToRecord()
    begin
        Go('2m', 'T', false, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TnDn_GoToKey()
    begin
        Go('2m', 'T', false, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TnDn_Value()
    begin
        Go('2m', 'T', false, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TnDn_New()
    begin
        Go('2m', 'T', false, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TnDn_Close()
    begin
        Go('2m', 'T', false, true, false, 'Close');
        Cell.Check('end2;R4;R4;R6;R4;call;');
    end;

    [Test]
    procedure AF_G_2m_TSnn_First()
    begin
        Go('2m', 'T', true, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSnn_Next()
    begin
        Go('2m', 'T', true, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSnn_Previous()
    begin
        Go('2m', 'T', true, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSnn_Last()
    begin
        Go('2m', 'T', true, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSnn_Filter()
    begin
        Go('2m', 'T', true, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSnn_GoToRecord()
    begin
        Go('2m', 'T', true, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSnn_GoToKey()
    begin
        Go('2m', 'T', true, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSnn_Value()
    begin
        Go('2m', 'T', true, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSnn_New()
    begin
        Go('2m', 'T', true, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSnn_Close()
    begin
        Go('2m', 'T', true, false, false, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;');
    end;

    [Test]
    procedure AF_G_2m_TSnM_First()
    begin
        Go('2m', 'T', true, false, true, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSnM_Next()
    begin
        Go('2m', 'T', true, false, true, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSnM_Previous()
    begin
        Go('2m', 'T', true, false, true, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSnM_Last()
    begin
        Go('2m', 'T', true, false, true, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSnM_Filter()
    begin
        Go('2m', 'T', true, false, true, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSnM_GoToRecord()
    begin
        Go('2m', 'T', true, false, true, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSnM_GoToKey()
    begin
        Go('2m', 'T', true, false, true, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSnM_Value()
    begin
        Go('2m', 'T', true, false, true, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSnM_New()
    begin
        Go('2m', 'T', true, false, true, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSnM_Close()
    begin
        Go('2m', 'T', true, false, true, 'Close');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;');
    end;

    [Test]
    procedure AF_G_2m_TSDn_First()
    begin
        Go('2m', 'T', true, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSDn_Next()
    begin
        Go('2m', 'T', true, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSDn_Previous()
    begin
        Go('2m', 'T', true, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSDn_Last()
    begin
        Go('2m', 'T', true, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSDn_Filter()
    begin
        Go('2m', 'T', true, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSDn_GoToRecord()
    begin
        Go('2m', 'T', true, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSDn_GoToKey()
    begin
        Go('2m', 'T', true, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSDn_Value()
    begin
        Go('2m', 'T', true, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSDn_New()
    begin
        Go('2m', 'T', true, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_2m_TSDn_Close()
    begin
        Go('2m', 'T', true, true, false, 'Close');
        Cell.Check('end2;R4;R4;R6;R4;call;');
    end;

    [Test]
    procedure AF_G_3u_Nnnn_First()
    begin
        Go('3u', 'N', false, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Nnnn_Next()
    begin
        Go('3u', 'N', false, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Nnnn_Previous()
    begin
        Go('3u', 'N', false, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Nnnn_Last()
    begin
        Go('3u', 'N', false, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Nnnn_Filter()
    begin
        Go('3u', 'N', false, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Nnnn_GoToRecord()
    begin
        Go('3u', 'N', false, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Nnnn_GoToKey()
    begin
        Go('3u', 'N', false, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Nnnn_Value()
    begin
        Go('3u', 'N', false, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Nnnn_New()
    begin
        Go('3u', 'N', false, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Nnnn_Close()
    begin
        Go('3u', 'N', false, false, false, 'Close');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;');
    end;

    [Test]
    procedure AF_G_3u_NnDn_First()
    begin
        Go('3u', 'N', false, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NnDn_Next()
    begin
        Go('3u', 'N', false, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NnDn_Previous()
    begin
        Go('3u', 'N', false, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NnDn_Last()
    begin
        Go('3u', 'N', false, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NnDn_Filter()
    begin
        Go('3u', 'N', false, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NnDn_GoToRecord()
    begin
        Go('3u', 'N', false, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NnDn_GoToKey()
    begin
        Go('3u', 'N', false, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NnDn_Value()
    begin
        Go('3u', 'N', false, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NnDn_New()
    begin
        Go('3u', 'N', false, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NnDn_Close()
    begin
        Go('3u', 'N', false, true, false, 'Close');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;');
    end;

    [Test]
    procedure AF_G_3u_NSnn_First()
    begin
        Go('3u', 'N', true, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NSnn_Next()
    begin
        Go('3u', 'N', true, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NSnn_Previous()
    begin
        Go('3u', 'N', true, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NSnn_Last()
    begin
        Go('3u', 'N', true, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NSnn_Filter()
    begin
        Go('3u', 'N', true, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NSnn_GoToRecord()
    begin
        Go('3u', 'N', true, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NSnn_GoToKey()
    begin
        Go('3u', 'N', true, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NSnn_Value()
    begin
        Go('3u', 'N', true, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NSnn_New()
    begin
        Go('3u', 'N', true, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NSnn_Close()
    begin
        Go('3u', 'N', true, false, false, 'Close');
        Cell.Check('end3;R3;call;');
    end;

    [Test]
    procedure AF_G_3u_NSDn_First()
    begin
        Go('3u', 'N', true, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NSDn_Next()
    begin
        Go('3u', 'N', true, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NSDn_Previous()
    begin
        Go('3u', 'N', true, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NSDn_Last()
    begin
        Go('3u', 'N', true, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NSDn_Filter()
    begin
        Go('3u', 'N', true, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NSDn_GoToRecord()
    begin
        Go('3u', 'N', true, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NSDn_GoToKey()
    begin
        Go('3u', 'N', true, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NSDn_Value()
    begin
        Go('3u', 'N', true, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NSDn_New()
    begin
        Go('3u', 'N', true, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_NSDn_Close()
    begin
        Go('3u', 'N', true, true, false, 'Close');
        Cell.Check('end3;R4;call;');
    end;

    [Test]
    procedure AF_G_3u_Fnnn_First()
    begin
        Go('3u', 'F', false, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Fnnn_Next()
    begin
        Go('3u', 'F', false, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Fnnn_Previous()
    begin
        Go('3u', 'F', false, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Fnnn_Last()
    begin
        Go('3u', 'F', false, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Fnnn_Filter()
    begin
        Go('3u', 'F', false, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Fnnn_GoToRecord()
    begin
        Go('3u', 'F', false, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Fnnn_GoToKey()
    begin
        Go('3u', 'F', false, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Fnnn_Value()
    begin
        Go('3u', 'F', false, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Fnnn_New()
    begin
        Go('3u', 'F', false, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Fnnn_Close()
    begin
        Go('3u', 'F', false, false, false, 'Close');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_FnDn_First()
    begin
        Go('3u', 'F', false, true, false, 'First');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;Yes;at2;');
    end;

    [Test]
    procedure AF_G_3u_FnDn_Next()
    begin
        Go('3u', 'F', false, true, false, 'Next');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;Yes;at6;');
    end;

    [Test]
    procedure AF_G_3u_FnDn_Previous()
    begin
        Go('3u', 'F', false, true, false, 'Previous');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;Yes;at2;');
    end;

    [Test]
    procedure AF_G_3u_FnDn_Last()
    begin
        Go('3u', 'F', false, true, false, 'Last');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;Yes;at6;');
    end;

    [Test]
    procedure AF_G_3u_FnDn_Filter()
    begin
        Go('3u', 'F', false, true, false, 'Filter');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;R4;at4;');
    end;

    [Test]
    procedure AF_G_3u_FnDn_GoToRecord()
    begin
        Go('3u', 'F', false, true, false, 'GoToRecord');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_3u_FnDn_GoToKey()
    begin
        Go('3u', 'F', false, true, false, 'GoToKey');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_3u_FnDn_Value()
    begin
        Go('3u', 'F', false, true, false, 'Value');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;at4;');
    end;

    [Test]
    procedure AF_G_3u_FnDn_New()
    begin
        Go('3u', 'F', false, true, false, 'New');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;at0;');
    end;

    [Test]
    procedure AF_G_3u_FnDn_Close()
    begin
        Go('3u', 'F', false, true, false, 'Close');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;');
    end;

    [Test]
    procedure AF_G_3u_FSnn_First()
    begin
        Go('3u', 'F', true, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_FSnn_Next()
    begin
        Go('3u', 'F', true, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_FSnn_Previous()
    begin
        Go('3u', 'F', true, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_FSnn_Last()
    begin
        Go('3u', 'F', true, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_FSnn_Filter()
    begin
        Go('3u', 'F', true, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_FSnn_GoToRecord()
    begin
        Go('3u', 'F', true, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_FSnn_GoToKey()
    begin
        Go('3u', 'F', true, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_FSnn_Value()
    begin
        Go('3u', 'F', true, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_FSnn_New()
    begin
        Go('3u', 'F', true, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_FSnn_Close()
    begin
        Go('3u', 'F', true, false, false, 'Close');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_FSDn_First()
    begin
        Go('3u', 'F', true, true, false, 'First');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;Yes;at2;');
    end;

    [Test]
    procedure AF_G_3u_FSDn_Next()
    begin
        Go('3u', 'F', true, true, false, 'Next');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;Yes;at6;');
    end;

    [Test]
    procedure AF_G_3u_FSDn_Previous()
    begin
        Go('3u', 'F', true, true, false, 'Previous');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;Yes;at2;');
    end;

    [Test]
    procedure AF_G_3u_FSDn_Last()
    begin
        Go('3u', 'F', true, true, false, 'Last');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;Yes;at6;');
    end;

    [Test]
    procedure AF_G_3u_FSDn_Filter()
    begin
        Go('3u', 'F', true, true, false, 'Filter');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;R4;at4;');
    end;

    [Test]
    procedure AF_G_3u_FSDn_GoToRecord()
    begin
        Go('3u', 'F', true, true, false, 'GoToRecord');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_3u_FSDn_GoToKey()
    begin
        Go('3u', 'F', true, true, false, 'GoToKey');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;Yes;at4;');
    end;

    [Test]
    procedure AF_G_3u_FSDn_Value()
    begin
        Go('3u', 'F', true, true, false, 'Value');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;at4;');
    end;

    [Test]
    procedure AF_G_3u_FSDn_New()
    begin
        Go('3u', 'F', true, true, false, 'New');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;at0;');
    end;

    [Test]
    procedure AF_G_3u_FSDn_Close()
    begin
        Go('3u', 'F', true, true, false, 'Close');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;');
    end;

    [Test]
    procedure AF_G_3u_Tnnn_First()
    begin
        Go('3u', 'T', false, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Tnnn_Next()
    begin
        Go('3u', 'T', false, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Tnnn_Previous()
    begin
        Go('3u', 'T', false, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Tnnn_Last()
    begin
        Go('3u', 'T', false, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Tnnn_Filter()
    begin
        Go('3u', 'T', false, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Tnnn_GoToRecord()
    begin
        Go('3u', 'T', false, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Tnnn_GoToKey()
    begin
        Go('3u', 'T', false, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Tnnn_Value()
    begin
        Go('3u', 'T', false, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Tnnn_New()
    begin
        Go('3u', 'T', false, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_Tnnn_Close()
    begin
        Go('3u', 'T', false, false, false, 'Close');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;');
    end;

    [Test]
    procedure AF_G_3u_TnDn_First()
    begin
        Go('3u', 'T', false, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TnDn_Next()
    begin
        Go('3u', 'T', false, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TnDn_Previous()
    begin
        Go('3u', 'T', false, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TnDn_Last()
    begin
        Go('3u', 'T', false, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TnDn_Filter()
    begin
        Go('3u', 'T', false, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TnDn_GoToRecord()
    begin
        Go('3u', 'T', false, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TnDn_GoToKey()
    begin
        Go('3u', 'T', false, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TnDn_Value()
    begin
        Go('3u', 'T', false, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TnDn_New()
    begin
        Go('3u', 'T', false, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TnDn_Close()
    begin
        Go('3u', 'T', false, true, false, 'Close');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;');
    end;

    [Test]
    procedure AF_G_3u_TSnn_First()
    begin
        Go('3u', 'T', true, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TSnn_Next()
    begin
        Go('3u', 'T', true, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TSnn_Previous()
    begin
        Go('3u', 'T', true, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TSnn_Last()
    begin
        Go('3u', 'T', true, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TSnn_Filter()
    begin
        Go('3u', 'T', true, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TSnn_GoToRecord()
    begin
        Go('3u', 'T', true, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TSnn_GoToKey()
    begin
        Go('3u', 'T', true, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TSnn_Value()
    begin
        Go('3u', 'T', true, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TSnn_New()
    begin
        Go('3u', 'T', true, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TSnn_Close()
    begin
        Go('3u', 'T', true, false, false, 'Close');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;');
    end;

    [Test]
    procedure AF_G_3u_TSDn_First()
    begin
        Go('3u', 'T', true, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TSDn_Next()
    begin
        Go('3u', 'T', true, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TSDn_Previous()
    begin
        Go('3u', 'T', true, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TSDn_Last()
    begin
        Go('3u', 'T', true, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TSDn_Filter()
    begin
        Go('3u', 'T', true, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TSDn_GoToRecord()
    begin
        Go('3u', 'T', true, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TSDn_GoToKey()
    begin
        Go('3u', 'T', true, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TSDn_Value()
    begin
        Go('3u', 'T', true, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TSDn_New()
    begin
        Go('3u', 'T', true, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_G_3u_TSDn_Close()
    begin
        Go('3u', 'T', true, true, false, 'Close');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;');
    end;

    local procedure Go(Pos: Text; Upd: Text; Save: Boolean; Delete: Boolean; Move: Boolean; Call: Text)
    var
        Row: Record "MA Row";
        P: TestPage "MA Get";
        i: Integer;
    begin
        Cell.Start(Pos, Upd, Save, Delete, Move);
        P.OpenEdit();
        P.First();
        for i := 2 to RowOf(Pos) do
            P.Next();
        P.ShowMarked.Invoke();
        Cell.Log('call');
        case Call of
            'First':
                Cell.Log(Format(P.First()));
            'Next':
                Cell.Log(Format(P.Next()));
            'Previous':
                Cell.Log(Format(P.Previous()));
            'Last':
                Cell.Log(Format(P.Last()));
            'Filter':
                P.Filter.SetFilter("No.", '4');
            'GoToRecord':
                begin
                    Row.Get(4);
                    Cell.Log(Format(P.GoToRecord(Row)));
                end;
            'GoToKey':
                Cell.Log(Format(P.GoToKey(4)));
            'New':
                P.New();
            'Close':
                begin
                    P.Close();
                    exit;
                end;
        end;
        Cell.Log('at' + P."No.".Value());
    end;

    local procedure RowOf(Pos: Text) RowNo: Integer
    begin
        Evaluate(RowNo, CopyStr(Pos, 1, 1));
    end;

    var
        Cell: Codeunit "MA Cell";
}

codeunit 64716 "MA Get Curr Tests"
{
    Subtype = Test;

    [Test]
    procedure AF_C_1u_Nnnn_First()
    begin
        Go('1u', 'N', false, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Nnnn_Next()
    begin
        Go('1u', 'N', false, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Nnnn_Previous()
    begin
        Go('1u', 'N', false, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Nnnn_Last()
    begin
        Go('1u', 'N', false, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Nnnn_Filter()
    begin
        Go('1u', 'N', false, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Nnnn_GoToRecord()
    begin
        Go('1u', 'N', false, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Nnnn_GoToKey()
    begin
        Go('1u', 'N', false, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Nnnn_Value()
    begin
        Go('1u', 'N', false, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Nnnn_New()
    begin
        Go('1u', 'N', false, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Nnnn_Close()
    begin
        Go('1u', 'N', false, false, false, 'Close');
        Cell.Check('end1;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_1u_NnDn_First()
    begin
        Go('1u', 'N', false, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NnDn_Next()
    begin
        Go('1u', 'N', false, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NnDn_Previous()
    begin
        Go('1u', 'N', false, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NnDn_Last()
    begin
        Go('1u', 'N', false, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NnDn_Filter()
    begin
        Go('1u', 'N', false, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NnDn_GoToRecord()
    begin
        Go('1u', 'N', false, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NnDn_GoToKey()
    begin
        Go('1u', 'N', false, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NnDn_Value()
    begin
        Go('1u', 'N', false, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NnDn_New()
    begin
        Go('1u', 'N', false, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NnDn_Close()
    begin
        Go('1u', 'N', false, true, false, 'Close');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_1u_NSnn_First()
    begin
        Go('1u', 'N', true, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NSnn_Next()
    begin
        Go('1u', 'N', true, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NSnn_Previous()
    begin
        Go('1u', 'N', true, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NSnn_Last()
    begin
        Go('1u', 'N', true, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NSnn_Filter()
    begin
        Go('1u', 'N', true, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NSnn_GoToRecord()
    begin
        Go('1u', 'N', true, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NSnn_GoToKey()
    begin
        Go('1u', 'N', true, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NSnn_Value()
    begin
        Go('1u', 'N', true, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NSnn_New()
    begin
        Go('1u', 'N', true, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NSnn_Close()
    begin
        Go('1u', 'N', true, false, false, 'Close');
        Cell.Check('end1;R1;call;');
    end;

    [Test]
    procedure AF_C_1u_NSDn_First()
    begin
        Go('1u', 'N', true, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NSDn_Next()
    begin
        Go('1u', 'N', true, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NSDn_Previous()
    begin
        Go('1u', 'N', true, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NSDn_Last()
    begin
        Go('1u', 'N', true, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NSDn_Filter()
    begin
        Go('1u', 'N', true, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NSDn_GoToRecord()
    begin
        Go('1u', 'N', true, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NSDn_GoToKey()
    begin
        Go('1u', 'N', true, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NSDn_Value()
    begin
        Go('1u', 'N', true, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NSDn_New()
    begin
        Go('1u', 'N', true, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_NSDn_Close()
    begin
        Go('1u', 'N', true, true, false, 'Close');
        Cell.Check('end1;C2;R2;call;');
    end;

    [Test]
    procedure AF_C_1u_Fnnn_First()
    begin
        Go('1u', 'F', false, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Fnnn_Next()
    begin
        Go('1u', 'F', false, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Fnnn_Previous()
    begin
        Go('1u', 'F', false, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Fnnn_Last()
    begin
        Go('1u', 'F', false, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Fnnn_Filter()
    begin
        Go('1u', 'F', false, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Fnnn_GoToRecord()
    begin
        Go('1u', 'F', false, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Fnnn_GoToKey()
    begin
        Go('1u', 'F', false, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Fnnn_Value()
    begin
        Go('1u', 'F', false, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Fnnn_New()
    begin
        Go('1u', 'F', false, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Fnnn_Close()
    begin
        Go('1u', 'F', false, false, false, 'Close');
        Cell.Check('end1;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_1u_FnDn_First()
    begin
        Go('1u', 'F', false, true, false, 'First');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;Yes;at2;');
    end;

    [Test]
    procedure AF_C_1u_FnDn_Next()
    begin
        Go('1u', 'F', false, true, false, 'Next');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_1u_FnDn_Previous()
    begin
        Go('1u', 'F', false, true, false, 'Previous');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;No;at2;');
    end;

    [Test]
    procedure AF_C_1u_FnDn_Last()
    begin
        Go('1u', 'F', false, true, false, 'Last');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;C0;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_1u_FnDn_Filter()
    begin
        Go('1u', 'F', false, true, false, 'Filter');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;R4;R4;C4;at4;');
    end;

    [Test]
    procedure AF_C_1u_FnDn_GoToRecord()
    begin
        Go('1u', 'F', false, true, false, 'GoToRecord');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_1u_FnDn_GoToKey()
    begin
        Go('1u', 'F', false, true, false, 'GoToKey');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_1u_FnDn_Value()
    begin
        Go('1u', 'F', false, true, false, 'Value');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;at2;');
    end;

    [Test]
    procedure AF_C_1u_FnDn_New()
    begin
        Go('1u', 'F', false, true, false, 'New');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;C0;at0;');
    end;

    [Test]
    procedure AF_C_1u_FnDn_Close()
    begin
        Go('1u', 'F', false, true, false, 'Close');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_1u_FSnn_First()
    begin
        Go('1u', 'F', true, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_FSnn_Next()
    begin
        Go('1u', 'F', true, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_FSnn_Previous()
    begin
        Go('1u', 'F', true, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_FSnn_Last()
    begin
        Go('1u', 'F', true, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_FSnn_Filter()
    begin
        Go('1u', 'F', true, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_FSnn_GoToRecord()
    begin
        Go('1u', 'F', true, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_FSnn_GoToKey()
    begin
        Go('1u', 'F', true, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_FSnn_Value()
    begin
        Go('1u', 'F', true, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_FSnn_New()
    begin
        Go('1u', 'F', true, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_FSnn_Close()
    begin
        Go('1u', 'F', true, false, false, 'Close');
        Cell.Check('end1;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_1u_FSDn_First()
    begin
        Go('1u', 'F', true, true, false, 'First');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;Yes;at2;');
    end;

    [Test]
    procedure AF_C_1u_FSDn_Next()
    begin
        Go('1u', 'F', true, true, false, 'Next');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_1u_FSDn_Previous()
    begin
        Go('1u', 'F', true, true, false, 'Previous');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;No;at2;');
    end;

    [Test]
    procedure AF_C_1u_FSDn_Last()
    begin
        Go('1u', 'F', true, true, false, 'Last');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;C0;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_1u_FSDn_Filter()
    begin
        Go('1u', 'F', true, true, false, 'Filter');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;R4;R4;C4;at4;');
    end;

    [Test]
    procedure AF_C_1u_FSDn_GoToRecord()
    begin
        Go('1u', 'F', true, true, false, 'GoToRecord');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_1u_FSDn_GoToKey()
    begin
        Go('1u', 'F', true, true, false, 'GoToKey');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_1u_FSDn_Value()
    begin
        Go('1u', 'F', true, true, false, 'Value');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;at2;');
    end;

    [Test]
    procedure AF_C_1u_FSDn_New()
    begin
        Go('1u', 'F', true, true, false, 'New');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;C0;at0;');
    end;

    [Test]
    procedure AF_C_1u_FSDn_Close()
    begin
        Go('1u', 'F', true, true, false, 'Close');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_1u_Tnnn_First()
    begin
        Go('1u', 'T', false, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Tnnn_Next()
    begin
        Go('1u', 'T', false, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Tnnn_Previous()
    begin
        Go('1u', 'T', false, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Tnnn_Last()
    begin
        Go('1u', 'T', false, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Tnnn_Filter()
    begin
        Go('1u', 'T', false, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Tnnn_GoToRecord()
    begin
        Go('1u', 'T', false, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Tnnn_GoToKey()
    begin
        Go('1u', 'T', false, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Tnnn_Value()
    begin
        Go('1u', 'T', false, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Tnnn_New()
    begin
        Go('1u', 'T', false, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_Tnnn_Close()
    begin
        Go('1u', 'T', false, false, false, 'Close');
        Cell.Check('end1;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_1u_TnDn_First()
    begin
        Go('1u', 'T', false, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TnDn_Next()
    begin
        Go('1u', 'T', false, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TnDn_Previous()
    begin
        Go('1u', 'T', false, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TnDn_Last()
    begin
        Go('1u', 'T', false, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TnDn_Filter()
    begin
        Go('1u', 'T', false, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TnDn_GoToRecord()
    begin
        Go('1u', 'T', false, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TnDn_GoToKey()
    begin
        Go('1u', 'T', false, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TnDn_Value()
    begin
        Go('1u', 'T', false, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TnDn_New()
    begin
        Go('1u', 'T', false, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TnDn_Close()
    begin
        Go('1u', 'T', false, true, false, 'Close');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_1u_TSnn_First()
    begin
        Go('1u', 'T', true, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TSnn_Next()
    begin
        Go('1u', 'T', true, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TSnn_Previous()
    begin
        Go('1u', 'T', true, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TSnn_Last()
    begin
        Go('1u', 'T', true, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TSnn_Filter()
    begin
        Go('1u', 'T', true, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TSnn_GoToRecord()
    begin
        Go('1u', 'T', true, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TSnn_GoToKey()
    begin
        Go('1u', 'T', true, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TSnn_Value()
    begin
        Go('1u', 'T', true, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TSnn_New()
    begin
        Go('1u', 'T', true, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TSnn_Close()
    begin
        Go('1u', 'T', true, false, false, 'Close');
        Cell.Check('end1;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_1u_TSDn_First()
    begin
        Go('1u', 'T', true, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TSDn_Next()
    begin
        Go('1u', 'T', true, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TSDn_Previous()
    begin
        Go('1u', 'T', true, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TSDn_Last()
    begin
        Go('1u', 'T', true, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TSDn_Filter()
    begin
        Go('1u', 'T', true, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TSDn_GoToRecord()
    begin
        Go('1u', 'T', true, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TSDn_GoToKey()
    begin
        Go('1u', 'T', true, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TSDn_Value()
    begin
        Go('1u', 'T', true, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TSDn_New()
    begin
        Go('1u', 'T', true, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1u_TSDn_Close()
    begin
        Go('1u', 'T', true, true, false, 'Close');
        Cell.Check('end1;C2;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_1m_Nnnn_First()
    begin
        Go('1m', 'N', false, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_Nnnn_Next()
    begin
        Go('1m', 'N', false, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_Nnnn_Previous()
    begin
        Go('1m', 'N', false, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_Nnnn_Last()
    begin
        Go('1m', 'N', false, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_Nnnn_Filter()
    begin
        Go('1m', 'N', false, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_Nnnn_GoToRecord()
    begin
        Go('1m', 'N', false, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_Nnnn_GoToKey()
    begin
        Go('1m', 'N', false, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_Nnnn_Value()
    begin
        Go('1m', 'N', false, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_Nnnn_New()
    begin
        Go('1m', 'N', false, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_Nnnn_Close()
    begin
        Go('1m', 'N', false, false, false, 'Close');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;');
    end;

    [Test]
    procedure AF_C_1m_NnDn_First()
    begin
        Go('1m', 'N', false, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NnDn_Next()
    begin
        Go('1m', 'N', false, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NnDn_Previous()
    begin
        Go('1m', 'N', false, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NnDn_Last()
    begin
        Go('1m', 'N', false, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NnDn_Filter()
    begin
        Go('1m', 'N', false, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NnDn_GoToRecord()
    begin
        Go('1m', 'N', false, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NnDn_GoToKey()
    begin
        Go('1m', 'N', false, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NnDn_Value()
    begin
        Go('1m', 'N', false, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NnDn_New()
    begin
        Go('1m', 'N', false, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NnDn_Close()
    begin
        Go('1m', 'N', false, true, false, 'Close');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_1m_NSnn_First()
    begin
        Go('1m', 'N', true, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NSnn_Next()
    begin
        Go('1m', 'N', true, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NSnn_Previous()
    begin
        Go('1m', 'N', true, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NSnn_Last()
    begin
        Go('1m', 'N', true, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NSnn_Filter()
    begin
        Go('1m', 'N', true, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NSnn_GoToRecord()
    begin
        Go('1m', 'N', true, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NSnn_GoToKey()
    begin
        Go('1m', 'N', true, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NSnn_Value()
    begin
        Go('1m', 'N', true, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NSnn_New()
    begin
        Go('1m', 'N', true, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NSnn_Close()
    begin
        Go('1m', 'N', true, false, false, 'Close');
        Cell.Check('end1;R1;call;');
    end;

    [Test]
    procedure AF_C_1m_NSDn_First()
    begin
        Go('1m', 'N', true, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NSDn_Next()
    begin
        Go('1m', 'N', true, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NSDn_Previous()
    begin
        Go('1m', 'N', true, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NSDn_Last()
    begin
        Go('1m', 'N', true, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NSDn_Filter()
    begin
        Go('1m', 'N', true, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NSDn_GoToRecord()
    begin
        Go('1m', 'N', true, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NSDn_GoToKey()
    begin
        Go('1m', 'N', true, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NSDn_Value()
    begin
        Go('1m', 'N', true, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NSDn_New()
    begin
        Go('1m', 'N', true, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_NSDn_Close()
    begin
        Go('1m', 'N', true, true, false, 'Close');
        Cell.Check('end1;C4;R4;call;');
    end;

    [Test]
    procedure AF_C_1m_Fnnn_First()
    begin
        Go('1m', 'F', false, false, false, 'First');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;Yes;at1;');
    end;

    [Test]
    procedure AF_C_1m_Fnnn_Next()
    begin
        Go('1m', 'F', false, false, false, 'Next');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_1m_Fnnn_Previous()
    begin
        Go('1m', 'F', false, false, false, 'Previous');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;No;at1;');
    end;

    [Test]
    procedure AF_C_1m_Fnnn_Last()
    begin
        Go('1m', 'F', false, false, false, 'Last');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;C0;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_1m_Fnnn_Filter()
    begin
        Go('1m', 'F', false, false, false, 'Filter');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;R4;R4;C4;at4;');
    end;

    [Test]
    procedure AF_C_1m_Fnnn_GoToRecord()
    begin
        Go('1m', 'F', false, false, false, 'GoToRecord');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_1m_Fnnn_GoToKey()
    begin
        Go('1m', 'F', false, false, false, 'GoToKey');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_1m_Fnnn_Value()
    begin
        Go('1m', 'F', false, false, false, 'Value');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;at1;');
    end;

    [Test]
    procedure AF_C_1m_Fnnn_New()
    begin
        Go('1m', 'F', false, false, false, 'New');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;C0;at0;');
    end;

    [Test]
    procedure AF_C_1m_Fnnn_Close()
    begin
        Go('1m', 'F', false, false, false, 'Close');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;');
    end;

    [Test]
    procedure AF_C_1m_FnDn_First()
    begin
        Go('1m', 'F', false, true, false, 'First');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_C_1m_FnDn_Next()
    begin
        Go('1m', 'F', false, true, false, 'Next');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_1m_FnDn_Previous()
    begin
        Go('1m', 'F', false, true, false, 'Previous');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;No;at4;');
    end;

    [Test]
    procedure AF_C_1m_FnDn_Last()
    begin
        Go('1m', 'F', false, true, false, 'Last');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;C0;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_1m_FnDn_Filter()
    begin
        Go('1m', 'F', false, true, false, 'Filter');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;R4;R4;C4;at4;');
    end;

    [Test]
    procedure AF_C_1m_FnDn_GoToRecord()
    begin
        Go('1m', 'F', false, true, false, 'GoToRecord');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_C_1m_FnDn_GoToKey()
    begin
        Go('1m', 'F', false, true, false, 'GoToKey');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_C_1m_FnDn_Value()
    begin
        Go('1m', 'F', false, true, false, 'Value');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;at4;');
    end;

    [Test]
    procedure AF_C_1m_FnDn_New()
    begin
        Go('1m', 'F', false, true, false, 'New');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;C0;at0;');
    end;

    [Test]
    procedure AF_C_1m_FnDn_Close()
    begin
        Go('1m', 'F', false, true, false, 'Close');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_1m_FSnn_First()
    begin
        Go('1m', 'F', true, false, false, 'First');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;Yes;at1;');
    end;

    [Test]
    procedure AF_C_1m_FSnn_Next()
    begin
        Go('1m', 'F', true, false, false, 'Next');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_1m_FSnn_Previous()
    begin
        Go('1m', 'F', true, false, false, 'Previous');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;No;at1;');
    end;

    [Test]
    procedure AF_C_1m_FSnn_Last()
    begin
        Go('1m', 'F', true, false, false, 'Last');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;C0;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_1m_FSnn_Filter()
    begin
        Go('1m', 'F', true, false, false, 'Filter');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;R4;R4;C4;at4;');
    end;

    [Test]
    procedure AF_C_1m_FSnn_GoToRecord()
    begin
        Go('1m', 'F', true, false, false, 'GoToRecord');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_1m_FSnn_GoToKey()
    begin
        Go('1m', 'F', true, false, false, 'GoToKey');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_1m_FSnn_Value()
    begin
        Go('1m', 'F', true, false, false, 'Value');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;at1;');
    end;

    [Test]
    procedure AF_C_1m_FSnn_New()
    begin
        Go('1m', 'F', true, false, false, 'New');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;C0;at0;');
    end;

    [Test]
    procedure AF_C_1m_FSnn_Close()
    begin
        Go('1m', 'F', true, false, false, 'Close');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;');
    end;

    [Test]
    procedure AF_C_1m_FSDn_First()
    begin
        Go('1m', 'F', true, true, false, 'First');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_C_1m_FSDn_Next()
    begin
        Go('1m', 'F', true, true, false, 'Next');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_1m_FSDn_Previous()
    begin
        Go('1m', 'F', true, true, false, 'Previous');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;No;at4;');
    end;

    [Test]
    procedure AF_C_1m_FSDn_Last()
    begin
        Go('1m', 'F', true, true, false, 'Last');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;C0;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_1m_FSDn_Filter()
    begin
        Go('1m', 'F', true, true, false, 'Filter');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;R4;R4;C4;at4;');
    end;

    [Test]
    procedure AF_C_1m_FSDn_GoToRecord()
    begin
        Go('1m', 'F', true, true, false, 'GoToRecord');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_C_1m_FSDn_GoToKey()
    begin
        Go('1m', 'F', true, true, false, 'GoToKey');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_C_1m_FSDn_Value()
    begin
        Go('1m', 'F', true, true, false, 'Value');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;at4;');
    end;

    [Test]
    procedure AF_C_1m_FSDn_New()
    begin
        Go('1m', 'F', true, true, false, 'New');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;C0;at0;');
    end;

    [Test]
    procedure AF_C_1m_FSDn_Close()
    begin
        Go('1m', 'F', true, true, false, 'Close');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_1m_Tnnn_First()
    begin
        Go('1m', 'T', false, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_Tnnn_Next()
    begin
        Go('1m', 'T', false, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_Tnnn_Previous()
    begin
        Go('1m', 'T', false, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_Tnnn_Last()
    begin
        Go('1m', 'T', false, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_Tnnn_Filter()
    begin
        Go('1m', 'T', false, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_Tnnn_GoToRecord()
    begin
        Go('1m', 'T', false, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_Tnnn_GoToKey()
    begin
        Go('1m', 'T', false, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_Tnnn_Value()
    begin
        Go('1m', 'T', false, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_Tnnn_New()
    begin
        Go('1m', 'T', false, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_Tnnn_Close()
    begin
        Go('1m', 'T', false, false, false, 'Close');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;');
    end;

    [Test]
    procedure AF_C_1m_TnDn_First()
    begin
        Go('1m', 'T', false, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TnDn_Next()
    begin
        Go('1m', 'T', false, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TnDn_Previous()
    begin
        Go('1m', 'T', false, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TnDn_Last()
    begin
        Go('1m', 'T', false, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TnDn_Filter()
    begin
        Go('1m', 'T', false, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TnDn_GoToRecord()
    begin
        Go('1m', 'T', false, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TnDn_GoToKey()
    begin
        Go('1m', 'T', false, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TnDn_Value()
    begin
        Go('1m', 'T', false, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TnDn_New()
    begin
        Go('1m', 'T', false, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TnDn_Close()
    begin
        Go('1m', 'T', false, true, false, 'Close');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_1m_TSnn_First()
    begin
        Go('1m', 'T', true, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TSnn_Next()
    begin
        Go('1m', 'T', true, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TSnn_Previous()
    begin
        Go('1m', 'T', true, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TSnn_Last()
    begin
        Go('1m', 'T', true, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TSnn_Filter()
    begin
        Go('1m', 'T', true, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TSnn_GoToRecord()
    begin
        Go('1m', 'T', true, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TSnn_GoToKey()
    begin
        Go('1m', 'T', true, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TSnn_Value()
    begin
        Go('1m', 'T', true, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TSnn_New()
    begin
        Go('1m', 'T', true, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TSnn_Close()
    begin
        Go('1m', 'T', true, false, false, 'Close');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;');
    end;

    [Test]
    procedure AF_C_1m_TSDn_First()
    begin
        Go('1m', 'T', true, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TSDn_Next()
    begin
        Go('1m', 'T', true, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TSDn_Previous()
    begin
        Go('1m', 'T', true, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TSDn_Last()
    begin
        Go('1m', 'T', true, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TSDn_Filter()
    begin
        Go('1m', 'T', true, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TSDn_GoToRecord()
    begin
        Go('1m', 'T', true, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TSDn_GoToKey()
    begin
        Go('1m', 'T', true, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TSDn_Value()
    begin
        Go('1m', 'T', true, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TSDn_New()
    begin
        Go('1m', 'T', true, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_1m_TSDn_Close()
    begin
        Go('1m', 'T', true, true, false, 'Close');
        Cell.Check('end1;C4;R4;R4;R6;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_2m_Nnnn_First()
    begin
        Go('2m', 'N', false, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_Nnnn_Next()
    begin
        Go('2m', 'N', false, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_Nnnn_Previous()
    begin
        Go('2m', 'N', false, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_Nnnn_Last()
    begin
        Go('2m', 'N', false, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_Nnnn_Filter()
    begin
        Go('2m', 'N', false, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_Nnnn_GoToRecord()
    begin
        Go('2m', 'N', false, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_Nnnn_GoToKey()
    begin
        Go('2m', 'N', false, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_Nnnn_Value()
    begin
        Go('2m', 'N', false, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_Nnnn_New()
    begin
        Go('2m', 'N', false, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_Nnnn_Close()
    begin
        Go('2m', 'N', false, false, false, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_2m_NnnM_First()
    begin
        Go('2m', 'N', false, false, true, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NnnM_Next()
    begin
        Go('2m', 'N', false, false, true, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NnnM_Previous()
    begin
        Go('2m', 'N', false, false, true, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NnnM_Last()
    begin
        Go('2m', 'N', false, false, true, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NnnM_Filter()
    begin
        Go('2m', 'N', false, false, true, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NnnM_GoToRecord()
    begin
        Go('2m', 'N', false, false, true, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NnnM_GoToKey()
    begin
        Go('2m', 'N', false, false, true, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NnnM_Value()
    begin
        Go('2m', 'N', false, false, true, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NnnM_New()
    begin
        Go('2m', 'N', false, false, true, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NnnM_Close()
    begin
        Go('2m', 'N', false, false, true, 'Close');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_2m_NnDn_First()
    begin
        Go('2m', 'N', false, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NnDn_Next()
    begin
        Go('2m', 'N', false, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NnDn_Previous()
    begin
        Go('2m', 'N', false, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NnDn_Last()
    begin
        Go('2m', 'N', false, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NnDn_Filter()
    begin
        Go('2m', 'N', false, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NnDn_GoToRecord()
    begin
        Go('2m', 'N', false, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NnDn_GoToKey()
    begin
        Go('2m', 'N', false, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NnDn_Value()
    begin
        Go('2m', 'N', false, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NnDn_New()
    begin
        Go('2m', 'N', false, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NnDn_Close()
    begin
        Go('2m', 'N', false, true, false, 'Close');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_2m_NSnn_First()
    begin
        Go('2m', 'N', true, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSnn_Next()
    begin
        Go('2m', 'N', true, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSnn_Previous()
    begin
        Go('2m', 'N', true, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSnn_Last()
    begin
        Go('2m', 'N', true, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSnn_Filter()
    begin
        Go('2m', 'N', true, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSnn_GoToRecord()
    begin
        Go('2m', 'N', true, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSnn_GoToKey()
    begin
        Go('2m', 'N', true, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSnn_Value()
    begin
        Go('2m', 'N', true, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSnn_New()
    begin
        Go('2m', 'N', true, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSnn_Close()
    begin
        Go('2m', 'N', true, false, false, 'Close');
        Cell.Check('end2;R2;call;');
    end;

    [Test]
    procedure AF_C_2m_NSnM_First()
    begin
        Go('2m', 'N', true, false, true, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSnM_Next()
    begin
        Go('2m', 'N', true, false, true, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSnM_Previous()
    begin
        Go('2m', 'N', true, false, true, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSnM_Last()
    begin
        Go('2m', 'N', true, false, true, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSnM_Filter()
    begin
        Go('2m', 'N', true, false, true, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSnM_GoToRecord()
    begin
        Go('2m', 'N', true, false, true, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSnM_GoToKey()
    begin
        Go('2m', 'N', true, false, true, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSnM_Value()
    begin
        Go('2m', 'N', true, false, true, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSnM_New()
    begin
        Go('2m', 'N', true, false, true, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSnM_Close()
    begin
        Go('2m', 'N', true, false, true, 'Close');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSDn_First()
    begin
        Go('2m', 'N', true, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSDn_Next()
    begin
        Go('2m', 'N', true, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSDn_Previous()
    begin
        Go('2m', 'N', true, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSDn_Last()
    begin
        Go('2m', 'N', true, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSDn_Filter()
    begin
        Go('2m', 'N', true, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSDn_GoToRecord()
    begin
        Go('2m', 'N', true, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSDn_GoToKey()
    begin
        Go('2m', 'N', true, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSDn_Value()
    begin
        Go('2m', 'N', true, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSDn_New()
    begin
        Go('2m', 'N', true, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_NSDn_Close()
    begin
        Go('2m', 'N', true, true, false, 'Close');
        Cell.Check('end2;C4;R4;call;');
    end;

    [Test]
    procedure AF_C_2m_Fnnn_First()
    begin
        Go('2m', 'F', false, false, false, 'First');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;Yes;at2;');
    end;

    [Test]
    procedure AF_C_2m_Fnnn_Next()
    begin
        Go('2m', 'F', false, false, false, 'Next');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_2m_Fnnn_Previous()
    begin
        Go('2m', 'F', false, false, false, 'Previous');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;No;at2;');
    end;

    [Test]
    procedure AF_C_2m_Fnnn_Last()
    begin
        Go('2m', 'F', false, false, false, 'Last');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;C0;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_2m_Fnnn_Filter()
    begin
        Go('2m', 'F', false, false, false, 'Filter');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;R4;R4;C4;at4;');
    end;

    [Test]
    procedure AF_C_2m_Fnnn_GoToRecord()
    begin
        Go('2m', 'F', false, false, false, 'GoToRecord');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_2m_Fnnn_GoToKey()
    begin
        Go('2m', 'F', false, false, false, 'GoToKey');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_2m_Fnnn_Value()
    begin
        Go('2m', 'F', false, false, false, 'Value');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;at2;');
    end;

    [Test]
    procedure AF_C_2m_Fnnn_New()
    begin
        Go('2m', 'F', false, false, false, 'New');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;C0;at0;');
    end;

    [Test]
    procedure AF_C_2m_Fnnn_Close()
    begin
        Go('2m', 'F', false, false, false, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_2m_FnnM_First()
    begin
        Go('2m', 'F', false, false, true, 'First');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;R2;R2;C2;Yes;at2;');
    end;

    [Test]
    procedure AF_C_2m_FnnM_Next()
    begin
        Go('2m', 'F', false, false, true, 'Next');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_2m_FnnM_Previous()
    begin
        Go('2m', 'F', false, false, true, 'Previous');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;R2;R2;C2;Yes;at2;');
    end;

    [Test]
    procedure AF_C_2m_FnnM_Last()
    begin
        Go('2m', 'F', false, false, true, 'Last');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;C0;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_2m_FnnM_Filter()
    begin
        Go('2m', 'F', false, false, true, 'Filter');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;R4;R4;C4;at4;');
    end;

    [Test]
    procedure AF_C_2m_FnnM_GoToRecord()
    begin
        Go('2m', 'F', false, false, true, 'GoToRecord');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;R2;R2;C2;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_2m_FnnM_GoToKey()
    begin
        Go('2m', 'F', false, false, true, 'GoToKey');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;R2;R2;C2;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_2m_FnnM_Value()
    begin
        Go('2m', 'F', false, false, true, 'Value');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;at4;');
    end;

    [Test]
    procedure AF_C_2m_FnnM_New()
    begin
        Go('2m', 'F', false, false, true, 'New');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;C0;at0;');
    end;

    [Test]
    procedure AF_C_2m_FnnM_Close()
    begin
        Go('2m', 'F', false, false, true, 'Close');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_2m_FnDn_First()
    begin
        Go('2m', 'F', false, true, false, 'First');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_C_2m_FnDn_Next()
    begin
        Go('2m', 'F', false, true, false, 'Next');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_2m_FnDn_Previous()
    begin
        Go('2m', 'F', false, true, false, 'Previous');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;No;at4;');
    end;

    [Test]
    procedure AF_C_2m_FnDn_Last()
    begin
        Go('2m', 'F', false, true, false, 'Last');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;C0;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_2m_FnDn_Filter()
    begin
        Go('2m', 'F', false, true, false, 'Filter');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;R4;R4;C4;at4;');
    end;

    [Test]
    procedure AF_C_2m_FnDn_GoToRecord()
    begin
        Go('2m', 'F', false, true, false, 'GoToRecord');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_C_2m_FnDn_GoToKey()
    begin
        Go('2m', 'F', false, true, false, 'GoToKey');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_C_2m_FnDn_Value()
    begin
        Go('2m', 'F', false, true, false, 'Value');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;at4;');
    end;

    [Test]
    procedure AF_C_2m_FnDn_New()
    begin
        Go('2m', 'F', false, true, false, 'New');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;C0;at0;');
    end;

    [Test]
    procedure AF_C_2m_FnDn_Close()
    begin
        Go('2m', 'F', false, true, false, 'Close');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_2m_FSnn_First()
    begin
        Go('2m', 'F', true, false, false, 'First');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;Yes;at2;');
    end;

    [Test]
    procedure AF_C_2m_FSnn_Next()
    begin
        Go('2m', 'F', true, false, false, 'Next');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_2m_FSnn_Previous()
    begin
        Go('2m', 'F', true, false, false, 'Previous');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;No;at2;');
    end;

    [Test]
    procedure AF_C_2m_FSnn_Last()
    begin
        Go('2m', 'F', true, false, false, 'Last');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;C0;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_2m_FSnn_Filter()
    begin
        Go('2m', 'F', true, false, false, 'Filter');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;R4;R4;C4;at4;');
    end;

    [Test]
    procedure AF_C_2m_FSnn_GoToRecord()
    begin
        Go('2m', 'F', true, false, false, 'GoToRecord');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_2m_FSnn_GoToKey()
    begin
        Go('2m', 'F', true, false, false, 'GoToKey');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_2m_FSnn_Value()
    begin
        Go('2m', 'F', true, false, false, 'Value');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;at2;');
    end;

    [Test]
    procedure AF_C_2m_FSnn_New()
    begin
        Go('2m', 'F', true, false, false, 'New');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;C0;at0;');
    end;

    [Test]
    procedure AF_C_2m_FSnn_Close()
    begin
        Go('2m', 'F', true, false, false, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_2m_FSnM_First()
    begin
        Go('2m', 'F', true, false, true, 'First');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;R2;R2;C2;Yes;at2;');
    end;

    [Test]
    procedure AF_C_2m_FSnM_Next()
    begin
        Go('2m', 'F', true, false, true, 'Next');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_2m_FSnM_Previous()
    begin
        Go('2m', 'F', true, false, true, 'Previous');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;R2;R2;C2;Yes;at2;');
    end;

    [Test]
    procedure AF_C_2m_FSnM_Last()
    begin
        Go('2m', 'F', true, false, true, 'Last');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;C0;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_2m_FSnM_Filter()
    begin
        Go('2m', 'F', true, false, true, 'Filter');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;R4;R4;C4;at4;');
    end;

    [Test]
    procedure AF_C_2m_FSnM_GoToRecord()
    begin
        Go('2m', 'F', true, false, true, 'GoToRecord');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;R2;R2;C2;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_2m_FSnM_GoToKey()
    begin
        Go('2m', 'F', true, false, true, 'GoToKey');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;R2;R2;C2;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_2m_FSnM_Value()
    begin
        Go('2m', 'F', true, false, true, 'Value');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;at4;');
    end;

    [Test]
    procedure AF_C_2m_FSnM_New()
    begin
        Go('2m', 'F', true, false, true, 'New');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;C0;at0;');
    end;

    [Test]
    procedure AF_C_2m_FSnM_Close()
    begin
        Go('2m', 'F', true, false, true, 'Close');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_2m_FSDn_First()
    begin
        Go('2m', 'F', true, true, false, 'First');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_C_2m_FSDn_Next()
    begin
        Go('2m', 'F', true, true, false, 'Next');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_2m_FSDn_Previous()
    begin
        Go('2m', 'F', true, true, false, 'Previous');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;No;at4;');
    end;

    [Test]
    procedure AF_C_2m_FSDn_Last()
    begin
        Go('2m', 'F', true, true, false, 'Last');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;C0;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_2m_FSDn_Filter()
    begin
        Go('2m', 'F', true, true, false, 'Filter');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;R4;R4;C4;at4;');
    end;

    [Test]
    procedure AF_C_2m_FSDn_GoToRecord()
    begin
        Go('2m', 'F', true, true, false, 'GoToRecord');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_C_2m_FSDn_GoToKey()
    begin
        Go('2m', 'F', true, true, false, 'GoToKey');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;Yes;at4;');
    end;

    [Test]
    procedure AF_C_2m_FSDn_Value()
    begin
        Go('2m', 'F', true, true, false, 'Value');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;at4;');
    end;

    [Test]
    procedure AF_C_2m_FSDn_New()
    begin
        Go('2m', 'F', true, true, false, 'New');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;C0;at0;');
    end;

    [Test]
    procedure AF_C_2m_FSDn_Close()
    begin
        Go('2m', 'F', true, true, false, 'Close');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_2m_Tnnn_First()
    begin
        Go('2m', 'T', false, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_Tnnn_Next()
    begin
        Go('2m', 'T', false, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_Tnnn_Previous()
    begin
        Go('2m', 'T', false, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_Tnnn_Last()
    begin
        Go('2m', 'T', false, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_Tnnn_Filter()
    begin
        Go('2m', 'T', false, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_Tnnn_GoToRecord()
    begin
        Go('2m', 'T', false, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_Tnnn_GoToKey()
    begin
        Go('2m', 'T', false, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_Tnnn_Value()
    begin
        Go('2m', 'T', false, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_Tnnn_New()
    begin
        Go('2m', 'T', false, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_Tnnn_Close()
    begin
        Go('2m', 'T', false, false, false, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_2m_TnnM_First()
    begin
        Go('2m', 'T', false, false, true, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TnnM_Next()
    begin
        Go('2m', 'T', false, false, true, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TnnM_Previous()
    begin
        Go('2m', 'T', false, false, true, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TnnM_Last()
    begin
        Go('2m', 'T', false, false, true, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TnnM_Filter()
    begin
        Go('2m', 'T', false, false, true, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TnnM_GoToRecord()
    begin
        Go('2m', 'T', false, false, true, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TnnM_GoToKey()
    begin
        Go('2m', 'T', false, false, true, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TnnM_Value()
    begin
        Go('2m', 'T', false, false, true, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TnnM_New()
    begin
        Go('2m', 'T', false, false, true, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TnnM_Close()
    begin
        Go('2m', 'T', false, false, true, 'Close');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_2m_TnDn_First()
    begin
        Go('2m', 'T', false, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TnDn_Next()
    begin
        Go('2m', 'T', false, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TnDn_Previous()
    begin
        Go('2m', 'T', false, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TnDn_Last()
    begin
        Go('2m', 'T', false, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TnDn_Filter()
    begin
        Go('2m', 'T', false, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TnDn_GoToRecord()
    begin
        Go('2m', 'T', false, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TnDn_GoToKey()
    begin
        Go('2m', 'T', false, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TnDn_Value()
    begin
        Go('2m', 'T', false, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TnDn_New()
    begin
        Go('2m', 'T', false, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TnDn_Close()
    begin
        Go('2m', 'T', false, true, false, 'Close');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_2m_TSnn_First()
    begin
        Go('2m', 'T', true, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSnn_Next()
    begin
        Go('2m', 'T', true, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSnn_Previous()
    begin
        Go('2m', 'T', true, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSnn_Last()
    begin
        Go('2m', 'T', true, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSnn_Filter()
    begin
        Go('2m', 'T', true, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSnn_GoToRecord()
    begin
        Go('2m', 'T', true, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSnn_GoToKey()
    begin
        Go('2m', 'T', true, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSnn_Value()
    begin
        Go('2m', 'T', true, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSnn_New()
    begin
        Go('2m', 'T', true, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSnn_Close()
    begin
        Go('2m', 'T', true, false, false, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_2m_TSnM_First()
    begin
        Go('2m', 'T', true, false, true, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSnM_Next()
    begin
        Go('2m', 'T', true, false, true, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSnM_Previous()
    begin
        Go('2m', 'T', true, false, true, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSnM_Last()
    begin
        Go('2m', 'T', true, false, true, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSnM_Filter()
    begin
        Go('2m', 'T', true, false, true, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSnM_GoToRecord()
    begin
        Go('2m', 'T', true, false, true, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSnM_GoToKey()
    begin
        Go('2m', 'T', true, false, true, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSnM_Value()
    begin
        Go('2m', 'T', true, false, true, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSnM_New()
    begin
        Go('2m', 'T', true, false, true, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSnM_Close()
    begin
        Go('2m', 'T', true, false, true, 'Close');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_2m_TSDn_First()
    begin
        Go('2m', 'T', true, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSDn_Next()
    begin
        Go('2m', 'T', true, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSDn_Previous()
    begin
        Go('2m', 'T', true, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSDn_Last()
    begin
        Go('2m', 'T', true, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSDn_Filter()
    begin
        Go('2m', 'T', true, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSDn_GoToRecord()
    begin
        Go('2m', 'T', true, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSDn_GoToKey()
    begin
        Go('2m', 'T', true, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSDn_Value()
    begin
        Go('2m', 'T', true, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSDn_New()
    begin
        Go('2m', 'T', true, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_2m_TSDn_Close()
    begin
        Go('2m', 'T', true, true, false, 'Close');
        Cell.Check('end2;C4;R4;R4;R6;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_3u_Nnnn_First()
    begin
        Go('3u', 'N', false, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Nnnn_Next()
    begin
        Go('3u', 'N', false, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Nnnn_Previous()
    begin
        Go('3u', 'N', false, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Nnnn_Last()
    begin
        Go('3u', 'N', false, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Nnnn_Filter()
    begin
        Go('3u', 'N', false, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Nnnn_GoToRecord()
    begin
        Go('3u', 'N', false, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Nnnn_GoToKey()
    begin
        Go('3u', 'N', false, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Nnnn_Value()
    begin
        Go('3u', 'N', false, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Nnnn_New()
    begin
        Go('3u', 'N', false, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Nnnn_Close()
    begin
        Go('3u', 'N', false, false, false, 'Close');
        Cell.Check('end3;R4;R4;R6;R4;R2;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_3u_NnDn_First()
    begin
        Go('3u', 'N', false, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NnDn_Next()
    begin
        Go('3u', 'N', false, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NnDn_Previous()
    begin
        Go('3u', 'N', false, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NnDn_Last()
    begin
        Go('3u', 'N', false, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NnDn_Filter()
    begin
        Go('3u', 'N', false, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NnDn_GoToRecord()
    begin
        Go('3u', 'N', false, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NnDn_GoToKey()
    begin
        Go('3u', 'N', false, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NnDn_Value()
    begin
        Go('3u', 'N', false, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NnDn_New()
    begin
        Go('3u', 'N', false, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NnDn_Close()
    begin
        Go('3u', 'N', false, true, false, 'Close');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_3u_NSnn_First()
    begin
        Go('3u', 'N', true, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NSnn_Next()
    begin
        Go('3u', 'N', true, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NSnn_Previous()
    begin
        Go('3u', 'N', true, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NSnn_Last()
    begin
        Go('3u', 'N', true, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NSnn_Filter()
    begin
        Go('3u', 'N', true, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NSnn_GoToRecord()
    begin
        Go('3u', 'N', true, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NSnn_GoToKey()
    begin
        Go('3u', 'N', true, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NSnn_Value()
    begin
        Go('3u', 'N', true, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NSnn_New()
    begin
        Go('3u', 'N', true, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NSnn_Close()
    begin
        Go('3u', 'N', true, false, false, 'Close');
        Cell.Check('end3;R3;call;');
    end;

    [Test]
    procedure AF_C_3u_NSDn_First()
    begin
        Go('3u', 'N', true, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NSDn_Next()
    begin
        Go('3u', 'N', true, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NSDn_Previous()
    begin
        Go('3u', 'N', true, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NSDn_Last()
    begin
        Go('3u', 'N', true, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NSDn_Filter()
    begin
        Go('3u', 'N', true, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NSDn_GoToRecord()
    begin
        Go('3u', 'N', true, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NSDn_GoToKey()
    begin
        Go('3u', 'N', true, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NSDn_Value()
    begin
        Go('3u', 'N', true, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NSDn_New()
    begin
        Go('3u', 'N', true, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_NSDn_Close()
    begin
        Go('3u', 'N', true, true, false, 'Close');
        Cell.Check('end3;C4;R4;call;');
    end;

    [Test]
    procedure AF_C_3u_Fnnn_First()
    begin
        Go('3u', 'F', false, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Fnnn_Next()
    begin
        Go('3u', 'F', false, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Fnnn_Previous()
    begin
        Go('3u', 'F', false, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Fnnn_Last()
    begin
        Go('3u', 'F', false, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Fnnn_Filter()
    begin
        Go('3u', 'F', false, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Fnnn_GoToRecord()
    begin
        Go('3u', 'F', false, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Fnnn_GoToKey()
    begin
        Go('3u', 'F', false, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Fnnn_Value()
    begin
        Go('3u', 'F', false, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Fnnn_New()
    begin
        Go('3u', 'F', false, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Fnnn_Close()
    begin
        Go('3u', 'F', false, false, false, 'Close');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_FnDn_First()
    begin
        Go('3u', 'F', false, true, false, 'First');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;R2;R2;C2;Yes;at2;');
    end;

    [Test]
    procedure AF_C_3u_FnDn_Next()
    begin
        Go('3u', 'F', false, true, false, 'Next');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_3u_FnDn_Previous()
    begin
        Go('3u', 'F', false, true, false, 'Previous');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;R2;R2;C2;Yes;at2;');
    end;

    [Test]
    procedure AF_C_3u_FnDn_Last()
    begin
        Go('3u', 'F', false, true, false, 'Last');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;C0;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_3u_FnDn_Filter()
    begin
        Go('3u', 'F', false, true, false, 'Filter');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;R4;R4;C4;at4;');
    end;

    [Test]
    procedure AF_C_3u_FnDn_GoToRecord()
    begin
        Go('3u', 'F', false, true, false, 'GoToRecord');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;R2;R2;C2;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_3u_FnDn_GoToKey()
    begin
        Go('3u', 'F', false, true, false, 'GoToKey');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;R2;R2;C2;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_3u_FnDn_Value()
    begin
        Go('3u', 'F', false, true, false, 'Value');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;at4;');
    end;

    [Test]
    procedure AF_C_3u_FnDn_New()
    begin
        Go('3u', 'F', false, true, false, 'New');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;C0;at0;');
    end;

    [Test]
    procedure AF_C_3u_FnDn_Close()
    begin
        Go('3u', 'F', false, true, false, 'Close');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_3u_FSnn_First()
    begin
        Go('3u', 'F', true, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_FSnn_Next()
    begin
        Go('3u', 'F', true, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_FSnn_Previous()
    begin
        Go('3u', 'F', true, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_FSnn_Last()
    begin
        Go('3u', 'F', true, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_FSnn_Filter()
    begin
        Go('3u', 'F', true, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_FSnn_GoToRecord()
    begin
        Go('3u', 'F', true, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_FSnn_GoToKey()
    begin
        Go('3u', 'F', true, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_FSnn_Value()
    begin
        Go('3u', 'F', true, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_FSnn_New()
    begin
        Go('3u', 'F', true, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_FSnn_Close()
    begin
        Go('3u', 'F', true, false, false, 'Close');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_FSDn_First()
    begin
        Go('3u', 'F', true, true, false, 'First');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;R2;R2;C2;Yes;at2;');
    end;

    [Test]
    procedure AF_C_3u_FSDn_Next()
    begin
        Go('3u', 'F', true, true, false, 'Next');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_3u_FSDn_Previous()
    begin
        Go('3u', 'F', true, true, false, 'Previous');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;R2;R2;C2;Yes;at2;');
    end;

    [Test]
    procedure AF_C_3u_FSDn_Last()
    begin
        Go('3u', 'F', true, true, false, 'Last');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;C0;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_3u_FSDn_Filter()
    begin
        Go('3u', 'F', true, true, false, 'Filter');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;R4;R4;C4;at4;');
    end;

    [Test]
    procedure AF_C_3u_FSDn_GoToRecord()
    begin
        Go('3u', 'F', true, true, false, 'GoToRecord');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;R2;R2;C2;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_3u_FSDn_GoToKey()
    begin
        Go('3u', 'F', true, true, false, 'GoToKey');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;R2;R2;C2;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_3u_FSDn_Value()
    begin
        Go('3u', 'F', true, true, false, 'Value');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;at4;');
    end;

    [Test]
    procedure AF_C_3u_FSDn_New()
    begin
        Go('3u', 'F', true, true, false, 'New');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;C0;at0;');
    end;

    [Test]
    procedure AF_C_3u_FSDn_Close()
    begin
        Go('3u', 'F', true, true, false, 'Close');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_3u_Tnnn_First()
    begin
        Go('3u', 'T', false, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Tnnn_Next()
    begin
        Go('3u', 'T', false, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Tnnn_Previous()
    begin
        Go('3u', 'T', false, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Tnnn_Last()
    begin
        Go('3u', 'T', false, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Tnnn_Filter()
    begin
        Go('3u', 'T', false, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Tnnn_GoToRecord()
    begin
        Go('3u', 'T', false, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Tnnn_GoToKey()
    begin
        Go('3u', 'T', false, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Tnnn_Value()
    begin
        Go('3u', 'T', false, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Tnnn_New()
    begin
        Go('3u', 'T', false, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_Tnnn_Close()
    begin
        Go('3u', 'T', false, false, false, 'Close');
        Cell.Check('end3;R4;R4;R6;R4;R2;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_3u_TnDn_First()
    begin
        Go('3u', 'T', false, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TnDn_Next()
    begin
        Go('3u', 'T', false, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TnDn_Previous()
    begin
        Go('3u', 'T', false, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TnDn_Last()
    begin
        Go('3u', 'T', false, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TnDn_Filter()
    begin
        Go('3u', 'T', false, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TnDn_GoToRecord()
    begin
        Go('3u', 'T', false, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TnDn_GoToKey()
    begin
        Go('3u', 'T', false, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TnDn_Value()
    begin
        Go('3u', 'T', false, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TnDn_New()
    begin
        Go('3u', 'T', false, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TnDn_Close()
    begin
        Go('3u', 'T', false, true, false, 'Close');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_3u_TSnn_First()
    begin
        Go('3u', 'T', true, false, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TSnn_Next()
    begin
        Go('3u', 'T', true, false, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TSnn_Previous()
    begin
        Go('3u', 'T', true, false, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TSnn_Last()
    begin
        Go('3u', 'T', true, false, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TSnn_Filter()
    begin
        Go('3u', 'T', true, false, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TSnn_GoToRecord()
    begin
        Go('3u', 'T', true, false, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TSnn_GoToKey()
    begin
        Go('3u', 'T', true, false, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TSnn_Value()
    begin
        Go('3u', 'T', true, false, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TSnn_New()
    begin
        Go('3u', 'T', true, false, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TSnn_Close()
    begin
        Go('3u', 'T', true, false, false, 'Close');
        Cell.Check('end3;R4;R4;R6;R4;R2;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_3u_TSDn_First()
    begin
        Go('3u', 'T', true, true, false, 'First');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TSDn_Next()
    begin
        Go('3u', 'T', true, true, false, 'Next');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TSDn_Previous()
    begin
        Go('3u', 'T', true, true, false, 'Previous');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TSDn_Last()
    begin
        Go('3u', 'T', true, true, false, 'Last');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TSDn_Filter()
    begin
        Go('3u', 'T', true, true, false, 'Filter');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TSDn_GoToRecord()
    begin
        Go('3u', 'T', true, true, false, 'GoToRecord');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TSDn_GoToKey()
    begin
        Go('3u', 'T', true, true, false, 'GoToKey');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TSDn_Value()
    begin
        Go('3u', 'T', true, true, false, 'Value');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TSDn_New()
    begin
        Go('3u', 'T', true, true, false, 'New');
        Cell.Check('?');
    end;

    [Test]
    procedure AF_C_3u_TSDn_Close()
    begin
        Go('3u', 'T', true, true, false, 'Close');
        Cell.Check('end3;C4;R4;R4;R6;R4;R2;R4;R4;C4;call;');
    end;

    local procedure Go(Pos: Text; Upd: Text; Save: Boolean; Delete: Boolean; Move: Boolean; Call: Text)
    var
        Row: Record "MA Row";
        P: TestPage "MA Get Curr";
        i: Integer;
    begin
        Cell.Start(Pos, Upd, Save, Delete, Move);
        P.OpenEdit();
        P.First();
        for i := 2 to RowOf(Pos) do
            P.Next();
        P.ShowMarked.Invoke();
        Cell.Log('call');
        case Call of
            'First':
                Cell.Log(Format(P.First()));
            'Next':
                Cell.Log(Format(P.Next()));
            'Previous':
                Cell.Log(Format(P.Previous()));
            'Last':
                Cell.Log(Format(P.Last()));
            'Filter':
                P.Filter.SetFilter("No.", '4');
            'GoToRecord':
                begin
                    Row.Get(4);
                    Cell.Log(Format(P.GoToRecord(Row)));
                end;
            'GoToKey':
                Cell.Log(Format(P.GoToKey(4)));
            'New':
                P.New();
            'Close':
                begin
                    P.Close();
                    exit;
                end;
        end;
        Cell.Log('at' + P."No.".Value());
    end;

    local procedure RowOf(Pos: Text) RowNo: Integer
    begin
        Evaluate(RowNo, CopyStr(Pos, 1, 1));
    end;

    var
        Cell: Codeunit "MA Cell";
}
