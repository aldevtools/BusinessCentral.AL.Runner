// Review round 9: bases of the Preview neighbors with a layout property of an extension in another app.

report 50432 "RLN R9 TwoWordDef"
{
    DefaultRenderingLayout = W1;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
    rendering { layout(W1) { Type = Word; LayoutFile = './l/b432.docx'; } }
}

report 50433 "RLN R9 TwoOwnRdlc"
{
    RDLCLayout = './l/b433.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

report 50434 "RLN R9 Triple"
{
    RDLCLayout = './l/b434.rdlc';
    WordLayout = './l/b434.docx';
    ExcelLayout = './l/b434.xlsx';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

report 50435 "RLN R9 RdlcExcel"
{
    RDLCLayout = './l/b435.rdlc';
    ExcelLayout = './l/b435.xlsx';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

report 50436 "RLN R9 WordExcel"
{
    WordLayout = './l/b436.docx';
    ExcelLayout = './l/b436.xlsx';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}
