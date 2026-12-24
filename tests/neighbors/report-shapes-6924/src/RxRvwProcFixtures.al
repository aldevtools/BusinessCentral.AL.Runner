// Neighbor rows of review round 2 (runner pull request 11468): a column AutoFormatExpression that calls a procedure with effects.
// BC 28.5 calls it once per Decimal column and dataset row, after the column's source, for AutoFormatType 1, 2, 10 and 11, and
// never for no type, type 0, an Integer column or a Text column. An error in it is the column's ReportSourceExpression error.
table 97300 "RX Rvw FP Row"
{
    fields { field(1; Id; Integer) { } field(2; Amt; Decimal) { } field(3; Txt; Text[50]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 97301 "RX Rvw FP Kid"
{
    fields { field(1; Ref; Integer) { } field(2; Id; Integer) { } }
    keys { key(PK; Ref, Id) { Clustered = true; } }
}
table 97302 "RX Rvw FP Side"
{
    fields { field(1; Id; Integer) { AutoIncrement = true; } field(2; Txt; Text[50]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 97300 "RX Rvw FP Log"
{
    SingleInstance = true;

    var
        All: TextBuilder;
        Mode: Text;

    procedure Add(T: Text)
    begin
        All.Append(T + ';');
    end;

    procedure Reset(NewMode: Text)
    begin
        All.Clear();
        Mode := NewMode;
    end;

    procedure Fails(): Boolean
    begin
        exit(Mode = 'error');
    end;

    procedure Get(): Text
    begin
        exit(All.ToText());
    end;
}
report 97300 "RX Rvw FP None"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwFpNone.docx';

    dataset
    {
        dataitem(Head; "RX Rvw FP Row")
        {
            column(Before; Cnt) { }
            column(ColA; Src('A')) { AutoFormatExpression = Fmt('A'); }
            column(ColB; Src('B')) { AutoFormatExpression = Fmt('B'); }
            column(After; Cnt) { }
            column(IntCol; Head.Id) { AutoFormatExpression = Fmt('I'); }
            column(TxtCol; Head.Txt) { AutoFormatExpression = Fmt('T'); }
            dataitem(Kid; "RX Rvw FP Kid")
            {
                DataItemLink = Ref = field(Id);
                column(KidAmt; Src('K')) { AutoFormatExpression = Fmt('K'); }

                trigger OnPreDataItem()
                begin
                    Log.Add('kidpre');
                end;

                trigger OnAfterGetRecord()
                begin
                    Log.Add('kid' + Format(Kid.Id));
                end;
            }

            trigger OnPreDataItem()
            begin
                Log.Add('pre');
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('rec' + Format(Head.Id));
            end;

            trigger OnPostDataItem()
            begin
                Log.Add('post,cnt=' + Format(Cnt));
            end;
        }
    }

    var
        Log: Codeunit "RX Rvw FP Log";
        Cnt: Integer;

    local procedure Src(C: Text): Decimal
    begin
        Log.Add('src' + C);
        exit(Head.Amt);
    end;

    local procedure Fmt(C: Text): Text
    var
        Side: Record "RX Rvw FP Side";
    begin
        Cnt += 1;
        Log.Add('fmt' + C + ',cnt=' + Format(Cnt));
        Side.Txt := C;
        Side.Insert();
        if Log.Fails() then
            Error('FMT ERR ' + C);
        exit('EUR');
    end;
}
report 97301 "RX Rvw FP T0"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwFpT0.docx';

    dataset
    {
        dataitem(Head; "RX Rvw FP Row")
        {
            column(Before; Cnt) { }
            column(ColA; Src('A')) { AutoFormatType = 0; AutoFormatExpression = Fmt('A'); }
            column(ColB; Src('B')) { AutoFormatType = 0; AutoFormatExpression = Fmt('B'); }
            column(After; Cnt) { }
            column(IntCol; Head.Id) { AutoFormatType = 0; AutoFormatExpression = Fmt('I'); }
            column(TxtCol; Head.Txt) { AutoFormatType = 0; AutoFormatExpression = Fmt('T'); }
            dataitem(Kid; "RX Rvw FP Kid")
            {
                DataItemLink = Ref = field(Id);
                column(KidAmt; Src('K')) { AutoFormatType = 0; AutoFormatExpression = Fmt('K'); }

                trigger OnPreDataItem()
                begin
                    Log.Add('kidpre');
                end;

                trigger OnAfterGetRecord()
                begin
                    Log.Add('kid' + Format(Kid.Id));
                end;
            }

            trigger OnPreDataItem()
            begin
                Log.Add('pre');
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('rec' + Format(Head.Id));
            end;

            trigger OnPostDataItem()
            begin
                Log.Add('post,cnt=' + Format(Cnt));
            end;
        }
    }

    var
        Log: Codeunit "RX Rvw FP Log";
        Cnt: Integer;

    local procedure Src(C: Text): Decimal
    begin
        Log.Add('src' + C);
        exit(Head.Amt);
    end;

    local procedure Fmt(C: Text): Text
    var
        Side: Record "RX Rvw FP Side";
    begin
        Cnt += 1;
        Log.Add('fmt' + C + ',cnt=' + Format(Cnt));
        Side.Txt := C;
        Side.Insert();
        if Log.Fails() then
            Error('FMT ERR ' + C);
        exit('EUR');
    end;
}
report 97302 "RX Rvw FP T1"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwFpT1.docx';

    dataset
    {
        dataitem(Head; "RX Rvw FP Row")
        {
            column(Before; Cnt) { }
            column(ColA; Src('A')) { AutoFormatType = 1; AutoFormatExpression = Fmt('A'); }
            column(ColB; Src('B')) { AutoFormatType = 1; AutoFormatExpression = Fmt('B'); }
            column(After; Cnt) { }
            column(IntCol; Head.Id) { AutoFormatType = 1; AutoFormatExpression = Fmt('I'); }
            column(TxtCol; Head.Txt) { AutoFormatType = 1; AutoFormatExpression = Fmt('T'); }
            dataitem(Kid; "RX Rvw FP Kid")
            {
                DataItemLink = Ref = field(Id);
                column(KidAmt; Src('K')) { AutoFormatType = 1; AutoFormatExpression = Fmt('K'); }

                trigger OnPreDataItem()
                begin
                    Log.Add('kidpre');
                end;

                trigger OnAfterGetRecord()
                begin
                    Log.Add('kid' + Format(Kid.Id));
                end;
            }

            trigger OnPreDataItem()
            begin
                Log.Add('pre');
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('rec' + Format(Head.Id));
            end;

            trigger OnPostDataItem()
            begin
                Log.Add('post,cnt=' + Format(Cnt));
            end;
        }
    }

    var
        Log: Codeunit "RX Rvw FP Log";
        Cnt: Integer;

    local procedure Src(C: Text): Decimal
    begin
        Log.Add('src' + C);
        exit(Head.Amt);
    end;

    local procedure Fmt(C: Text): Text
    var
        Side: Record "RX Rvw FP Side";
    begin
        Cnt += 1;
        Log.Add('fmt' + C + ',cnt=' + Format(Cnt));
        Side.Txt := C;
        Side.Insert();
        if Log.Fails() then
            Error('FMT ERR ' + C);
        exit('EUR');
    end;
}
report 97303 "RX Rvw FP T2"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwFpT2.docx';

    dataset
    {
        dataitem(Head; "RX Rvw FP Row")
        {
            column(Before; Cnt) { }
            column(ColA; Src('A')) { AutoFormatType = 2; AutoFormatExpression = Fmt('A'); }
            column(ColB; Src('B')) { AutoFormatType = 2; AutoFormatExpression = Fmt('B'); }
            column(After; Cnt) { }
            column(IntCol; Head.Id) { AutoFormatType = 2; AutoFormatExpression = Fmt('I'); }
            column(TxtCol; Head.Txt) { AutoFormatType = 2; AutoFormatExpression = Fmt('T'); }
            dataitem(Kid; "RX Rvw FP Kid")
            {
                DataItemLink = Ref = field(Id);
                column(KidAmt; Src('K')) { AutoFormatType = 2; AutoFormatExpression = Fmt('K'); }

                trigger OnPreDataItem()
                begin
                    Log.Add('kidpre');
                end;

                trigger OnAfterGetRecord()
                begin
                    Log.Add('kid' + Format(Kid.Id));
                end;
            }

            trigger OnPreDataItem()
            begin
                Log.Add('pre');
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('rec' + Format(Head.Id));
            end;

            trigger OnPostDataItem()
            begin
                Log.Add('post,cnt=' + Format(Cnt));
            end;
        }
    }

    var
        Log: Codeunit "RX Rvw FP Log";
        Cnt: Integer;

    local procedure Src(C: Text): Decimal
    begin
        Log.Add('src' + C);
        exit(Head.Amt);
    end;

    local procedure Fmt(C: Text): Text
    var
        Side: Record "RX Rvw FP Side";
    begin
        Cnt += 1;
        Log.Add('fmt' + C + ',cnt=' + Format(Cnt));
        Side.Txt := C;
        Side.Insert();
        if Log.Fails() then
            Error('FMT ERR ' + C);
        exit('EUR');
    end;
}
report 97304 "RX Rvw FP T10"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwFpT10.docx';

    dataset
    {
        dataitem(Head; "RX Rvw FP Row")
        {
            column(Before; Cnt) { }
            column(ColA; Src('A')) { AutoFormatType = 10; AutoFormatExpression = Fmt('A'); }
            column(ColB; Src('B')) { AutoFormatType = 10; AutoFormatExpression = Fmt('B'); }
            column(After; Cnt) { }
            column(IntCol; Head.Id) { AutoFormatType = 10; AutoFormatExpression = Fmt('I'); }
            column(TxtCol; Head.Txt) { AutoFormatType = 10; AutoFormatExpression = Fmt('T'); }
            dataitem(Kid; "RX Rvw FP Kid")
            {
                DataItemLink = Ref = field(Id);
                column(KidAmt; Src('K')) { AutoFormatType = 10; AutoFormatExpression = Fmt('K'); }

                trigger OnPreDataItem()
                begin
                    Log.Add('kidpre');
                end;

                trigger OnAfterGetRecord()
                begin
                    Log.Add('kid' + Format(Kid.Id));
                end;
            }

            trigger OnPreDataItem()
            begin
                Log.Add('pre');
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('rec' + Format(Head.Id));
            end;

            trigger OnPostDataItem()
            begin
                Log.Add('post,cnt=' + Format(Cnt));
            end;
        }
    }

    var
        Log: Codeunit "RX Rvw FP Log";
        Cnt: Integer;

    local procedure Src(C: Text): Decimal
    begin
        Log.Add('src' + C);
        exit(Head.Amt);
    end;

    local procedure Fmt(C: Text): Text
    var
        Side: Record "RX Rvw FP Side";
    begin
        Cnt += 1;
        Log.Add('fmt' + C + ',cnt=' + Format(Cnt));
        Side.Txt := C;
        Side.Insert();
        if Log.Fails() then
            Error('FMT ERR ' + C);
        exit('1,EUR');
    end;
}
report 97305 "RX Rvw FP T11"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwFpT11.docx';

    dataset
    {
        dataitem(Head; "RX Rvw FP Row")
        {
            column(Before; Cnt) { }
            column(ColA; Src('A')) { AutoFormatType = 11; AutoFormatExpression = Fmt('A'); }
            column(ColB; Src('B')) { AutoFormatType = 11; AutoFormatExpression = Fmt('B'); }
            column(After; Cnt) { }
            column(IntCol; Head.Id) { AutoFormatType = 11; AutoFormatExpression = Fmt('I'); }
            column(TxtCol; Head.Txt) { AutoFormatType = 11; AutoFormatExpression = Fmt('T'); }
            dataitem(Kid; "RX Rvw FP Kid")
            {
                DataItemLink = Ref = field(Id);
                column(KidAmt; Src('K')) { AutoFormatType = 11; AutoFormatExpression = Fmt('K'); }

                trigger OnPreDataItem()
                begin
                    Log.Add('kidpre');
                end;

                trigger OnAfterGetRecord()
                begin
                    Log.Add('kid' + Format(Kid.Id));
                end;
            }

            trigger OnPreDataItem()
            begin
                Log.Add('pre');
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('rec' + Format(Head.Id));
            end;

            trigger OnPostDataItem()
            begin
                Log.Add('post,cnt=' + Format(Cnt));
            end;
        }
    }

    var
        Log: Codeunit "RX Rvw FP Log";
        Cnt: Integer;

    local procedure Src(C: Text): Decimal
    begin
        Log.Add('src' + C);
        exit(Head.Amt);
    end;

    local procedure Fmt(C: Text): Text
    var
        Side: Record "RX Rvw FP Side";
    begin
        Cnt += 1;
        Log.Add('fmt' + C + ',cnt=' + Format(Cnt));
        Side.Txt := C;
        Side.Insert();
        if Log.Fails() then
            Error('FMT ERR ' + C);
        exit('<Precision,3:3><Standard Format,0>');
    end;
}
