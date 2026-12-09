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
        field(4; IntMarker; Integer) { }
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

page 69824 "PAG Delegated Scan Parts Only"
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

page 69825 "PAG Delegated Scan Launcher"
{
    PageType = Card;
    SourceTable = "PAG Delegated Scan Line";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(LineNo; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(CreateDocument)
            {
                ApplicationArea = All;
                RunObject = page "PAG Delegated Scan Document";
                RunPageMode = Create;
            }
        }
    }
}

page 69840 "PAG Delegated Scan FindFirst"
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
        Store: Codeunit "PAG Delegated Scan Find Store";
    begin
        Store.ApplyScan(Rec, ScanInput);
    end;
}

codeunit 69841 "PAG Delegated Scan Find Store"
{
    procedure ApplyScan(var Header: Record "PAG Delegated Scan Header"; Scanned: Text[20])
    begin
        if not Header.FindFirst() then
            Error('Stored header was missing during validation.');
        Header.Payload := Scanned;
        Header.Modify();
    end;
}

page 69842 "PAG Delegated Scan ModifyTrue"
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
        Store: Codeunit "PAG Delegated Scan Mod Store";
    begin
        Store.ApplyScan(Rec, ScanInput);
    end;
}

codeunit 69843 "PAG Delegated Scan Mod Store"
{
    procedure ApplyScan(var Header: Record "PAG Delegated Scan Header"; Scanned: Text[20])
    begin
        if not Header.Get(Header."No.") then
            Error('Stored header was missing during validation.');
        Header.Payload := Scanned;
        Header.Modify(true);
    end;
}

page 69844 "PAG Delegated Scan UpdateTrue"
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
                        CurrPage.Update(true);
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

page 69845 "PAG Delegated Scan Update"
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
                        CurrPage.Update();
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

page 69846 "PAG Delegated Scan SinglePart"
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

page 69847 "PAG Delegated Scan IntMarker"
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
                field(Marker; Rec.IntMarker) { ApplicationArea = All; }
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

table 69848 "PAG Delegated Scan Extra Row"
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
        Marker := '';
    end;
}

codeunit 69849 "PAG Delegated Scan Extra Store"
{
    procedure ApplyScan(var Header: Record "PAG Delegated Scan Extra Row"; Scanned: Text[20])
    begin
        if not Header.Get(Header."No.") then
            Error('Stored header was missing during validation.');
        Header.Payload := Scanned;
        Header.Modify();
    end;
}

page 69850 "PAG Delegated Scan Extra Page"
{
    PageType = Document;
    SourceTable = "PAG Delegated Scan Extra Row";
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
        Store: Codeunit "PAG Delegated Scan Extra Store";
    begin
        Store.ApplyScan(Rec, ScanInput);
    end;
}

table 69851 "PAG Delegated Scan Event Row"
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

codeunit 69852 "PAG Delegated Scan Event Store"
{
    procedure ApplyScan(var Header: Record "PAG Delegated Scan Event Row"; Scanned: Text[20])
    begin
        if not Header.Get(Header."No.") then
            Error('Stored header was missing during validation.');
        Header.Payload := Scanned;
        Header.Modify();
    end;
}

page 69853 "PAG Delegated Scan Event Page"
{
    PageType = Document;
    SourceTable = "PAG Delegated Scan Event Row";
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
        Store: Codeunit "PAG Delegated Scan Event Store";
    begin
        Store.ApplyScan(Rec, ScanInput);
    end;
}

codeunit 69854 "PAG Delegated Scan Observer"
{
    [EventSubscriber(ObjectType::Table, Database::"PAG Delegated Scan Event Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure NoteInsert(var Rec: Record "PAG Delegated Scan Event Row"; RunTrigger: Boolean)
    begin
    end;
}
