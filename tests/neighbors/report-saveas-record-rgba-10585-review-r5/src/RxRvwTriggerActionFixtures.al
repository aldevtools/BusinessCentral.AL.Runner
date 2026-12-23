// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-report-triggers
// Scope: in-scope
// Fixtures used: used by test codeunit 97192 (RXRvwTriggerActionTests.Codeunit.al); tables and RX Rvw Lib of RxRvwFixtures.al; table 96988 and
//   codeunit 96989 of RxRvwTriggerFixtures.al; layouts RxRvwAct01 - RxRvwAct34
// Facts: the data item trees of RxRvwTriggerFixtures.al with triggers that delete, raise an error, call CurrReport.Skip, Break or Quit, commit, or
//   write rows a later item reads (al-runner issue 10585). Every item marks each record it reaches, unless the report names all nine triggers.
// BC versions: 27 - 29

// local object: a data item tree whose item triggers do what the cell DelHead names.
report 97041 "RX Rvw U DelHead"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
                Head.Delete();
                Mark_.Mark(Head.Id + 100);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell ErrHead names.
report 97042 "RX Rvw U ErrHead"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
                Error('RXRVWBOOM');
                Mark_.Mark(Head.Id + 100);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell SkipHead names.
report 97043 "RX Rvw U SkipHead"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
                Head.Txt := 'RXRVWMOD';
                Head.Modify();
                CurrReport.Skip();
                Mark_.Mark(Head.Id + 100);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell BreakHead names.
report 97044 "RX Rvw U BreakHead"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
                CurrReport.Break();
                Mark_.Mark(Head.Id + 100);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell QuitHead names.
report 97045 "RX Rvw U QuitHead"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
                CurrReport.Quit();
                Mark_.Mark(Head.Id + 100);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell DelLine names.
report 97046 "RX Rvw U DelLine"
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
                    Mark_.Mark(Line.Id + 10);
                    Line.Delete();
                    Mark_.Mark(Line.Id + 10 + 100);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell ErrLine names.
report 97047 "RX Rvw U ErrLine"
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
                    Mark_.Mark(Line.Id + 10);
                    Error('RXRVWBOOM');
                    Mark_.Mark(Line.Id + 10 + 100);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell SkipLine names.
report 97048 "RX Rvw U SkipLine"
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
                    Mark_.Mark(Line.Id + 10);
                    CurrReport.Skip();
                    Mark_.Mark(Line.Id + 10 + 100);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell BreakLine names.
report 97049 "RX Rvw U BreakLine"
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
                    Mark_.Mark(Line.Id + 10);
                    CurrReport.Break();
                    Mark_.Mark(Line.Id + 10 + 100);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell QuitLine names.
report 97050 "RX Rvw U QuitLine"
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
                    Mark_.Mark(Line.Id + 10);
                    CurrReport.Quit();
                    Mark_.Mark(Line.Id + 10 + 100);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell DelNote names.
report 97051 "RX Rvw U DelNote"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                    Head.Delete();
                    Mark_.Mark(Note.Number + 20 + 100);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell ErrNote names.
report 97052 "RX Rvw U ErrNote"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                    Error('RXRVWBOOM');
                    Mark_.Mark(Note.Number + 20 + 100);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell SkipNote names.
report 97053 "RX Rvw U SkipNote"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                    CurrReport.Skip();
                    Mark_.Mark(Note.Number + 20 + 100);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell BreakNote names.
report 97054 "RX Rvw U BreakNote"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                    CurrReport.Break();
                    Mark_.Mark(Note.Number + 20 + 100);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell QuitNote names.
report 97055 "RX Rvw U QuitNote"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                    CurrReport.Quit();
                    Mark_.Mark(Note.Number + 20 + 100);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell ErrPreHead names.
report 97056 "RX Rvw U ErrPreHead"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnPreDataItem()
            begin
                Error('RXRVWBOOM');
            end;
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell ErrPostHead names.
report 97057 "RX Rvw U ErrPostHead"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
            end;
            trigger OnPostDataItem()
            begin
                Error('RXRVWBOOM');
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell BreakPreHead names.
report 97058 "RX Rvw U BreakPreHead"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnPreDataItem()
            begin
                Mark_.Mark(80);
                CurrReport.Break();
                Mark_.Mark(180);
            end;
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell BreakPreLine names.
report 97059 "RX Rvw U BreakPreLine"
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
                    Mark_.Mark(81);
                    CurrReport.Break();
                    Mark_.Mark(181);
                end;
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell QuitPreHead names.
report 97060 "RX Rvw U QuitPreHead"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnPreDataItem()
            begin
                Mark_.Mark(80);
                CurrReport.Quit();
                Mark_.Mark(180);
            end;
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell QuitPostHead names.
report 97061 "RX Rvw U QuitPostHead"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
            end;
            trigger OnPostDataItem()
            begin
                Mark_.Mark(90);
                CurrReport.Quit();
                Mark_.Mark(190);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell CommitHead names.
report 97062 "RX Rvw U CommitHead"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
                Commit();
                Mark_.Mark(Head.Id + 100);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell CommitLine names.
report 97063 "RX Rvw U CommitLine"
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
                    Mark_.Mark(Line.Id + 10);
                    Commit();
                    Mark_.Mark(Line.Id + 10 + 100);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell CommitErrHead names.
report 97064 "RX Rvw U CommitErrHead"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
                Head.Txt := 'RXRVWMOD';
                Head.Modify();
                Commit();
                Error('RXRVWBOOM');
                Mark_.Mark(Head.Id + 100);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell ModErrHead names.
report 97065 "RX Rvw U ModErrHead"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
                Head.Txt := 'RXRVWMOD';
                Head.Modify();
                Error('RXRVWBOOM');
                Mark_.Mark(Head.Id + 100);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell HeadDelsKids names.
report 97066 "RX Rvw U HeadDelsKids"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
                Kid.SetRange(Ref, Head.Id);
                Kid.DeleteAll();
                Mark_.Mark(Head.Id + 100);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell HeadInsKid names.
report 97067 "RX Rvw U HeadInsKid"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
                Kid.Init();
                Kid.Id := Head.Id + 50;
                Kid.Ref := Head.Id;
                Kid.Txt := 'RXRVWNEW';
                Kid.Insert();
                Mark_.Mark(Head.Id + 100);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell HeadModKids names.
report 97068 "RX Rvw U HeadModKids"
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
                    Mark_.Mark(Line.Id + 10);
                    if Line.Txt = 'RXRVWCHG' then
                        Mark_.Mark(Line.Id + 10 + 500);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
                Kid.SetRange(Ref, Head.Id);
                Kid.ModifyAll(Txt, 'RXRVWCHG');
                Mark_.Mark(Head.Id + 100);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell HeadDelsNext names.
report 97069 "RX Rvw U HeadDelsNext"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
                if Other.Get(Head.Id + 1) then
                    Other.Delete();
                Mark_.Mark(Head.Id + 100);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell HeadInsNext names.
report 97070 "RX Rvw U HeadInsNext"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
                if Head.Id = 1 then begin
                    Other.Init();
                    Other.Id := 3;
                    Other.Insert();
                end;
                Mark_.Mark(Head.Id + 100);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell HeadPreInsHead names.
report 97071 "RX Rvw U HeadPreInsHead"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnPreDataItem()
            begin
                Other.Init();
                Other.Id := 3;
                Other.Insert();
            end;
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell LineModHead names.
report 97072 "RX Rvw U LineModHead"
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
                    Mark_.Mark(Line.Id + 10);
                    Head.Txt := 'RXRVWMOD';
                    Head.Modify();
                    Mark_.Mark(Line.Id + 10 + 100);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell HeadPostInsKid names.
report 97073 "RX Rvw U HeadPostInsKid"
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
                    Mark_.Mark(Line.Id + 10);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(Note.Number + 20);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(Head.Id);
            end;
            trigger OnPostDataItem()
            begin
                Kid.Init();
                Kid.Id := 60;
                Kid.Ref := 1;
                Kid.Insert();
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}

// local object: a data item tree whose item triggers do what the cell AllTriggers names.
report 97074 "RX Rvw U AllTriggers"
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
                    Mark_.Mark(81);
                end;
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(31);
                end;
                trigger OnPostDataItem()
                begin
                    Mark_.Mark(91);
                end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnPreDataItem()
                begin
                    Mark_.Mark(82);
                end;
                trigger OnAfterGetRecord()
                begin
                    Mark_.Mark(32);
                end;
                trigger OnPostDataItem()
                begin
                    Mark_.Mark(92);
                end;
            }
            trigger OnPreDataItem()
            begin
                Mark_.Mark(80);
            end;
            trigger OnAfterGetRecord()
            begin
                Mark_.Mark(30);
            end;
            trigger OnPostDataItem()
            begin
                Mark_.Mark(90);
            end;
        }
    }

    var
        Other: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        Mark_: Codeunit "RX Rvw Trg Mark";
}
