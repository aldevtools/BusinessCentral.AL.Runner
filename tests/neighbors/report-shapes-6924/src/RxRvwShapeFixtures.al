// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-report-object
// Scope: in-scope
// Fixtures used: used by test codeunit 84873 (RXRvwShapeTests.Codeunit.al); tables RX Rvw Row and RX Rvw Kid of RxRvwFixtures.al; layouts
//   RxRvwShp01 - RxRvwShp30
// Facts: the data item tree of RX Rvw Fan Legacy (a top item on RX Rvw Row, below it an item on RX Rvw Kid linked by Ref = field(Id) and an item
//   on Integer with Number 1), each report with one more property, and three reports with many of them together (al-runner issue 6924). Every
//   Word layout is a copy of RxRvwStatic03.docx: only static text with rgba(1,2,3,1), rgba(4,5,6,0.5), rgba(7, 8, 9, 1.0) and rgb(1, 2, 3).
// BC versions: 27 - 29

// local object: the top item states a view with only a sorting; the declaration of the report is what the tests check.
report 84843 "RX Rvw S HeadSort"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp01.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            DataItemTableView = sorting(Id);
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

// local object: the top item states a view with a sorting and a where that matches row 1 of 2; the declaration of the report is what the tests check.
report 84844 "RX Rvw S HeadSortWhere"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp02.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            DataItemTableView = sorting(Id) where(Alt = const(101));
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

// local object: the linked item also states a view with only a sorting; the declaration of the report is what the tests check.
report 84845 "RX Rvw S LineSort"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp03.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                DataItemTableView = sorting(Id);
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

// local object: the linked item also states a view with a sorting and a where that matches child 1 of 2; the declaration of the report is what the tests check.
report 84846 "RX Rvw S LineSortWhere"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp04.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                DataItemTableView = sorting(Id) where(Ref2 = const(101));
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

// local object: an item two levels down states a link, a DataItemLinkReference and a view; the declaration of the report is what the tests check.
report 84847 "RX Rvw S LineRefSort"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp05.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Mid; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(MidCol; Number) { }
                dataitem(Line; "RX Rvw Kid")
                {
                    DataItemLink = Ref = field(Id);
                    DataItemLinkReference = Head;
                    DataItemTableView = sorting(Id);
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
}

// local object: the Integer item states only a sorting and OnPreDataItem calls Break; the declaration of the report is what the tests check.
report 84848 "RX Rvw S IntSortPreBreak"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp06.docx';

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
                DataItemTableView = sorting(Number);
                column(NoteCol; Number) { }
                trigger OnPreDataItem()
                begin
                    CurrReport.Break();
                end;
            }
        }
    }
}

// local object: the Integer item states only a sorting and OnPreDataItem sets the range 1..2; the declaration of the report is what the tests check.
report 84849 "RX Rvw S IntSortPreRange"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp07.docx';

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
                DataItemTableView = sorting(Number);
                column(NoteCol; Number) { }
                trigger OnPreDataItem()
                begin
                    SetRange(Number, 1, 2);
                end;
            }
        }
    }
}

// local object: the Integer item states only a sorting and OnPreDataItem sets the range 1..0; the declaration of the report is what the tests check.
report 84850 "RX Rvw S IntSortPreNoRow"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp08.docx';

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
                DataItemTableView = sorting(Number);
                column(NoteCol; Number) { }
                trigger OnPreDataItem()
                begin
                    SetRange(Number, 1, 0);
                end;
            }
        }
    }
}

// local object: the Integer item states only a sorting, OnPreDataItem sets the range 1..9 and OnAfterGetRecord calls Break at 3; the declaration of the report is what the tests check.
report 84851 "RX Rvw S IntSortGetBreak"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp09.docx';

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
                DataItemTableView = sorting(Number);
                column(NoteCol; Number) { }
                trigger OnPreDataItem()
                begin
                    SetRange(Number, 1, 9);
                end;
                trigger OnAfterGetRecord()
                begin
                    if Number = 3 then
                        CurrReport.Break();
                end;
            }
        }
    }
}

// local object: the Integer item states filter(1 ..) and OnPreDataItem calls Break; the declaration of the report is what the tests check.
report 84852 "RX Rvw S IntFromPreBreak"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp10.docx';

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
                DataItemTableView = sorting(Number) where(Number = filter(1 ..));
                column(NoteCol; Number) { }
                trigger OnPreDataItem()
                begin
                    CurrReport.Break();
                end;
            }
        }
    }
}

// local object: the Integer item states filter(1 ..) and OnPreDataItem sets the range 1..2; the declaration of the report is what the tests check.
report 84853 "RX Rvw S IntFromPreRange"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp11.docx';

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
                DataItemTableView = sorting(Number) where(Number = filter(1 ..));
                column(NoteCol; Number) { }
                trigger OnPreDataItem()
                begin
                    SetRange(Number, 1, 2);
                end;
            }
        }
    }
}

// local object: the Integer item states filter(1 ..) and OnAfterGetRecord calls Break at 3; the declaration of the report is what the tests check.
report 84854 "RX Rvw S IntFromGetBreak"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp12.docx';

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
                DataItemTableView = sorting(Number) where(Number = filter(1 ..));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    if Number = 3 then
                        CurrReport.Break();
                end;
            }
        }
    }
}

// local object: the Integer item states filter(1 ..) and OnAfterGetRecord calls Break at 1; the declaration of the report is what the tests check.
report 84855 "RX Rvw S IntFromGetBreakAt1"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp13.docx';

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
                DataItemTableView = sorting(Number) where(Number = filter(1 ..));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    if Number = 1 then
                        CurrReport.Break();
                end;
            }
        }
    }
}

// local object: the report does not state UseRequestPage and has no request page; the declaration of the report is what the tests check.
report 84856 "RX Rvw S NoUrp"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp14.docx';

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
        }
    }
}

// local object: the report states UseRequestPage = true and has no request page; the declaration of the report is what the tests check.
report 84857 "RX Rvw S UrpTrue"
{
    UsageCategory = None;
    UseRequestPage = true;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp15.docx';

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
        }
    }
}

// local object: the report does not state UseRequestPage and has a request page with SaveValues and one field; the declaration of the report is what the tests check.
report 84858 "RX Rvw S NoUrpPage"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp16.docx';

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
        }
    }

    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                field(ShowFld; Show)
                {
                    ApplicationArea = All;
                    Caption = 'Show';
                    ToolTip = 'Specifies a value the report does not read.';
                }
            }
        }
    }

    var
        Show: Boolean;
}

// local object: the report states UseRequestPage = false and has a request page with SaveValues and one field; the declaration of the report is what the tests check.
report 84859 "RX Rvw S UrpFalsePage"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp17.docx';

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
        }
    }

    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                field(ShowFld; Show)
                {
                    ApplicationArea = All;
                    Caption = 'Show';
                    ToolTip = 'Specifies a value the report does not read.';
                }
            }
        }
    }

    var
        Show: Boolean;
}

// local object: the top item states RequestFilterFields and RequestFilterHeading; the declaration of the report is what the tests check.
report 84860 "RX Rvw S HeadReqFilter"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp18.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            RequestFilterFields = Id;
            RequestFilterHeading = 'Row';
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

// local object: the report has a labels block with two labels; the declaration of the report is what the tests check.
report 84861 "RX Rvw S Labels"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp19.docx';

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
        }
    }

    labels
    {
        LblOne = 'RXRVWLBL1';
        LblTwo = 'RXRVWLBL2', Comment = 'RX';
    }
}

// local object: the report has an empty labels block; the declaration of the report is what the tests check.
report 84862 "RX Rvw S LabelsEmpty"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp20.docx';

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
        }
    }

    labels
    {
    }
}

// local object: a column of the top item states IncludeCaption; the declaration of the report is what the tests check.
report 84863 "RX Rvw S IncludeCaption"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp21.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { IncludeCaption = true; }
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

// local object: the report states WordMergeDataItem = Head; the declaration of the report is what the tests check.
report 84864 "RX Rvw S MergeItem"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp22.docx';
    WordMergeDataItem = Head;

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
        }
    }
}

// local object: the report states Caption, PreviewMode = PrintLayout and EnableHyperlinks; the declaration of the report is what the tests check.
report 84865 "RX Rvw S PreviewLinks"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp23.docx';
    Caption = 'RX Rvw order';
    EnableHyperlinks = true;
    PreviewMode = PrintLayout;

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
        }
    }
}

// local object: the report has an OnInitReport trigger; the declaration of the report is what the tests check.
report 84866 "RX Rvw S InitReport"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp24.docx';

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
        }
    }

    trigger OnInitReport()
    begin
        Started := true;
    end;

    var
        Started: Boolean;
}

// local object: OnAfterGetRecord of the top item sets CurrReport.Language; the declaration of the report is what the tests check.
report 84867 "RX Rvw S HeadLanguage"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp25.docx';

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
                CurrReport.Language := 1033;
            end;
        }
    }
}

// local object: one item inside another, the top item states a view with only a sorting; the declaration of the report is what the tests check.
report 84868 "RX Rvw S PcSort"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp26.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            DataItemTableView = sorting(Id);
            column(HeadCol; Id) { }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }
}

// local object: one item inside another, the top item states a view with a sorting and a where that matches row 1 of 2; the declaration of the report is what the tests check.
report 84869 "RX Rvw S PcSortWhere"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp27.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            DataItemTableView = sorting(Id) where(Alt = const(101));
            column(HeadCol; Id) { }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }
}

// local object: eight items with the properties of a purchase order together; the declaration of the report is what the tests check.
report 84870 "RX Rvw S Order"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp28.docx';
    Caption = 'RX Rvw order';
    EnableHyperlinks = true;
    PreviewMode = PrintLayout;
    WordMergeDataItem = Head;

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            DataItemTableView = sorting(Id) where(Alt = filter(101 ..));
            RequestFilterFields = Id, Alt;
            RequestFilterHeading = 'Row';
            column(HeadCol; Id) { }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                DataItemTableView = sorting(Id);
                column(LineCol; Id) { }
                trigger OnPreDataItem()
                begin
                    Line.SetFilter(Txt, '<>%1', '');
                end;
                trigger OnAfterGetRecord()
                begin
                    if Line.Txt = '' then
                        CurrReport.Skip();
                end;
            }
            dataitem(Totals; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(TotalsCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Calc += 1;
                end;
            }
            dataitem(Vat; Integer)
            {
                DataItemTableView = sorting(Number);
                column(VatCol; Number) { }
                trigger OnPreDataItem()
                begin
                    if Calc >= 0 then
                        CurrReport.Break();
                    SetRange(Number, 1, 2);
                end;
            }
            dataitem(VatLcy; Integer)
            {
                DataItemTableView = sorting(Number);
                column(VatLcyCol; Number) { }
                trigger OnPreDataItem()
                begin
                    if Calc >= 0 then
                        CurrReport.Break();
                    SetRange(Number, 1, 2);
                end;
            }
            dataitem(Prep; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = filter(1 ..));
                column(PrepCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    if Number = 1 then
                        CurrReport.Break();
                end;
            }
            dataitem(PrepVat; Integer)
            {
                DataItemTableView = sorting(Number);
                column(PrepVatCol; Number) { }
                trigger OnPreDataItem()
                begin
                    SetRange(Number, 1, 0);
                end;
            }
            dataitem(Letter; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(LetterCol; Number) { }
                trigger OnPreDataItem()
                begin
                    Calc += 1;
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Calc := 0;
                CurrReport.Language := 1033;
            end;
        }
    }

    labels
    {
    }

    trigger OnInitReport()
    begin
        Started := true;
    end;

    var
        Calc: Integer;
        Started: Boolean;
}

// local object: three levels and seven items with the properties of a reminder together, with a request page; the declaration of the report is what the tests check.
report 84871 "RX Rvw S Reminder"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp29.docx';
    Caption = 'RX Rvw reminder';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            DataItemTableView = sorting(Id);
            RequestFilterFields = Id;
            RequestFilterHeading = 'Row';
            column(HeadCol; Id) { }
            dataitem(Mid; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(MidCol; Number) { }
                dataitem(Dim; Integer)
                {
                    DataItemLinkReference = Head;
                    DataItemTableView = sorting(Number) where(Number = filter(1 ..));
                    column(DimCol; Number) { }
                    trigger OnPreDataItem()
                    begin
                        if Calc >= 0 then
                            CurrReport.Break();
                    end;
                }
                dataitem(Line; "RX Rvw Kid")
                {
                    DataItemLink = Ref = field(Id);
                    DataItemLinkReference = Head;
                    DataItemTableView = sorting(Id) where(Txt = filter(<> ''));
                    column(LineCol; Id) { }
                }
                dataitem(Line2; "RX Rvw Kid")
                {
                    DataItemLink = Ref = field(Id);
                    DataItemLinkReference = Head;
                    DataItemTableView = sorting(Id);
                    column(Line2Col; Id) { }
                }
                dataitem(Vat; Integer)
                {
                    DataItemTableView = sorting(Number);
                    column(VatCol; Number) { }
                    trigger OnPreDataItem()
                    begin
                        SetRange(Number, 1, 0);
                    end;
                }
                dataitem(Letter; Integer)
                {
                    DataItemTableView = sorting(Number) where(Number = const(1));
                    column(LetterCol; Number) { }
                }
            }
            trigger OnAfterGetRecord()
            begin
                CurrReport.Language := 1033;
            end;
        }
    }

    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                field(ShowFld; Show)
                {
                    ApplicationArea = All;
                    Caption = 'Show';
                    ToolTip = 'Specifies a value the report does not read.';
                }
            }
        }
    }

    trigger OnInitReport()
    begin
        Started := true;
    end;

    var
        Calc: Integer;
        Show: Boolean;
        Started: Boolean;
}

// local object: one item inside another with the properties of an order reminder together; the declaration of the report is what the tests check.
report 84872 "RX Rvw S OrderReminder"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp30.docx';
    Caption = 'RX Rvw order';
    EnableHyperlinks = true;
    PreviewMode = PrintLayout;
    WordMergeDataItem = Head;

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            DataItemTableView = sorting(Id);
            RequestFilterFields = Id;
            RequestFilterHeading = 'Row';
            column(HeadCol; Id) { }
            dataitem(Letter; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(LetterCol; Number) { }
                trigger OnPreDataItem()
                begin
                    Calc += 1;
                end;
            }
            trigger OnAfterGetRecord()
            begin
                CurrReport.Language := 1033;
            end;
        }
    }

    labels
    {
    }

    trigger OnInitReport()
    begin
        Started := true;
    end;

    var
        Calc: Integer;
        Started: Boolean;
}

// local object: served shape InitInsert; the declaration of the report is what the tests check.
report 84874 "RX Rvw S InitInsert"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp31.docx';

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
        }
    }

    trigger OnInitReport()
    var
        Row: Record "RX Rvw Row";
    begin
        Row.Init();
        Row.Id := 1000;
        Row.Insert();
    end;
}

// local object: served shape PreInsert; the declaration of the report is what the tests check.
report 84875 "RX Rvw S PreInsert"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp32.docx';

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
        }
    }

    trigger OnPreReport()
    var
        Row: Record "RX Rvw Row";
    begin
        Row.Init();
        Row.Id := 1000;
        Row.Insert();
    end;
}

// local object: served shape PrintIfDetail; the declaration of the report is what the tests check.
report 84876 "RX Rvw S PrintIfDetail"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp33.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            PrintOnlyIfDetail = true;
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

// local object: served shape CalcFields; the declaration of the report is what the tests check.
report 84877 "RX Rvw S CalcFields"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp34.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            CalcFields = Cnt;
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

// local object: served shape PageOpen; the declaration of the report is what the tests check.
report 84878 "RX Rvw S PageOpen"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp35.docx';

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
        }
    }

    requestpage
    {
        layout { area(Content) { field(TextField; PageText) { ApplicationArea = All; } } }
        trigger OnOpenPage()
        begin
            PageText := 'open';
        end;
    }

    var
        PageText: Text;
}

// local object: refused shape, a rendering layout together with a view on the top item.
report 84879 "RX Rvw S RenderView"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp36.docx';
    DefaultRenderingLayout = Body;

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            DataItemTableView = sorting(Id);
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

    rendering
    {
        layout(Body) { Type = Word; LayoutFile = './reports/html-email-body/RxRvwShp36.docx'; }
    }
}

// local object: refused shape, an OnPostReport trigger.
report 84880 "RX Rvw S PostReport"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp37.docx';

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
        }
    }

    trigger OnPostReport()
    begin
        Done := true;
    end;

    var
        Done: Boolean;
}

// local object: refused shape, a request page trigger other than OnOpenPage.
report 84881 "RX Rvw S PageInit"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwShp38.docx';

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
        }
    }

    requestpage
    {
        layout { area(Content) { field(TextField; PageText) { ApplicationArea = All; } } }
        trigger OnInit()
        begin
            PageText := 'init';
        end;
    }

    var
        PageText: Text;
}
