// A RunRequestPage of another report's variable from the SaveAs report's OnPreReport (issue 8486; corpus pull request 1687
// measures the cleared-then-used variable): the measured shape, and one test for each fact it changes. The statement form
// and Xml are measured too (the _SixCallForms cells); the others are not.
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

// Holds a variable of each other report. Prepare's mode 1: cleared, then used (the measured shape). Mode 2: also given a
// RunRequestPage before the SaveAs, not cleared. Mode 3: run with RunModal before the SaveAs, not cleared. Mode 4: cleared,
// used, then UseRequestPage(false). Mode 5: cleared, used, then SetTableView. Which picks the other report: 1 "NBQ Other
// Rpt", 2 one that is not processing-only, 3 one with SaveValues. The handler answers with OK (0), its error Q1 (1) or
// Cancel (2); the trigger error Q2 comes right after the request page (1) or from OnPostReport (2).
codeunit 97222 "NBQ Holder"
{
    SingleInstance = true;

    var
        Other: Report "NBQ Other Rpt";
        PlainOther: Report "NBQ Plain Other Rpt";
        SavingOther: Report "NBQ Saving Other Rpt";
        Which: Integer;
        HandlerMode: Integer;
        TriggerError: Integer;

    procedure Prepare(Mode: Integer; NewWhich: Integer; NewHandlerMode: Integer; NewTriggerError: Integer)
    var
        Int: Record Integer;
        Params: Text;
    begin
        Clear(Other);
        Clear(PlainOther);
        Clear(SavingOther);
        Other.Mark();
        PlainOther.Mark();
        SavingOther.Mark();
        Which := NewWhich;
        HandlerMode := 0;
        TriggerError := 0;
        case Mode of
            2:
                Params := Other.RunRequestPage();
            3:
                begin
                    Other.UseRequestPage(false);
                    Other.RunModal();
                end;
            4:
                Other.UseRequestPage(false);
            5:
                begin
                    Int.SetRange(Number, 1, 2);
                    Other.SetTableView(Int);
                end;
        end;
        HandlerMode := NewHandlerMode;
        TriggerError := NewTriggerError;
    end;

    procedure GetHandlerMode(): Integer
    begin
        exit(HandlerMode);
    end;

    procedure OpenPage()
    var
        Params: Text;
    begin
        case Which of
            2:
                Params := PlainOther.RunRequestPage();
            3:
                Params := SavingOther.RunRequestPage();
            else
                Params := Other.RunRequestPage();
        end;
        if TriggerError = 1 then
            Error('Q2');
    end;

    procedure PostReport()
    begin
        if TriggerError = 2 then
            Error('Q2');
    end;
}

// "NBQ Other Rpt" but not processing-only.
report 97225 "NBQ Plain Other Rpt"
{
    UsageCategory = None;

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

// "NBQ Other Rpt" with SaveValues.
report 97226 "NBQ Saving Other Rpt"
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
        SaveValues = true;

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

    trigger OnPostReport()
    var
        Holder: Codeunit "NBQ Holder";
    begin
        Holder.PostReport();
    end;
}

// The measured Word shape with a report extension that only adds a column.
report 97227 "NBQ Word Ext Rpt"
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
            LayoutFile = './src/NbqWordExt.docx';
        }
    }

    trigger OnPreReport()
    var
        Holder: Codeunit "NBQ Holder";
    begin
        Holder.OpenPage();
    end;
}

reportextension 97228 "NBQ Word Col Ext" extends "NBQ Word Ext Rpt"
{
    dataset
    {
        add(Int)
        {
            column(M; Number) { }
        }
    }
}
