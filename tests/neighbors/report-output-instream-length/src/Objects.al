table 77200 "NB SL Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
        field(3; Other; Blob) { }
        field(4; Doc; Media) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

report 77201 "NB SL Word"
{
    UsageCategory = None;
    DefaultRenderingLayout = WordOne;
    dataset { dataitem(T; "NB SL Row") { column(Id; Id) { } } }
    rendering { layout(WordOne) { Type = Word; LayoutFile = 'NbSlWord.docx'; } }
}

report 77202 "NB SL Excel"
{
    UsageCategory = None;
    DefaultRenderingLayout = ExcelOne;
    dataset { dataitem(T; "NB SL Row") { column(Id; Id) { } } }
    rendering { layout(ExcelOne) { Type = Excel; LayoutFile = 'NbSlExcel.xlsx'; } }
}

codeunit 77203 "NB SL Receiver"
{
    procedure ByValue(InS: InStream): Text
    begin
        exit(Format(InS.Length() = 0) + '|' + Format(InS.Length() > 0));
    end;

    procedure ByVar(var InS: InStream): Text
    begin
        exit(Format(InS.Length() = 0) + '|' + Format(InS.Length() > 0));
    end;
}
