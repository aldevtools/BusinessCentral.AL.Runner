// Neighbors of the report properties that only change how a report renders (issue 10990). Every report has one data item
// over Integer with one column.
table 97620 "NBR Buffer"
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

codeunit 97600 "NBR Seen"
{
    SingleInstance = true;

    var
        Posted: Boolean;

    procedure SetPosted()
    begin
        Posted := true;
    end;

    procedure WasPosted(): Boolean
    begin
        exit(Posted);
    end;

    procedure Reset()
    begin
        Posted := false;
    end;
}

// EnableExternalImages = true on a report that renders.
report 97601 "NBR ExtImg Renders"
{
    UsageCategory = None;
    UseRequestPage = false;
    EnableExternalImages = true;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(NumCol; Number) { }
        }
    }
}

// EnableExternalImages = true on a processing-only report.
report 97602 "NBR ExtImg Processing"
{
    UsageCategory = None;
    UseRequestPage = false;
    ProcessingOnly = true;
    EnableExternalImages = true;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));

            trigger OnAfterGetRecord()
            var
                Seen: Codeunit "NBR Seen";
            begin
                Seen.SetPosted();
            end;
        }
    }
}

// Properties that stay refused: no corpus case runs a report that declares them.
report 97603 "NBR PaperSource"
{
    UsageCategory = None;
    UseRequestPage = false;
    PaperSourceFirstPage = Upper;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(NumCol; Number) { }
        }
    }
}

report 97604 "NBR PdfFont"
{
    UsageCategory = None;
    UseRequestPage = false;
    PdfFontEmbedding = Yes;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(NumCol; Number) { }
        }
    }
}

// A base report without a layout, and extensions that add a layout by the legacy properties.
report 97605 "NBR Base Rdlc"
{
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(NumCol; Number) { }
        }
    }
}

reportextension 97606 "NBR Ext Rdlc" extends "NBR Base Rdlc"
{
    RDLCLayout = './NbrLayout.rdlc';
}

report 97607 "NBR Base Word"
{
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(NumCol; Number) { }
        }
    }
}

reportextension 97608 "NBR Ext Word" extends "NBR Base Word"
{
    WordLayout = './NbrLayout.docx';
}

// Control: no extension.
report 97609 "NBR Base Plain"
{
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(NumCol; Number) { }
        }
    }
}

// An extension with code that also sets a layout property.
report 97611 "NBR Base Rdlc Code"
{
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(NumCol; Number) { }
        }
    }
}

reportextension 97612 "NBR Ext Rdlc Code" extends "NBR Base Rdlc Code"
{
    RDLCLayout = './NbrLayout.rdlc';

    trigger OnPreReport()
    var
        Seen: Codeunit "NBR Seen";
    begin
        Seen.SetPosted();
    end;
}

report 97613 "NBR Base Word Code"
{
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(NumCol; Number) { }
        }
    }
}

reportextension 97614 "NBR Ext Word Code" extends "NBR Base Word Code"
{
    WordLayout = './NbrLayout.docx';

    trigger OnPreReport()
    var
        Seen: Codeunit "NBR Seen";
    begin
        Seen.SetPosted();
    end;
}
