// Base reports with a rendering section and extension layout properties; layout properties that name missing files.
report 97730 "NBR Rend Ext Rdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = NbrRend1;
    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(Number; Number) { }
        }
    }
    rendering
    {
        layout(NbrRend1) { Type = RDLC; LayoutFile = './src/NbrRend1.rdlc'; }
    }
}

reportextension 97730 "NBR Rend Ext Rdlc X" extends "NBR Rend Ext Rdlc"
{
    RDLCLayout = './src/NbrRendX1.rdlc';

    trigger OnPreReport()
    var
        Seen: Codeunit "NBR Seen";
    begin
    end;
}

report 97731 "NBR Rend Ext Two"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = NbrRend2;
    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(Number; Number) { }
        }
    }
    rendering
    {
        layout(NbrRend2) { Type = RDLC; LayoutFile = './src/NbrRend2.rdlc'; }
    }
}

reportextension 97731 "NBR Rend Ext Two X1" extends "NBR Rend Ext Two"
{
    RDLCLayout = './src/NbrRendX2.rdlc';

    trigger OnPreReport()
    var
        Seen: Codeunit "NBR Seen";
    begin
    end;
}

reportextension 97732 "NBR Rend Ext Two X2" extends "NBR Rend Ext Two"
{
    ExcelLayout = './src/NbrRendX3.xlsx';

    trigger OnPreReport()
    var
        Seen: Codeunit "NBR Seen";
    begin
    end;
}

report 97732 "NBR Missing Base Rdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    RDLCLayout = './src/NbrMissing1.rdlc';
    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(Number; Number) { }
        }
    }
}

report 97733 "NBR Missing Ext Rdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(Number; Number) { }
        }
    }
}

reportextension 97733 "NBR Missing Ext Rdlc X" extends "NBR Missing Ext Rdlc"
{
    RDLCLayout = './src/NbrMissing2.rdlc';

    trigger OnPreReport()
    var
        Seen: Codeunit "NBR Seen";
    begin
    end;
}

report 97734 "NBR Missing Ext Word"
{
    UsageCategory = None;
    UseRequestPage = false;
    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(Number; Number) { }
        }
    }
}

reportextension 97734 "NBR Missing Ext Word X" extends "NBR Missing Ext Word"
{
    WordLayout = './src/NbrMissing3.docx';

    trigger OnPreReport()
    var
        Seen: Codeunit "NBR Seen";
    begin
    end;
}
