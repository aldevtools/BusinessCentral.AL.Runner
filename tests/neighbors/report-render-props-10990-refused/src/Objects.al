table 97680 "NBR Buffer"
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

codeunit 97660 "NBR Seen"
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

report 97663 "NBR PaperSource"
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

report 97664 "NBR PdfFont"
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

report 97665 "NBR Base Rdlc"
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

reportextension 97666 "NBR Ext Rdlc" extends "NBR Base Rdlc"
{
    RDLCLayout = './NbrLayout.rdlc';
}

report 97667 "NBR Base Word"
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

reportextension 97668 "NBR Ext Word" extends "NBR Base Word"
{
    WordLayout = './NbrLayout.docx';
}

report 97669 "NBR Base Plain"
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

report 97671 "NBR Base Rdlc Code"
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

reportextension 97672 "NBR Ext Rdlc Code" extends "NBR Base Rdlc Code"
{
    RDLCLayout = './NbrLayout.rdlc';

    trigger OnPreReport()
    var
        Seen: Codeunit "NBR Seen";
    begin
        Seen.SetPosted();
    end;
}

report 97673 "NBR Base Word Code"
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

reportextension 97674 "NBR Ext Word Code" extends "NBR Base Word Code"
{
    WordLayout = './NbrLayout.docx';

    trigger OnPreReport()
    var
        Seen: Codeunit "NBR Seen";
    begin
        Seen.SetPosted();
    end;
}

