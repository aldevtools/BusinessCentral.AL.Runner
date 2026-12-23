// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-report-triggers
// Scope: in-scope
// Fixtures used: used by test codeunit 96949 (RXRvwTriggerTests.Codeunit.al); tables and RX Rvw Lib of RxRvwFixtures.al; layouts RxRvwTrg01 - RxRvwTrg18, RxRvwTmp
// Facts: data item trees (a top item on RX Rvw Row, below it an item on RX Rvw Kid linked by Ref = field(Id) and an item on Integer) with one
//   trigger on one of the three items, and two reports with a DefaultRenderingLayout Word layout, one with a second layout of Type RDLC
//   (al-runner issue 10585). The Word layout of the trees holds the static text of the other RxRvwStatic layouts, RxRvwTmp the text of RxRvwLayout01.
// BC versions: 27 - 29

// local object: what a data item trigger inserted.
table 96988 "RX Rvw Trg Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Entry; Integer) { } field(2; Num; Integer) { } }
    keys { key(PK; Entry) { Clustered = true; } }
}

// local object: inserts one RX Rvw Trg Row per call.
codeunit 96989 "RX Rvw Trg Mark"
{
    procedure Mark(Num: Integer)
    var
        Trg: Record "RX Rvw Trg Row";
    begin
        if Trg.FindLast() then;
        Trg.Entry += 1;
        Trg.Num := Num;
        Trg.Insert();
    end;
}

// local object: a data item tree with one trigger (PreEmpty on the Head item), the report shape of its cells.
report 96963 "RX Rvw T Head PreEmpty"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwTrg.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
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
            trigger OnPreDataItem()
            begin
            end;
        }
    }
}

// local object: a data item tree with one trigger (PreVar on the Head item), the report shape of its cells.
report 96964 "RX Rvw T Head PreVar"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwTrg.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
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
            trigger OnPreDataItem()
            begin
                Calc += 1;
            end;
        }
    }
    var
        Calc: Integer;
}

// local object: a data item tree with one trigger (PostEmpty on the Head item), the report shape of its cells.
report 96965 "RX Rvw T Head PostEmpty"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwTrg.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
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
            trigger OnPostDataItem()
            begin
            end;
        }
    }
}

// local object: a data item tree with one trigger (PostVar on the Head item), the report shape of its cells.
report 96966 "RX Rvw T Head PostVar"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwTrg.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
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
            trigger OnPostDataItem()
            begin
                Calc += 1;
            end;
        }
    }
    var
        Calc: Integer;
}

// local object: a data item tree with one trigger (Modify on the Head item), the report shape of its cells.
report 96967 "RX Rvw T Head Modify"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwTrg.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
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
            trigger OnAfterGetRecord()
            begin
                Head.Txt := 'RXRVWMOD';
                Head.Modify();
            end;
        }
    }
}

// local object: a data item tree with one trigger (Insert on the Head item), the report shape of its cells.
report 96968 "RX Rvw T Head Insert"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwTrg.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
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
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
            end;
        }
    }
    var
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree with one trigger (PreEmpty on the Line item), the report shape of its cells.
report 96969 "RX Rvw T Line PreEmpty"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwTrg.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                column(LineCol; Id) { }
                trigger OnPreDataItem()
                begin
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

// local object: a data item tree with one trigger (PreVar on the Line item), the report shape of its cells.
report 96970 "RX Rvw T Line PreVar"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwTrg.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                column(LineCol; Id) { }
                trigger OnPreDataItem()
                begin
                    Calc += 1;
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }
    var
        Calc: Integer;
}

// local object: a data item tree with one trigger (PostEmpty on the Line item), the report shape of its cells.
report 96971 "RX Rvw T Line PostEmpty"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwTrg.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                column(LineCol; Id) { }
                trigger OnPostDataItem()
                begin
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

// local object: a data item tree with one trigger (PostVar on the Line item), the report shape of its cells.
report 96972 "RX Rvw T Line PostVar"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwTrg.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                column(LineCol; Id) { }
                trigger OnPostDataItem()
                begin
                    Calc += 1;
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }
    var
        Calc: Integer;
}

// local object: a data item tree with one trigger (Modify on the Line item), the report shape of its cells.
report 96973 "RX Rvw T Line Modify"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwTrg.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                column(LineCol; Id) { }
                trigger OnAfterGetRecord()
                begin
                    Line.Txt := 'RXRVWMOD';
                    Line.Modify();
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

// local object: a data item tree with one trigger (Insert on the Line item), the report shape of its cells.
report 96974 "RX Rvw T Line Insert"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwTrg.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                column(LineCol; Id) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Line.Id);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }
    var
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree with one trigger (PreEmpty on the Note item), the report shape of its cells.
report 96975 "RX Rvw T Note PreEmpty"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwTrg.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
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
                trigger OnPreDataItem()
                begin
                end;
            }
        }
    }
}

// local object: a data item tree with one trigger (PreVar on the Note item), the report shape of its cells.
report 96976 "RX Rvw T Note PreVar"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwTrg.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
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
                trigger OnPreDataItem()
                begin
                    Calc += 1;
                end;
            }
        }
    }
    var
        Calc: Integer;
}

// local object: a data item tree with one trigger (PostEmpty on the Note item), the report shape of its cells.
report 96977 "RX Rvw T Note PostEmpty"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwTrg.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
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
                trigger OnPostDataItem()
                begin
                end;
            }
        }
    }
}

// local object: a data item tree with one trigger (PostVar on the Note item), the report shape of its cells.
report 96978 "RX Rvw T Note PostVar"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwTrg.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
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
                trigger OnPostDataItem()
                begin
                    Calc += 1;
                end;
            }
        }
    }
    var
        Calc: Integer;
}

// local object: a data item tree with one trigger (Modify on the Note item), the report shape of its cells.
report 96979 "RX Rvw T Note Modify"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwTrg.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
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
                trigger OnAfterGetRecord()
                begin
                    Head.Txt := 'RXRVWMOD';
                    Head.Modify();
                end;
            }
        }
    }
}

// local object: a data item tree with one trigger (Insert on the Note item), the report shape of its cells.
report 96987 "RX Rvw T Note Insert"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwTrg.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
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
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number);
                end;
            }
        }
    }
    var
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a report with one data item and a DefaultRenderingLayout, the report shape of its cells.
report 96947 "RX Rvw E Word"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Row; "RX Rvw Row") { column(RowId; Id) { } column(RowTxt; Txt) { } }
    }
    rendering
    {
        layout(L) { Type = Word; LayoutFile = './reports/html-email-body/RxRvwTmp.docx'; }
    }
}

// local object: a report with one data item and a DefaultRenderingLayout, the report shape of its cells.
report 96948 "RX Rvw E Rdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Row; "RX Rvw Row") { column(RowId; Id) { } column(RowTxt; Txt) { } }
    }
    rendering
    {
        layout(L) { Type = Word; LayoutFile = './reports/html-email-body/RxRvwTmp.docx'; }
        layout(R) { Type = RDLC; LayoutFile = './reports/html-email-body/RxRvwTmp.rdl'; }
    }
}
