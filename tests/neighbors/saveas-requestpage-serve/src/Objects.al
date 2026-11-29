// A RunRequestPage of another report's variable from the SaveAs report's OnPreReport (issue 8486; corpus pull request 1687
// measures the cleared-then-used variable): the measured shape, and the reuse states it does not measure.
table 97220 "NBQ Row"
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

// A report whose request page has a field and no trigger.
report 97221 "NBQ Other Rpt"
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
        layout
        {
            area(Content)
            {
                field(NoteCtl; Note) { ApplicationArea = All; Caption = 'Note'; }
            }
        }
    }

    procedure Mark()
    begin
        Note := 'used';
    end;

    var
        Note: Text[30];
}

// Holds a variable of that report. Mode 1: cleared, then used (the measured shape). Mode 2: also given a RunRequestPage
// before the SaveAs, not cleared. Mode 3: run with RunModal before the SaveAs, not cleared.
codeunit 97222 "NBQ Holder"
{
    SingleInstance = true;

    var
        Other: Report "NBQ Other Rpt";
        HandlerFails: Boolean;

    procedure Prepare(Mode: Integer)
    var
        Params: Text;
    begin
        Clear(Other);
        Other.Mark();
        HandlerFails := false;
        case Mode of
            2:
                Params := Other.RunRequestPage();
            3:
                begin
                    Other.UseRequestPage(false);
                    Other.RunModal();
                end;
        end;
        HandlerFails := true;
    end;

    procedure GetHandlerFails(): Boolean
    begin
        exit(HandlerFails);
    end;

    procedure OpenPage()
    var
        Params: Text;
    begin
        Params := Other.RunRequestPage();
    end;
}

// The measured Word shape, whose OnPreReport runs the held report's request page.
report 97223 "NBQ Word Rpt"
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
            LayoutFile = './src/NbqWord.docx';
        }
    }

    trigger OnPreReport()
    var
        Holder: Codeunit "NBQ Holder";
    begin
        Holder.OpenPage();
    end;
}
