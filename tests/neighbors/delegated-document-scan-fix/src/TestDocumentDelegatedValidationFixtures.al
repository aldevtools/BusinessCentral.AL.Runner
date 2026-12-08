// BC Documentation: https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/methods-auto/testpage/testpage-opennew-method
// Scope: in-scope (Cloud-compatible)
// BC versions: 27.5, 28.5, 29.0
// local object: the assigned header key, page layout and triggers, and lookup during validation define the behavior.
table 69830 "PAG Delegated Scan Header"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Marker; Code[20]) { }
        field(3; Payload; Text[20]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        if "No." = '' then
            "No." := 'DOC-01';
    end;
}

table 69831 "PAG Delegated Scan Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Header No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
    }

    keys
    {
        key(PK; "Header No.", "Line No.") { Clustered = true; }
    }
}

codeunit 69832 "PAG Delegated Scan Store"
{
    procedure ApplyScan(var Header: Record "PAG Delegated Scan Header"; Scanned: Text[20])
    begin
        if not Header.Get(Header."No.") then
            Error('Stored header was missing during validation.');
        Header.Payload := Scanned;
        Header.Modify();
    end;
}

page 69836 "PAG Delegated Scan Lines"
{
    PageType = ListPart;
    SourceTable = "PAG Delegated Scan Line";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(LineNo; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }
}

page 69837 "PAG Delegated Scan Detail"
{
    PageType = CardPart;
    SourceTable = "PAG Delegated Scan Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(DocumentNo; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
}

page 69833 "PAG Delegated Scan Document"
{
    PageType = Document;
    SourceTable = "PAG Delegated Scan Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(DocumentNo; Rec."No.") { ApplicationArea = All; }
                field(Marker; Rec.Marker) { ApplicationArea = All; }
                field(Scan; ScanInput)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        ValidateScan();
                    end;
                }
            }
        }
    }

    var
        ScanInput: Text[20];

    local procedure ValidateScan()
    var
        Store: Codeunit "PAG Delegated Scan Store";
    begin
        Store.ApplyScan(Rec, ScanInput);
    end;
}

page 69834 "PAG Delegated Scan Refresh"
{
    PageType = Document;
    SourceTable = "PAG Delegated Scan Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(DocumentNo; Rec."No.") { ApplicationArea = All; }
                field(Marker; Rec.Marker) { ApplicationArea = All; }
                field(Scan; ScanInput)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
        }
    }

    var
        ScanInput: Text[20];

    local procedure ValidateScan()
    var
        Store: Codeunit "PAG Delegated Scan Store";
    begin
        Store.ApplyScan(Rec, ScanInput);
    end;
}

page 69835 "PAG Delegated Scan Linked"
{
    PageType = Document;
    SourceTable = "PAG Delegated Scan Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(DocumentNo; Rec."No.") { ApplicationArea = All; }
                field(Marker; Rec.Marker) { ApplicationArea = All; }
                field(Scan; ScanInput)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
            part(Lines; "PAG Delegated Scan Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(Detail; "PAG Delegated Scan Detail")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    var
        ScanInput: Text[20];

    local procedure ValidateScan()
    var
        Store: Codeunit "PAG Delegated Scan Store";
    begin
        Store.ApplyScan(Rec, ScanInput);
    end;
}

page 69838 "PAG Delegated Scan Delayed"
{
    PageType = Document;
    SourceTable = "PAG Delegated Scan Header";
    ApplicationArea = All;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(DocumentNo; Rec."No.") { ApplicationArea = All; }
                field(Marker; Rec.Marker) { ApplicationArea = All; }
                field(Scan; ScanInput)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        ValidateScan();
                    end;
                }
            }
        }
    }

    var
        ScanInput: Text[20];

    local procedure ValidateScan()
    var
        Store: Codeunit "PAG Delegated Scan Store";
    begin
        Store.ApplyScan(Rec, ScanInput);
    end;
}
