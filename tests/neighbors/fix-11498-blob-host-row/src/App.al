table 86880 "LT QJ Head"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Total; Decimal) { }
        field(3; Descr; Text[30])
        {
            trigger OnValidate()
            var
                Log: Codeunit "LT QJ Log";
            begin
                Log.Add('T.H.Descr.V(' + Descr + ' x=' + xRec.Descr + ' t=' + Format(Total) + ' x.t=' + Format(xRec.Total) + ')');
            end;
        }
        field(4; Note; Text[30]) { }
        field(5; Work; Blob) { }
        field(6; Pic; Media) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "LT QJ Log";
    begin
        Log.Add('T.H.MOD(t=' + Format(Total) + ' d=' + Descr + ' n=' + Note + ' x.t=' + Format(xRec.Total) + ' x.d=' + xRec.Descr + ')');
    end;
}

table 86881 "LT QJ Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Doc No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; Qty; Decimal) { }
        field(4; Amt; Decimal) { }
    }

    keys
    {
        key(PK; "Doc No.", "Line No.") { Clustered = true; }
    }
}

codeunit 86882 "LT QJ Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];

    procedure Add(Line: Text)
    begin
        Lines.Add(Line);
    end;

    procedure Take(): Text
    var
        Line: Text;
        Result: Text;
    begin
        foreach Line in Lines do begin
            if Result <> '' then
                Result += ' ';
            Result += Line;
        end;
        Clear(Lines);
        exit(Result);
    end;

    procedure Reset()
    begin
        Clear(Lines);
    end;
}

page 86970 "LT QL Note Lines"
{
    PageType = ListPart;
    SourceTable = "LT QJ Line";
    ApplicationArea = All;
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineNoF; Rec."Line No.") { ApplicationArea = All; }
                field(AmtF; Rec.Amt)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('N.Amt.V(' + Format(Rec.Amt) + ' x=' + Format(xRec.Amt) + ')');
                        if Rec.Amt = 7 then
                            WriteHostBlob();
                        CurrPage.Update(false);
                        Log.Add('N.Amt.V.end');
                    end;
                }
            }
        }
    }

    var
        Log: Codeunit "LT QJ Log";

    local procedure WriteHostBlob()
    var
        Head: Record "LT QJ Head";
        Out: OutStream;
    begin
        Head.Get(Rec."Doc No.");
        Head.Work.CreateOutStream(Out);
        Out.WriteText('yz');
        Head.Modify(false);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('N.AGR(' + Format(Rec."Line No.") + ' a=' + Format(Rec.Amt) + ' x.a=' + Format(xRec.Amt) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('N.AGCR(' + Format(Rec."Line No.") + ' a=' + Format(Rec.Amt) + ' x.a=' + Format(xRec.Amt) + ')');
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('N.MODR(' + Format(Rec."Line No.") + ' a=' + Format(Rec.Amt) + ' x.a=' + Format(xRec.Amt) + ')');
    end;
}

page 87020 "LT QN Note Host Card"
{
    PageType = Card;
    SourceTable = "LT QJ Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(TotalF; Rec.Total) { ApplicationArea = All; }
            }
            part(Lines; "LT QL Note Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "LT QJ Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('H.MODR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

codeunit 87090 "LT BH Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "LT QJ Log";

    [Test]
    procedure ChangedBlob_StoredRow()
    var
        TP: TestPage "LT QN Note Host Card";
    begin
        Seed(); FillBlob();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Log.Take();
        TP.Lines.AmtF.SetValue(7);
        CheckHostRead(Log.Take());
        TP.Close();
    end;

    [Test]
    procedure EmptyBlob_StoredRow()
    var
        TP: TestPage "LT QN Note Host Card";
        Got_log_open: Text;
        Got_log_part_edit: Text;
        Got_part_amt_after_part: Text;
        Got_host_total_after_part: Text;
        Got_lines_after_part: Text;
        Got_log_close: Text;
        Got_lines_after_close: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Got_log_open := Log.Take();
        TP.Lines.AmtF.SetValue(5);
        Got_log_part_edit := Log.Take();
        Got_part_amt_after_part := TP.Lines.AmtF.Value();
        Got_host_total_after_part := TP.TotalF.Value();
        Got_lines_after_part := StoredLines();
        TP.Close();
        Got_log_close := Log.Take();
        Got_lines_after_close := StoredLines();
        Check('log-open', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) N.AGR(10000 a=1 x.a=0) N.AGR(10000 a=1 x.a=1) N.AGCR(10000 a=1 x.a=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1)', Got_log_open);
        Check('log-part-edit', 'N.Amt.V(5 x=1) N.Amt.V.end N.AGR(10000 a=1 x.a=1) N.AGR(10000 a=1 x.a=1) N.AGCR(10000 a=1 x.a=5)', Got_log_part_edit);
        Check('part-amt-after-part', '1.00', Got_part_amt_after_part);
        Check('host-total-after-part', '1.00', Got_host_total_after_part);
        Check('lines-after-part', '10000:q=1,a=1', Got_lines_after_part);
        Check('log-close', '', Got_log_close);
        Check('lines-after-close', '10000:q=1,a=1', Got_lines_after_close);
    end;

    [Test]
    procedure FilledBlob_StoredRow()
    var
        TP: TestPage "LT QN Note Host Card";
        Got_log_open: Text;
        Got_log_part_edit: Text;
        Got_part_amt_after_part: Text;
        Got_host_total_after_part: Text;
        Got_lines_after_part: Text;
        Got_log_close: Text;
        Got_lines_after_close: Text;
    begin
        Seed(); FillBlob();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Got_log_open := Log.Take();
        TP.Lines.AmtF.SetValue(5);
        Got_log_part_edit := Log.Take();
        Got_part_amt_after_part := TP.Lines.AmtF.Value();
        Got_host_total_after_part := TP.TotalF.Value();
        Got_lines_after_part := StoredLines();
        TP.Close();
        Got_log_close := Log.Take();
        Got_lines_after_close := StoredLines();
        Check('log-open', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) N.AGR(10000 a=1 x.a=0) N.AGR(10000 a=1 x.a=1) N.AGCR(10000 a=1 x.a=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1)', Got_log_open);
        Check('log-part-edit', 'N.Amt.V(5 x=1) N.Amt.V.end N.AGR(10000 a=1 x.a=1) N.AGR(10000 a=1 x.a=1) N.AGCR(10000 a=1 x.a=5)', Got_log_part_edit);
        Check('part-amt-after-part', '1.00', Got_part_amt_after_part);
        Check('host-total-after-part', '1.00', Got_host_total_after_part);
        Check('lines-after-part', '10000:q=1,a=1', Got_lines_after_part);
        Check('log-close', '', Got_log_close);
        Check('lines-after-close', '10000:q=1,a=1', Got_lines_after_close);
    end;

    [Test]
    procedure FilledMedia_StoredRow()
    var
        TP: TestPage "LT QN Note Host Card";
        Got_log_open: Text;
        Got_log_part_edit: Text;
        Got_part_amt_after_part: Text;
        Got_host_total_after_part: Text;
        Got_lines_after_part: Text;
        Got_log_close: Text;
        Got_lines_after_close: Text;
    begin
        Seed(); FillMedia();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Got_log_open := Log.Take();
        TP.Lines.AmtF.SetValue(5);
        Got_log_part_edit := Log.Take();
        Got_part_amt_after_part := TP.Lines.AmtF.Value();
        Got_host_total_after_part := TP.TotalF.Value();
        Got_lines_after_part := StoredLines();
        TP.Close();
        Got_log_close := Log.Take();
        Got_lines_after_close := StoredLines();
        Check('log-open', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) N.AGR(10000 a=1 x.a=0) N.AGR(10000 a=1 x.a=1) N.AGCR(10000 a=1 x.a=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1)', Got_log_open);
        Check('log-part-edit', 'N.Amt.V(5 x=1) N.Amt.V.end N.AGR(10000 a=1 x.a=1) N.AGR(10000 a=1 x.a=1) N.AGCR(10000 a=1 x.a=5)', Got_log_part_edit);
        Check('part-amt-after-part', '1.00', Got_part_amt_after_part);
        Check('host-total-after-part', '1.00', Got_host_total_after_part);
        Check('lines-after-part', '10000:q=1,a=1', Got_lines_after_part);
        Check('log-close', '', Got_log_close);
        Check('lines-after-close', '10000:q=1,a=1', Got_lines_after_close);
    end;

    [Test]
    procedure EmptyBlob_NewRow()
    var
        TP: TestPage "LT QN Note Host Card";
        Got_log_new: Text;
        Got_log_part_edit: Text;
        Got_part_line_after_part: Text;
        Got_part_amt_after_part: Text;
        Got_lines_after_part: Text;
        Got_log_close: Text;
        Got_lines_after_close: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Log.Take();
        TP.Lines.Last();
        TP.Lines.New();
        Got_log_new := Log.Take();
        TP.Lines.AmtF.SetValue(5);
        Got_log_part_edit := Log.Take();
        Got_part_line_after_part := TP.Lines.LineNoF.Value();
        Got_part_amt_after_part := TP.Lines.AmtF.Value();
        Got_lines_after_part := StoredLines();
        TP.Close();
        Got_log_close := Log.Take();
        Got_lines_after_close := StoredLines();
        Check('log-new', 'N.AGCR(0 a=0 x.a=0) N.AGR(10000 a=1 x.a=0) N.AGR(10000 a=1 x.a=1) N.AGCR(10000 a=1 x.a=1) N.AGCR(0 a=0 x.a=0)', Got_log_new);
        Check('log-part-edit', 'N.Amt.V(5 x=0) N.Amt.V.end N.AGR(10000 a=1 x.a=0) N.AGR(10000 a=1 x.a=1) N.AGR(10000 a=1 x.a=1) N.AGCR(10000 a=1 x.a=1) N.AGCR(0 a=0 x.a=0)', Got_log_part_edit);
        Check('part-line-after-part', '0', Got_part_line_after_part);
        Check('part-amt-after-part', '0.00', Got_part_amt_after_part);
        Check('lines-after-part', '10000:q=1,a=1', Got_lines_after_part);
        Check('log-close', '', Got_log_close);
        Check('lines-after-close', '10000:q=1,a=1', Got_lines_after_close);
    end;

    [Test]
    procedure FilledBlob_NewRow()
    var
        TP: TestPage "LT QN Note Host Card";
        Got_log_new: Text;
        Got_log_part_edit: Text;
        Got_part_line_after_part: Text;
        Got_part_amt_after_part: Text;
        Got_lines_after_part: Text;
        Got_log_close: Text;
        Got_lines_after_close: Text;
    begin
        Seed(); FillBlob();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Log.Take();
        TP.Lines.Last();
        TP.Lines.New();
        Got_log_new := Log.Take();
        TP.Lines.AmtF.SetValue(5);
        Got_log_part_edit := Log.Take();
        Got_part_line_after_part := TP.Lines.LineNoF.Value();
        Got_part_amt_after_part := TP.Lines.AmtF.Value();
        Got_lines_after_part := StoredLines();
        TP.Close();
        Got_log_close := Log.Take();
        Got_lines_after_close := StoredLines();
        Check('log-new', 'N.AGCR(0 a=0 x.a=0) N.AGR(10000 a=1 x.a=0) N.AGR(10000 a=1 x.a=1) N.AGCR(10000 a=1 x.a=1) N.AGCR(0 a=0 x.a=0)', Got_log_new);
        Check('log-part-edit', 'N.Amt.V(5 x=0) N.Amt.V.end N.AGR(10000 a=1 x.a=0) N.AGR(10000 a=1 x.a=1) N.AGR(10000 a=1 x.a=1) N.AGCR(10000 a=1 x.a=1) N.AGCR(0 a=0 x.a=0)', Got_log_part_edit);
        Check('part-line-after-part', '0', Got_part_line_after_part);
        Check('part-amt-after-part', '0.00', Got_part_amt_after_part);
        Check('lines-after-part', '10000:q=1,a=1', Got_lines_after_part);
        Check('log-close', '', Got_log_close);
        Check('lines-after-close', '10000:q=1,a=1', Got_lines_after_close);
    end;

    [Test]
    procedure FilledMedia_NewRow()
    var
        TP: TestPage "LT QN Note Host Card";
        Got_log_new: Text;
        Got_log_part_edit: Text;
        Got_part_line_after_part: Text;
        Got_part_amt_after_part: Text;
        Got_lines_after_part: Text;
        Got_log_close: Text;
        Got_lines_after_close: Text;
    begin
        Seed(); FillMedia();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Log.Take();
        TP.Lines.Last();
        TP.Lines.New();
        Got_log_new := Log.Take();
        TP.Lines.AmtF.SetValue(5);
        Got_log_part_edit := Log.Take();
        Got_part_line_after_part := TP.Lines.LineNoF.Value();
        Got_part_amt_after_part := TP.Lines.AmtF.Value();
        Got_lines_after_part := StoredLines();
        TP.Close();
        Got_log_close := Log.Take();
        Got_lines_after_close := StoredLines();
        Check('log-new', 'N.AGCR(0 a=0 x.a=0) N.AGR(10000 a=1 x.a=0) N.AGR(10000 a=1 x.a=1) N.AGCR(10000 a=1 x.a=1) N.AGCR(0 a=0 x.a=0)', Got_log_new);
        Check('log-part-edit', 'N.Amt.V(5 x=0) N.Amt.V.end N.AGR(10000 a=1 x.a=0) N.AGR(10000 a=1 x.a=1) N.AGR(10000 a=1 x.a=1) N.AGCR(10000 a=1 x.a=1) N.AGCR(0 a=0 x.a=0)', Got_log_part_edit);
        Check('part-line-after-part', '0', Got_part_line_after_part);
        Check('part-amt-after-part', '0.00', Got_part_amt_after_part);
        Check('lines-after-part', '10000:q=1,a=1', Got_lines_after_part);
        Check('log-close', '', Got_log_close);
        Check('lines-after-close', '10000:q=1,a=1', Got_lines_after_close);
    end;

    local procedure CheckHostRead(Got: Text)
    begin
        if StrPos(Got, 'H.AGR(') = 0 then
            Error('the host was not read again: <%1>', Got);
    end;

    local procedure Seed()
    var
        Head: Record "LT QJ Head";
        Line: Record "LT QJ Line";
    begin
        Line.DeleteAll();
        Head.DeleteAll();
        Head."No." := 'H1';
        Head.Total := 1;
        Head.Descr := 'orig';
        Head.Note := 'orig';
        Head.Insert();
        Line."Doc No." := 'H1';
        Line."Line No." := 10000;
        Line.Qty := 1;
        Line.Amt := 1;
        Line.Insert();
        Log.Reset();
    end;

    local procedure StoredLines(): Text
    var
        Line: Record "LT QJ Line";
        Result: Text;
    begin
        Line.SetRange("Doc No.", 'H1');
        if Line.FindSet() then
            repeat
                if Result <> '' then
                    Result += ' ';
                Result += Format(Line."Line No.") + ':q=' + Format(Line.Qty) + ',a=' + Format(Line.Amt);
            until Line.Next() = 0;
        exit(Result);
    end;

    local procedure FillBlob()
    var
        Head: Record "LT QJ Head";
        Out: OutStream;
    begin
        Head.Get('H1');
        Head.Work.CreateOutStream(Out);
        Out.WriteText('x');
        Head.Modify(false);
        Log.Take();
    end;

    local procedure FillMedia()
    var
        Head: Record "LT QJ Head";
        Ins: InStream;
        Src: Record "LT QJ Head" temporary;
        Out: OutStream;
    begin
        Src.Work.CreateOutStream(Out);
        Out.WriteText('m');
        Src.Work.CreateInStream(Ins);
        Head.Get('H1');
        Head.Pic.ImportStream(Ins, 'p');
        Head.Modify(false);
        Log.Take();
    end;

    local procedure Check(What: Text; Want: Text; Got: Text)
    begin
        if Want <> Got then
            Error('%1: want <%2> got <%3>', What, Want, Got);
    end;
}
