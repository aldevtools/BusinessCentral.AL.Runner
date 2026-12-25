// A stored list of 6 rows whose action turns MarkedOnly on. Every call after it, for each cell of: OnAfterGetRecord alone (G) or
// with OnAfterGetCurrRecord (C); the list on its first row (1u not marked, 1m marked) or a later one (2m, 3u); no Update (N),
// Update(false) (F), Update(true) (T); SaveRecord before it (S); the row deleted (D); Rec moved to row 4 before the save (M).
// The RF_ tests: OnAfterGetRecord unmarks row 2 or filters it out while the refresh runs, or the action takes a filter off so that
// the marked rows fill a load. BC 28.5 gave their logs too, but not that of the two Range_21 tests: BC reads rows 21 and 22 once more
// there, and the list keeps main's refresh.
// RF_C_Unmark_1 and RF_C_Filter_1 expect main's log: BC runs OnAfterGetCurrRecord twice on a blank Rec there (`R2;C0;C0`), which
// waits for al-runner issue 11929.
// The RL_ tests: the row that is unmarked is not the row the list started on, or the action moved Rec or changed the row. BC did
// not measure them: they expect main's log, and main refuses RL_G_Unmark_FirstRow.
// Main answers every other cell here. The expected log is BC's where BC 28.5 measured the cell (83 cells, corpus pull request
// 2675), else main's.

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
    begin
        Pos := NewPos;
        UpdText := NewUpd;
        SaveFlag := NewSave;
        DeleteFlag := NewDelete;
        MoveFlag := NewMove;
        InsertRows(6);
    end;

    procedure StartRefresh(NewShape: Text; RowCount: Integer; NewMarks: Integer)
    begin
        StartLeft(NewShape, RowCount, NewMarks, 2, '');
    end;

    procedure StartLeft(NewShape: Text; RowCount: Integer; NewMarks: Integer; NewRow: Integer; NewEdit: Text)
    begin
        Shape := NewShape;
        Marks := NewMarks;
        RowNo := NewRow;
        Edit := NewEdit;
        InsertRows(RowCount);
    end;

    local procedure InsertRows(RowCount: Integer)
    var
        Row: Record "MA Row";
        i: Integer;
    begin
        LogText := '';
        Row.DeleteAll();
        for i := 1 to RowCount do begin
            Row."No." := i;
            Row.Descr := 'r' + Format(i);
            Row.Insert();
        end;
    end;

    procedure OpenRefresh(var Rec: Record "MA Row")
    var
        i: Integer;
    begin
        for i := 1 to Marks do begin
            if Shape = 'Range' then
                Rec.Get(i + 1)
            else
                Rec.Get(RowNo * i);
            Rec.Mark(true);
        end;
        if Shape = 'Range' then
            Rec.SetRange("No.", 1, 5);
        Rec.FindFirst();
    end;

    procedure ShowMarked(var Rec: Record "MA Row")
    begin
        LogText := '';
        if Shape = 'Range' then
            Rec.SetRange("No.");
        Rec.MarkedOnly(true);
        case Edit of
            'Move':
                Rec.Get(RowNo);
            'Change':
                Rec.Descr := 'x';
        end;
    end;

    procedure DropRow(var Rec: Record "MA Row")
    begin
        if Rec."No." = RowNo then
            case Shape of
                'Unmark':
                    Rec.Mark(false);
                'Filter':
                    Rec.SetFilter("No.", '<>2');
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
        Shape: Text;
        Edit: Text;
        RowNo: Integer;
        Marks: Integer;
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
    procedure AF_G_1u_NnDn_Close()
    begin
        Go('1u', 'N', false, true, false, 'Close');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;');
    end;

    [Test]
    procedure AF_G_1u_NSDn_Close()
    begin
        Go('1u', 'N', true, true, false, 'Close');
        Cell.Check('end1;R2;call;');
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
    procedure AF_G_1u_TnDn_Close()
    begin
        Go('1u', 'T', false, true, false, 'Close');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;');
    end;

    [Test]
    procedure AF_G_1u_TSDn_Close()
    begin
        Go('1u', 'T', true, true, false, 'Close');
        Cell.Check('end1;R2;R2;R4;R6;R2;call;');
    end;

    [Test]
    procedure AF_G_1m_Nnnn_Close()
    begin
        Go('1m', 'N', false, false, false, 'Close');
        Cell.Check('end1;R1;R1;R4;R6;R1;call;');
    end;

    [Test]
    procedure AF_G_1m_NnDn_Close()
    begin
        Go('1m', 'N', false, true, false, 'Close');
        Cell.Check('end1;R4;R4;R6;R4;call;');
    end;

    [Test]
    procedure AF_G_1m_NSnn_Close()
    begin
        Go('1m', 'N', true, false, false, 'Close');
        Cell.Check('end1;R1;call;');
    end;

    [Test]
    procedure AF_G_1m_NSDn_Close()
    begin
        Go('1m', 'N', true, true, false, 'Close');
        Cell.Check('end1;R4;call;R2;');
    end;

    [Test]
    procedure AF_G_1m_Fnnn_Close()
    begin
        Go('1m', 'F', false, false, false, 'Close');
        Cell.Check('end1;R1;R1;R4;R6;R1;call;');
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
    procedure AF_G_1m_Tnnn_Close()
    begin
        Go('1m', 'T', false, false, false, 'Close');
        Cell.Check('end1;R1;R1;R4;R6;R1;call;');
    end;

    [Test]
    procedure AF_G_1m_TnDn_Close()
    begin
        Go('1m', 'T', false, true, false, 'Close');
        Cell.Check('end1;R4;R4;R6;R4;call;');
    end;

    [Test]
    procedure AF_G_1m_TSnn_Close()
    begin
        Go('1m', 'T', true, false, false, 'Close');
        Cell.Check('end1;R1;R1;R4;R6;R1;call;');
    end;

    [Test]
    procedure AF_G_1m_TSDn_Close()
    begin
        Go('1m', 'T', true, true, false, 'Close');
        Cell.Check('end1;R4;R4;R6;R4;call;');
    end;

    [Test]
    procedure AF_G_2m_Nnnn_Close()
    begin
        Go('2m', 'N', false, false, false, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;');
    end;

    [Test]
    procedure AF_G_2m_NnnM_Close()
    begin
        Go('2m', 'N', false, false, true, 'Close');
        Cell.Check('end4;R4;R4;R6;R4;R2;call;R4;');
    end;

    [Test]
    procedure AF_G_2m_NnDn_Close()
    begin
        Go('2m', 'N', false, true, false, 'Close');
        Cell.Check('end2;R4;R4;R6;R4;call;');
    end;

    [Test]
    procedure AF_G_2m_NSnn_Close()
    begin
        Go('2m', 'N', true, false, false, 'Close');
        Cell.Check('end2;R2;call;');
    end;

    [Test]
    procedure AF_G_2m_NSnM_Close()
    begin
        Go('2m', 'N', true, false, true, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;');
    end;

    [Test]
    procedure AF_G_2m_NSDn_Close()
    begin
        Go('2m', 'N', true, true, false, 'Close');
        Cell.Check('end2;R4;call;R1;');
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
        Cell.Check('end2;R2;R2;R4;R6;R2;call;Yes;at2;');
    end;

    [Test]
    procedure AF_G_2m_FSnM_Next()
    begin
        Go('2m', 'F', true, false, true, 'Next');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;Yes;at4;R4;');
    end;

    [Test]
    procedure AF_G_2m_FSnM_Previous()
    begin
        Go('2m', 'F', true, false, true, 'Previous');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;No;at2;');
    end;

    [Test]
    procedure AF_G_2m_FSnM_Last()
    begin
        Go('2m', 'F', true, false, true, 'Last');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;Yes;at6;R6;');
    end;

    [Test]
    procedure AF_G_2m_FSnM_Filter()
    begin
        Go('2m', 'F', true, false, true, 'Filter');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;R4;at4;');
    end;

    [Test]
    procedure AF_G_2m_FSnM_GoToRecord()
    begin
        Go('2m', 'F', true, false, true, 'GoToRecord');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;Yes;at4;R4;');
    end;

    [Test]
    procedure AF_G_2m_FSnM_GoToKey()
    begin
        Go('2m', 'F', true, false, true, 'GoToKey');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;Yes;at4;R4;');
    end;

    [Test]
    procedure AF_G_2m_FSnM_Value()
    begin
        Go('2m', 'F', true, false, true, 'Value');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;at2;');
    end;

    [Test]
    procedure AF_G_2m_FSnM_New()
    begin
        Go('2m', 'F', true, false, true, 'New');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;at0;');
    end;

    [Test]
    procedure AF_G_2m_FSnM_Close()
    begin
        Go('2m', 'F', true, false, true, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;');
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
    procedure AF_G_2m_Tnnn_Close()
    begin
        Go('2m', 'T', false, false, false, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;');
    end;

    [Test]
    procedure AF_G_2m_TnnM_Close()
    begin
        Go('2m', 'T', false, false, true, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;');
    end;

    [Test]
    procedure AF_G_2m_TnDn_Close()
    begin
        Go('2m', 'T', false, true, false, 'Close');
        Cell.Check('end2;R4;R4;R6;R4;call;');
    end;

    [Test]
    procedure AF_G_2m_TSnn_Close()
    begin
        Go('2m', 'T', true, false, false, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;');
    end;

    [Test]
    procedure AF_G_2m_TSnM_Close()
    begin
        Go('2m', 'T', true, false, true, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;call;');
    end;

    [Test]
    procedure AF_G_2m_TSDn_Close()
    begin
        Go('2m', 'T', true, true, false, 'Close');
        Cell.Check('end2;R4;R4;R6;R4;call;');
    end;

    [Test]
    procedure AF_G_3u_Nnnn_Close()
    begin
        Go('3u', 'N', false, false, false, 'Close');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;R4;');
    end;

    [Test]
    procedure AF_G_3u_NnDn_Close()
    begin
        Go('3u', 'N', false, true, false, 'Close');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;R4;');
    end;

    [Test]
    procedure AF_G_3u_NSnn_Close()
    begin
        Go('3u', 'N', true, false, false, 'Close');
        Cell.Check('end3;R3;call;');
    end;

    [Test]
    procedure AF_G_3u_NSDn_Close()
    begin
        Go('3u', 'N', true, true, false, 'Close');
        Cell.Check('end3;R4;call;R2;');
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
    procedure AF_G_3u_Tnnn_Close()
    begin
        Go('3u', 'T', false, false, false, 'Close');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;R4;');
    end;

    [Test]
    procedure AF_G_3u_TnDn_Close()
    begin
        Go('3u', 'T', false, true, false, 'Close');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;R4;');
    end;

    [Test]
    procedure AF_G_3u_TSnn_Close()
    begin
        Go('3u', 'T', true, false, false, 'Close');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;R4;');
    end;

    [Test]
    procedure AF_G_3u_TSDn_Close()
    begin
        Go('3u', 'T', true, true, false, 'Close');
        Cell.Check('end3;R4;R4;R6;R4;R2;call;R4;');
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
    procedure AF_C_1u_Nnnn_Close()
    begin
        Go('1u', 'N', false, false, false, 'Close');
        Cell.Check('end1;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_1u_NnDn_Close()
    begin
        Go('1u', 'N', false, true, false, 'Close');
        Cell.Check('end1;R2;R2;C2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_1u_NSnn_Close()
    begin
        Go('1u', 'N', true, false, false, 'Close');
        Cell.Check('end1;R1;call;');
    end;

    [Test]
    procedure AF_C_1u_NSDn_Close()
    begin
        Go('1u', 'N', true, true, false, 'Close');
        Cell.Check('end1;R2;R2;C2;call;');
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
    procedure AF_C_1u_Tnnn_Close()
    begin
        Go('1u', 'T', false, false, false, 'Close');
        Cell.Check('end1;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_1u_TnDn_Close()
    begin
        Go('1u', 'T', false, true, false, 'Close');
        Cell.Check('end1;R2;R2;C2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_1u_TSnn_Close()
    begin
        Go('1u', 'T', true, false, false, 'Close');
        Cell.Check('end1;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_1u_TSDn_Close()
    begin
        Go('1u', 'T', true, true, false, 'Close');
        Cell.Check('end1;R2;R2;C2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_1m_Nnnn_Close()
    begin
        Go('1m', 'N', false, false, false, 'Close');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;');
    end;

    [Test]
    procedure AF_C_1m_NnDn_Close()
    begin
        Go('1m', 'N', false, true, false, 'Close');
        Cell.Check('end1;R4;R2;R3;R4;R4;C4;R4;R6;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_1m_NSnn_Close()
    begin
        Go('1m', 'N', true, false, false, 'Close');
        Cell.Check('end1;R1;call;');
    end;

    [Test]
    procedure AF_C_1m_NSDn_Close()
    begin
        Go('1m', 'N', true, true, false, 'Close');
        Cell.Check('end1;R4;R2;R3;R4;R4;C4;call;');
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
    procedure AF_C_1m_Tnnn_Close()
    begin
        Go('1m', 'T', false, false, false, 'Close');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;');
    end;

    [Test]
    procedure AF_C_1m_TnDn_Close()
    begin
        Go('1m', 'T', false, true, false, 'Close');
        Cell.Check('end1;R4;R2;R3;R4;R4;C4;R4;R6;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_1m_TSnn_Close()
    begin
        Go('1m', 'T', true, false, false, 'Close');
        Cell.Check('end1;R1;R1;R4;R6;R1;R1;C1;call;');
    end;

    [Test]
    procedure AF_C_1m_TSDn_Close()
    begin
        Go('1m', 'T', true, true, false, 'Close');
        Cell.Check('end1;R4;R2;R3;R4;R4;C4;R4;R6;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_2m_Nnnn_Close()
    begin
        Go('2m', 'N', false, false, false, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_2m_NnnM_Close()
    begin
        Go('2m', 'N', false, false, true, 'Close');
        Cell.Check('end4;R4;R4;R6;R4;R2;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_2m_NnDn_Close()
    begin
        Go('2m', 'N', false, true, false, 'Close');
        Cell.Check('end2;R4;R1;R3;R4;R4;C4;R4;R6;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_2m_NSnn_Close()
    begin
        Go('2m', 'N', true, false, false, 'Close');
        Cell.Check('end2;R2;call;');
    end;

    [Test]
    procedure AF_C_2m_NSDn_Close()
    begin
        Go('2m', 'N', true, true, false, 'Close');
        Cell.Check('end2;R4;R1;R3;R4;R4;C4;call;');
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
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;Yes;at2;');
    end;

    [Test]
    procedure AF_C_2m_FSnM_Next()
    begin
        Go('2m', 'F', true, false, true, 'Next');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_2m_FSnM_Previous()
    begin
        Go('2m', 'F', true, false, true, 'Previous');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;No;at2;');
    end;

    [Test]
    procedure AF_C_2m_FSnM_Last()
    begin
        Go('2m', 'F', true, false, true, 'Last');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;C0;R6;R6;C6;Yes;at6;');
    end;

    [Test]
    procedure AF_C_2m_FSnM_Filter()
    begin
        Go('2m', 'F', true, false, true, 'Filter');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;R4;R4;C4;at4;');
    end;

    [Test]
    procedure AF_C_2m_FSnM_GoToRecord()
    begin
        Go('2m', 'F', true, false, true, 'GoToRecord');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_2m_FSnM_GoToKey()
    begin
        Go('2m', 'F', true, false, true, 'GoToKey');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;R4;R4;C4;Yes;at4;');
    end;

    [Test]
    procedure AF_C_2m_FSnM_Value()
    begin
        Go('2m', 'F', true, false, true, 'Value');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;at2;');
    end;

    [Test]
    procedure AF_C_2m_FSnM_New()
    begin
        Go('2m', 'F', true, false, true, 'New');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;C0;at0;');
    end;

    [Test]
    procedure AF_C_2m_FSnM_Close()
    begin
        Go('2m', 'F', true, false, true, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;');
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
    procedure AF_C_2m_Tnnn_Close()
    begin
        Go('2m', 'T', false, false, false, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_2m_TnnM_Close()
    begin
        Go('2m', 'T', false, false, true, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_2m_TnDn_Close()
    begin
        Go('2m', 'T', false, true, false, 'Close');
        Cell.Check('end2;R4;R1;R3;R4;R4;C4;R4;R6;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_2m_TSnn_Close()
    begin
        Go('2m', 'T', true, false, false, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_2m_TSnM_Close()
    begin
        Go('2m', 'T', true, false, true, 'Close');
        Cell.Check('end2;R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    [Test]
    procedure AF_C_2m_TSDn_Close()
    begin
        Go('2m', 'T', true, true, false, 'Close');
        Cell.Check('end2;R4;R1;R3;R4;R4;C4;R4;R6;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_3u_Nnnn_Close()
    begin
        Go('3u', 'N', false, false, false, 'Close');
        Cell.Check('end3;R4;R4;R6;R4;R2;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_3u_NnDn_Close()
    begin
        Go('3u', 'N', false, true, false, 'Close');
        Cell.Check('end3;R4;R2;R2;C2;R4;R4;R6;R4;R2;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_3u_NSnn_Close()
    begin
        Go('3u', 'N', true, false, false, 'Close');
        Cell.Check('end3;R3;call;');
    end;

    [Test]
    procedure AF_C_3u_NSDn_Close()
    begin
        Go('3u', 'N', true, true, false, 'Close');
        Cell.Check('end3;R4;R2;R2;C2;call;');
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
    procedure AF_C_3u_Tnnn_Close()
    begin
        Go('3u', 'T', false, false, false, 'Close');
        Cell.Check('end3;R4;R4;R6;R4;R2;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_3u_TnDn_Close()
    begin
        Go('3u', 'T', false, true, false, 'Close');
        Cell.Check('end3;R4;R2;R2;C2;R4;R4;R6;R4;R2;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_3u_TSnn_Close()
    begin
        Go('3u', 'T', true, false, false, 'Close');
        Cell.Check('end3;R4;R4;R6;R4;R2;R4;R4;C4;call;');
    end;

    [Test]
    procedure AF_C_3u_TSDn_Close()
    begin
        Go('3u', 'T', true, true, false, 'Close');
        Cell.Check('end3;R4;R2;R2;C2;R4;R4;R6;R4;R2;R4;R4;C4;call;');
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
page 64717 "MA Refresh"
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
                    Armed := true;
                    Cell.ShowMarked(Rec);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Cell.OpenRefresh(Rec);
    end;

    trigger OnAfterGetRecord()
    begin
        Cell.Log('R' + Format(Rec."No."));
        if Armed then
            Cell.DropRow(Rec);
    end;

    var
        Cell: Codeunit "MA Cell";
        Armed: Boolean;
}
page 64718 "MA Refresh Curr"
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
                    Armed := true;
                    Cell.ShowMarked(Rec);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Cell.OpenRefresh(Rec);
    end;

    trigger OnAfterGetRecord()
    begin
        Cell.Log('R' + Format(Rec."No."));
        if Armed then
            Cell.DropRow(Rec);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Cell.Log('C' + Format(Rec."No."));
    end;

    var
        Cell: Codeunit "MA Cell";
        Armed: Boolean;
}
codeunit 64719 "MA Refresh Tests"
{
    Subtype = Test;

    [Test]
    procedure RF_G_Unmark_1_Close()
    begin
        Go('Unmark', 6, 1);
        Cell.Check('R2;call;');
    end;

    [Test]
    procedure RF_G_Unmark_3_Close()
    begin
        Go('Unmark', 6, 3);
        Cell.Check('R2;R4;R6;R4;call;');
    end;

    [Test]
    procedure RF_G_Filter_1_Close()
    begin
        Go('Filter', 6, 1);
        Cell.Check('R2;call;');
    end;

    [Test]
    procedure RF_G_Filter_3_Close()
    begin
        Go('Filter', 6, 3);
        Cell.Check('R2;R4;R6;R4;call;');
    end;

    [Test]
    procedure RF_G_Range_19_Close()
    begin
        Go('Range', 30, 19);
        Cell.Check('R2;R2;R3;R4;R5;R6;R7;R8;R9;R10;R11;R12;R13;R14;R15;R16;R17;R18;R19;R20;R2;call;');
    end;

    [Test]
    procedure RF_G_Range_20_Close()
    begin
        Go('Range', 30, 20);
        Cell.Check('R2;R2;R3;R4;R5;R6;R7;R8;R9;R10;R11;R12;R13;R14;R15;R16;R17;R18;R19;R20;R21;R2;call;');
    end;

    [Test]
    procedure RF_G_Range_21_Close()
    begin
        Go('Range', 30, 21);
        Cell.Check('R2;R2;R3;R4;R5;R6;R7;R8;R9;R10;R11;R12;R13;R14;R15;R16;R17;R18;R19;R20;R21;R21;R2;call;');
    end;

    [Test]
    procedure RL_G_Unmark_FirstRow_Close()
    begin
        GoLeft('Unmark', 6, 1, 4, '', 0);
        Cell.Check('R4;R4;call;');
    end;

    [Test]
    procedure RL_G_Unmark_PastLoad_Close()
    begin
        GoLeft('Unmark', 30, 1, 25, '', 24);
        Cell.Check('R25;call;');
    end;

    local procedure Go(Shape: Text; RowCount: Integer; Marks: Integer)
    var
        P: TestPage "MA Refresh";
    begin
        Cell.StartRefresh(Shape, RowCount, Marks);
        P.OpenEdit();
        P.First();
        P.Next();
        P.ShowMarked.Invoke();
        Cell.Log('call');
        P.Close();
    end;

    local procedure GoLeft(Shape: Text; RowCount: Integer; Marks: Integer; RowNo: Integer; Edit: Text; Steps: Integer)
    var
        P: TestPage "MA Refresh";
        i: Integer;
    begin
        Cell.StartLeft(Shape, RowCount, Marks, RowNo, Edit);
        P.OpenEdit();
        for i := 1 to Steps do
            P.Next();
        P.ShowMarked.Invoke();
        Cell.Log('call');
        P.Close();
    end;

    var
        Cell: Codeunit "MA Cell";
}
codeunit 64720 "MA Refresh Curr Tests"
{
    Subtype = Test;

    [Test]
    procedure RF_C_Unmark_1_Close()
    begin
        Go('Unmark', 6, 1);
        Cell.Check('R2;R2;R2;C2;call;');
    end;

    [Test]
    procedure RF_C_Unmark_3_Close()
    begin
        Go('Unmark', 6, 3);
        Cell.Check('R2;R4;R6;R4;R4;C4;call;');
    end;

    [Test]
    procedure RF_C_Filter_1_Close()
    begin
        Go('Filter', 6, 1);
        Cell.Check('R2;R2;R2;C2;call;');
    end;

    [Test]
    procedure RF_C_Filter_3_Close()
    begin
        Go('Filter', 6, 3);
        Cell.Check('R2;R4;R6;R4;R4;C4;call;');
    end;

    [Test]
    procedure RF_C_Range_19_Close()
    begin
        Go('Range', 30, 19);
        Cell.Check('R2;R2;R3;R4;R5;R6;R7;R8;R9;R10;R11;R12;R13;R14;R15;R16;R17;R18;R19;R20;R2;R2;C2;call;');
    end;

    [Test]
    procedure RF_C_Range_20_Close()
    begin
        Go('Range', 30, 20);
        Cell.Check('R2;R2;R3;R4;R5;R6;R7;R8;R9;R10;R11;R12;R13;R14;R15;R16;R17;R18;R19;R20;R21;R2;R2;C2;call;');
    end;

    [Test]
    procedure RF_C_Range_21_Close()
    begin
        Go('Range', 30, 21);
        Cell.Check('R2;R2;R3;R4;R5;R6;R7;R8;R9;R10;R11;R12;R13;R14;R15;R16;R17;R18;R19;R20;R21;R2;R2;C2;call;');
    end;

    [Test]
    procedure RL_C_Unmark_Moved_Close()
    begin
        GoLeft('Unmark', 6, 1, 4, 'Move', 0);
        Cell.Check('R4;R4;R4;C4;call;');
    end;

    [Test]
    procedure RL_C_Unmark_Changed_Close()
    begin
        GoLeft('Unmark', 6, 1, 4, 'Change', 3);
        Cell.Check('R4;R4;R4;C4;call;');
    end;

    [Test]
    procedure RL_C_Changed_3_Close()
    begin
        GoLeft('Keep', 6, 3, 2, 'Change', 1);
        Cell.Check('R2;R2;R4;R6;R2;R2;C2;call;');
    end;

    local procedure Go(Shape: Text; RowCount: Integer; Marks: Integer)
    var
        P: TestPage "MA Refresh Curr";
    begin
        Cell.StartRefresh(Shape, RowCount, Marks);
        P.OpenEdit();
        P.First();
        P.Next();
        P.ShowMarked.Invoke();
        Cell.Log('call');
        P.Close();
    end;

    local procedure GoLeft(Shape: Text; RowCount: Integer; Marks: Integer; RowNo: Integer; Edit: Text; Steps: Integer)
    var
        P: TestPage "MA Refresh Curr";
        i: Integer;
    begin
        Cell.StartLeft(Shape, RowCount, Marks, RowNo, Edit);
        P.OpenEdit();
        for i := 1 to Steps do
            P.Next();
        P.ShowMarked.Invoke();
        Cell.Log('call');
        P.Close();
    end;

    var
        Cell: Codeunit "MA Cell";
}
