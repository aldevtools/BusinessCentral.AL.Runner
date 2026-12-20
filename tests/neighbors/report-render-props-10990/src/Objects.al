table 97620 "NBR Buffer"
{
    DataClassification = SystemMetadata;
    fields { field(1; Code; Code[20]) { } field(2; Data; Blob) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

codeunit 97600 "NBR Seen"
{
    SingleInstance = true;
    var Log: Text;
    procedure Add(What: Text) begin Log += What + ','; end;
    procedure Reset() begin Log := ''; end;
    procedure Text(): Text begin exit(Log); end;
}

report 97601 "NBR None Ext Rdlc Only"
{
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(NumCol; Number) { }
            trigger OnAfterGetRecord() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Row'); end;
        }
    }
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Pre'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Post'); end;
}

reportextension 97701 "NBR None Ext Rdlc Only X1" extends "NBR None Ext Rdlc Only"
{
    RDLCLayout = './NbrLayout1.rdlc';

}

report 97602 "NBR None Ext Rdlc Trig"
{
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(NumCol; Number) { }
            trigger OnAfterGetRecord() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Row'); end;
        }
    }
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Pre'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Post'); end;
}

reportextension 97702 "NBR None Ext Rdlc Trig X1" extends "NBR None Ext Rdlc Trig"
{
    RDLCLayout = './NbrLayout2.rdlc';

    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPre-None Ext Rdlc Trig X1'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPost-None Ext Rdlc Trig X1'); end;
}

report 97603 "NBR None Ext Word Trig"
{
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(NumCol; Number) { }
            trigger OnAfterGetRecord() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Row'); end;
        }
    }
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Pre'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Post'); end;
}

reportextension 97703 "NBR None Ext Word Trig X1" extends "NBR None Ext Word Trig"
{
    WordLayout = './NbrLayout3.docx';

    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPre-None Ext Word Trig X1'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPost-None Ext Word Trig X1'); end;
}

report 97604 "NBR None Ext Excel Trig"
{
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(NumCol; Number) { }
            trigger OnAfterGetRecord() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Row'); end;
        }
    }
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Pre'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Post'); end;
}

reportextension 97704 "NBR None Ext Excel Trig X1" extends "NBR None Ext Excel Trig"
{
    ExcelLayout = './NbrLayout4.xlsx';

    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPre-None Ext Excel Trig X1'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPost-None Ext Excel Trig X1'); end;
}

report 97605 "NBR None Two Ext Rdlc"
{
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(NumCol; Number) { }
            trigger OnAfterGetRecord() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Row'); end;
        }
    }
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Pre'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Post'); end;
}

reportextension 97705 "NBR None Two Ext Rdlc X1" extends "NBR None Two Ext Rdlc"
{
    RDLCLayout = './NbrLayout5.rdlc';

    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPre-None Two Ext Rdlc X1'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPost-None Two Ext Rdlc X1'); end;
}

reportextension 97706 "NBR None Two Ext Rdlc X2" extends "NBR None Two Ext Rdlc"
{
    RDLCLayout = './NbrLayout6.rdlc';

    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPre-None Two Ext Rdlc X2'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPost-None Two Ext Rdlc X2'); end;
}

report 97606 "NBR Rdlc Ext Rdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    RDLCLayout = './NbrLayout7.rdlc';

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(NumCol; Number) { }
            trigger OnAfterGetRecord() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Row'); end;
        }
    }
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Pre'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Post'); end;
}

reportextension 97707 "NBR Rdlc Ext Rdlc X1" extends "NBR Rdlc Ext Rdlc"
{
    RDLCLayout = './NbrLayout8.rdlc';

    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPre-Rdlc Ext Rdlc X1'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPost-Rdlc Ext Rdlc X1'); end;
}

report 97607 "NBR None Ext Rdlc And Word"
{
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(NumCol; Number) { }
            trigger OnAfterGetRecord() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Row'); end;
        }
    }
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Pre'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Post'); end;
}

reportextension 97708 "NBR None Ext Rdlc And Word X1" extends "NBR None Ext Rdlc And Word"
{
    RDLCLayout = './NbrLayout9.rdlc';
    WordLayout = './NbrLayout10.docx';

    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPre-None Ext Rdlc And Word X1'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPost-None Ext Rdlc And Word X1'); end;
}

report 97608 "NBR Word Ext Rdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    WordLayout = './NbrLayout11.docx';

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(NumCol; Number) { }
            trigger OnAfterGetRecord() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Row'); end;
        }
    }
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Pre'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Post'); end;
}

reportextension 97709 "NBR Word Ext Rdlc X1" extends "NBR Word Ext Rdlc"
{
    RDLCLayout = './NbrLayout12.rdlc';

    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPre-Word Ext Rdlc X1'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPost-Word Ext Rdlc X1'); end;
}

report 97609 "NBR Page Ext Rdlc"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(NumCol; Number) { }
            trigger OnAfterGetRecord() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Row'); end;
        }
    }
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Pre'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Post'); end;
}

reportextension 97710 "NBR Page Ext Rdlc X1" extends "NBR Page Ext Rdlc"
{
    RDLCLayout = './NbrLayout13.rdlc';

    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPre-Page Ext Rdlc X1'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPost-Page Ext Rdlc X1'); end;
}

report 97610 "NBR ProcOnly Ext Rdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(NumCol; Number) { }
            trigger OnAfterGetRecord() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Row'); end;
        }
    }
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Pre'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Post'); end;
}

reportextension 97711 "NBR ProcOnly Ext Rdlc X1" extends "NBR ProcOnly Ext Rdlc"
{
    RDLCLayout = './NbrLayout14.rdlc';

    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPre-ProcOnly Ext Rdlc X1'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPost-ProcOnly Ext Rdlc X1'); end;
}

report 97611 "NBR None Ext Rdlc Ext Word"
{
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(NumCol; Number) { }
            trigger OnAfterGetRecord() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Row'); end;
        }
    }
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Pre'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Post'); end;
}

reportextension 97712 "NBR None Ext Rdlc Ext Word X1" extends "NBR None Ext Rdlc Ext Word"
{
    RDLCLayout = './NbrLayout15.rdlc';

    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPre-None Ext Rdlc Ext Word X1'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPost-None Ext Rdlc Ext Word X1'); end;
}

reportextension 97713 "NBR None Ext Rdlc Ext Word X2" extends "NBR None Ext Rdlc Ext Word"
{
    WordLayout = './NbrLayout16.docx';

    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPre-None Ext Rdlc Ext Word X2'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPost-None Ext Rdlc Ext Word X2'); end;
}

report 97612 "NBR DefLayout Word Ext Rdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(NumCol; Number) { }
            trigger OnAfterGetRecord() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Row'); end;
        }
    }
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Pre'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Post'); end;
}

reportextension 97714 "NBR DefLayout Word Ext Rdlc X1" extends "NBR DefLayout Word Ext Rdlc"
{
    RDLCLayout = './NbrLayout17.rdlc';

    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPre-DefLayout Word Ext Rdlc X1'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('XPost-DefLayout Word Ext Rdlc X1'); end;
}

report 97613 "NBR Base Rdlc Alone"
{
    UsageCategory = None;
    UseRequestPage = false;
    RDLCLayout = './NbrLayout18.rdlc';

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(NumCol; Number) { }
            trigger OnAfterGetRecord() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Row'); end;
        }
    }
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Pre'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Post'); end;
}

report 97614 "NBR ExtImg Rdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    RDLCLayout = './NbrLayout19.rdlc';
    EnableExternalImages = true;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(NumCol; Number) { }
            trigger OnAfterGetRecord() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Row'); end;
        }
    }
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Pre'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Post'); end;
}

report 97615 "NBR ExtImg None"
{
    UsageCategory = None;
    UseRequestPage = false;
    EnableExternalImages = true;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(NumCol; Number) { }
            trigger OnAfterGetRecord() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Row'); end;
        }
    }
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Pre'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Post'); end;
}

report 97616 "NBR ExtImg ProcOnly"
{
    UsageCategory = None;
    UseRequestPage = false;
    ProcessingOnly = true;
    EnableExternalImages = true;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(NumCol; Number) { }
            trigger OnAfterGetRecord() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Row'); end;
        }
    }
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Pre'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Post'); end;
}

report 97640 "NBR ExtImg Rendering"
{
    UsageCategory = None;
    UseRequestPage = false;
    EnableExternalImages = true;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(NumCol; Number) { } } }
    rendering { layout(L1) { Type = RDLC; LayoutFile = './NbrLayout20.rdlc'; } }
}

reportextension 97715 "NBR Other App Base X1" extends "NBR Other App Base"
{
    RDLCLayout = './NbrLayout21.rdlc';
}
