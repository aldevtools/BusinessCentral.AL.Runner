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
