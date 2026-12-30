codeunit 50400 "RLN Log"
{
    SingleInstance = true;

    var
        Items: Text;

    procedure Add(Item: Text)
    begin
        if Items <> '' then
            Items += ',';
        Items += Item;
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Items;
        Items := '';
        exit(Result);
    end;
}

report 50401 "RLN Two Layouts"
{
    DefaultLayout = RDLC;
    RDLCLayout = './l/o3.rdlc';
    WordLayout = './l/o3.docx';

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(Number; Number) { }

            trigger OnAfterGetRecord()
            begin
                Log.Add('Row');
            end;
        }
    }
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(Opt; Opt) { ApplicationArea = All; }
            }
        }
    }

    trigger OnPreReport()
    begin
        Log.Add('Pre' + Format(Opt, 0, 9));
    end;

    var
        Log: Codeunit "RLN Log";
        Opt: Integer;
}

// A report without a layout, extended by another app with a rendering layout only.
report 50402 "RLN Other Rend"
{
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

// DefaultLayout without a layout file, extended by another app with a rendering layout: the cells of Preview are of one app.
report 50403 "RLN Other NoFile"
{
    DefaultLayout = RDLC;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

// Review round 6: reports that another app extends with a layout property. DefaultLayout without a layout file.
report 50411 "RLN DR ExtRdlc"
{
    DefaultLayout = RDLC;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

report 50412 "RLN DR ExtWord"
{
    DefaultLayout = RDLC;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

report 50413 "RLN DR ExtExcel"
{
    DefaultLayout = RDLC;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

report 50414 "RLN DW ExtRdlc"
{
    DefaultLayout = Word;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

report 50415 "RLN DW ExtWord"
{
    DefaultLayout = Word;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

report 50416 "RLN DW ExtExcel"
{
    DefaultLayout = Word;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

report 50417 "RLN No ExtRdlc"
{
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

report 50418 "RLN Excel ExtRdlc"
{
    DefaultLayout = Excel;
    ExcelLayout = './l/b418.xlsx';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

// A rendering default of type RDLC or Word, extended by another app with a layout property (review round 7).
report 50420 "RLN RR ExtRdlc"
{
    DefaultRenderingLayout = R1;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
    rendering { layout(R1) { Type = RDLC; LayoutFile = './l/b420.rdlc'; } }
}

report 50421 "RLN RR ExtWord"
{
    DefaultRenderingLayout = R1;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
    rendering { layout(R1) { Type = RDLC; LayoutFile = './l/b421.rdlc'; } }
}

report 50422 "RLN RR ExtExcel"
{
    DefaultRenderingLayout = R1;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
    rendering { layout(R1) { Type = RDLC; LayoutFile = './l/b422.rdlc'; } }
}

report 50423 "RLN RW ExtRdlc"
{
    DefaultRenderingLayout = W1;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
    rendering { layout(W1) { Type = Word; LayoutFile = './l/b423.docx'; } }
}

report 50424 "RLN RW ExtWord"
{
    DefaultRenderingLayout = W1;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
    rendering { layout(W1) { Type = Word; LayoutFile = './l/b424.docx'; } }
}

report 50425 "RLN RW ExtExcel"
{
    DefaultRenderingLayout = W1;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
    rendering { layout(W1) { Type = Word; LayoutFile = './l/b425.docx'; } }
}

// Declarations no cell has with a layout property of another app: the run keeps main's answer.
report 50426 "RLN DW OwnRdlc"
{
    DefaultLayout = Word;
    RDLCLayout = './l/b426.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

report 50427 "RLN DR OwnWord"
{
    DefaultLayout = RDLC;
    WordLayout = './l/b427.docx';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

// A layout property of another kind from an extension in the report's own app, beside one of another app: no cell.
report 50428 "RLN RW SameRdlc"
{
    DefaultRenderingLayout = W1;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
    rendering { layout(W1) { Type = Word; LayoutFile = './l/b428.docx'; } }
}

reportextension 50430 "s RLN RW SameRdlc" extends "RLN RW SameRdlc" { RDLCLayout = './l/s428.rdlc'; }

report 50429 "RLN RR SameWord"
{
    DefaultRenderingLayout = R1;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
    rendering { layout(R1) { Type = RDLC; LayoutFile = './l/b429.rdlc'; } }
}

reportextension 50431 "s RLN RR SameWord" extends "RLN RR SameWord" { WordLayout = './l/s429.docx'; }

// The base report of another app, as the document reports of the Base Application: a request page with SaveValues, a rendering
// section with several layouts, a Word default.
report 50400 "RLN Other App"
{
    DefaultRenderingLayout = W1;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(Number; Number) { }

            trigger OnAfterGetRecord()
            begin
                Log.Add('Row');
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
                field(Opt; Opt) { ApplicationArea = All; }
            }
        }
    }
    rendering
    {
        layout(W1) { Type = Word; LayoutFile = './l/o1.docx'; }
        layout(W2) { Type = Word; LayoutFile = './l/o2.docx'; }
        layout(R1) { Type = RDLC; LayoutFile = './l/o1.rdlc'; }
    }

    trigger OnPreReport()
    begin
        Log.Add('Pre' + Format(Opt, 0, 9));
    end;

    var
        Log: Codeunit "RLN Log";
        Opt: Integer;
}
