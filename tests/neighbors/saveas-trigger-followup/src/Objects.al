// A RunRequestPage during a Report.SaveAs, on a report instance first used before the SaveAs, whose request page handler fails
// (issue 8486): another report ran during the run, which the cells do not measure, so main's refusal stays.
table 97200 "NBR Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Data; Blob) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

// A report with a request page; the test's request page handler fails (Error('literal')).
report 97201 "NBR Page Fails Rpt"
{
    UsageCategory = None;
    ProcessingOnly = true;

    dataset
    {
        dataitem(Int; Integer)
        {
            trigger OnPreDataItem()
            begin
                SetRange(Number, 1, 1);
            end;
        }
    }

    requestpage
    {
        trigger OnOpenPage()
        begin
        end;
    }

    procedure Touch()
    begin
    end;
}

// Holds a variable of that report, used first before the SaveAs.
codeunit 97202 "NBR Holder"
{
    SingleInstance = true;

    var
        Rep: Report "NBR Page Fails Rpt";

    procedure FirstUse()
    begin
        Rep.Touch();
    end;

    procedure OpenPage()
    begin
        Rep.RunRequestPage();
    end;

    procedure Fail()
    begin
        Error('R2');
    end;
}

// The measured Word shape, whose OnPreReport runs the held report's request page.
report 97203 "NBR Word Rpt"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Int; Integer)
        {
            column(N; Number) { }

            trigger OnPreDataItem()
            begin
                SetRange(Number, 1, 1);
            end;
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbrWord.docx';
        }
    }

    trigger OnPreReport()
    var
        Holder: Codeunit "NBR Holder";
    begin
        Holder.OpenPage();
    end;
}

// The measured Word shape with no other report: served on main and here alike (the control).
report 97205 "NBR Word Plain Rpt"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Int; Integer)
        {
            column(N; Number) { }

            trigger OnPreDataItem()
            begin
                SetRange(Number, 1, 1);
            end;
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbrWordPlain.docx';
        }
    }

    trigger OnPreReport()
    var
        Holder: Codeunit "NBR Holder";
    begin
        Holder.Fail();
    end;
}
