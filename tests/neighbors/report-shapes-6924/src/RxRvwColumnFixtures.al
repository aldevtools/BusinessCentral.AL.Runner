// Column properties and item forms of corpus pull requests 2663 and 2616 (al-runner issue 6924), and forms no report there states (N).
// local object: a Decimal column of the linked item states AutoFormatType = 1 and no expression; the declaration of the report is what the tests check.
report 80382 "RX Rvw F ColType"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwFmt01.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                column(LineAmt; Amt) { AutoFormatType = 1; }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }

    var
        Amt: Decimal;
}

// local object: a Decimal column of the linked item states DecimalPlaces = 0 : 5; the declaration of the report is what the tests check.
report 80387 "RX Rvw F ColDecimalPlaces"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwFmt06.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                column(LineAmt; Amt) { DecimalPlaces = 0 : 5; }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }

    var
        Amt: Decimal;
}

// local object: an item on a table of the app states a view and no DataItemLink; the declaration of the report is what the tests check.
report 80390 "RX Rvw F FreeView"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwFmt09.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Free; "RX Rvw Kid")
            {
                DataItemTableView = sorting(Id);
                column(FreeCol; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }
}

report 97250 "RX Rvw FF Constant"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwFld01.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                column(A1; Amt) { AutoFormatExpression = 'EUR'; AutoFormatType = 1; }
                column(A2; Amt) { AutoFormatExpression = 'EUR'; AutoFormatType = 2; }
                column(A0; Amt) { AutoFormatExpression = 'EUR'; AutoFormatType = 0; }
                column(A10; Amt) { AutoFormatExpression = '1,EUR'; AutoFormatType = 10; }
                column(A11; Amt) { AutoFormatExpression = '<Precision,0:0><Standard Format,0>'; AutoFormatType = 11; }
                column(ANoType; Amt) { AutoFormatExpression = 'EUR'; }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }

    var
        Amt: Decimal;

}

report 97251 "RX Rvw FF Field"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwFld02.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            column(HeadAmt; Amt) { AutoFormatExpression = Txt; AutoFormatType = 2; }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                column(A1; Amt) { AutoFormatExpression = Head.Txt; AutoFormatType = 1; }
                column(A2; Amt) { AutoFormatExpression = Head.Txt; AutoFormatType = 2; }
                column(AOwn; Amt) { AutoFormatExpression = Line.Txt; AutoFormatType = 1; }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }

    var
        Amt: Decimal;

}

report 97252 "RX Rvw FF Function"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwFld03.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            column(HeadAmt; Amt) { AutoFormatExpression = GetCurrCode(); AutoFormatType = 1; }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                column(A1; Amt) { AutoFormatExpression = GetCurrCode(); AutoFormatType = 1; }
                column(A2; Amt) { AutoFormatExpression = CodeOf(Line.Id); AutoFormatType = 2; }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }

    var
        Amt: Decimal;

    local procedure GetCurrCode(): Code[10]
    begin
        exit('EUR');
    end;

    local procedure CodeOf(Id: Integer): Text
    begin
        exit('C' + Format(Id));
    end;

}

report 97253 "RX Rvw FF LinkTempView"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwFld04.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                DataItemTableView = sorting(Id) where(Id = filter(900 ..));
                UseTemporary = true;
                column(LineCol; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
            trigger OnAfterGetRecord()
            begin
                Line.DeleteAll();
                Line.Init();
                Line.Id := 900 + Head.Id;
                Line.Ref := Head.Id;
                Line.Insert();
            end;
        }
    }

}

report 97254 "RX Rvw FF FreeTempView"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwFld05.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Free; "RX Rvw Kid")
            {
                DataItemTableView = sorting(Id) where(Id = filter(900 ..));
                UseTemporary = true;
                column(FreeCol; Id) { }
                trigger OnPreDataItem()
                begin
                    Free.DeleteAll();
                    Free.Init();
                    Free.Id := 900 + Head.Id;
                    Free.Ref := Head.Id;
                    Free.Insert();
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }

}

report 97255 "RX Rvw FF FreeTempNoView"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwFld06.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Free; "RX Rvw Kid")
            {
                UseTemporary = true;
                column(FreeCol; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }

}

report 97256 "RX Rvw FF FreeBare"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwFld07.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Free; "RX Rvw Kid")
            {
                column(FreeCol; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }

}

report 97260 "RX Rvw N TopTemp"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwFld01.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            UseTemporary = true;
            column(HeadCol; Id) { }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                column(LineCol; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }
}

report 97261 "RX Rvw N ColumnObsolete"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwFld01.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { ObsoleteState = Pending; ObsoleteReason = 'x'; }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                column(LineCol; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }
}

report 97262 "RX Rvw N LineMaxIteration"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwFld01.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                MaxIteration = 5;
                column(LineCol; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }
}

