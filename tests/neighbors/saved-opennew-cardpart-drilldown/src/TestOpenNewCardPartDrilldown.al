// Scope: in-scope (Cloud-compatible)
// Fixtures used: local behavior-defining objects
// BC versions: 27, 28, 29
// Facts: Value validation after a same-table CardPart drilldown, with a second scan that has no drilldown as a control.
// Not measured: Other page types, custom navigation, propagation modes, and SetValue on an OpenNew host.

// local object: the saved Document, linked CardPart, layout extension and scan control are the measured shape.
table 59060 "PAG ON Refresh Header"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Description; Text[50]) { }
        field(3; "Package Code"; Code[20]) { }
        field(4; "Scanned Package"; Code[20]) { }
    }
    keys { key(PK; "No.") { } }
    trigger OnInsert()
    begin
        if "No." = '' then
            "No." := 'AUTO';
        "Package Code" := 'FIRST';
    end;
}

// local object: the saved Document, linked CardPart, layout extension and scan control are the measured shape.
table 59061 "PAG ON Refresh Line"
{
    fields { field(1; "Header No."; Code[20]) { } field(2; "Line No."; Integer) { } }
    keys { key(PK; "Header No.", "Line No.") { } }
}

// local object: the saved Document, linked CardPart, layout extension and scan control are the measured shape.
page 59061 "PAG ON Refresh Lines"
{
    PageType = ListPart;
    SourceTable = "PAG ON Refresh Line";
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

// local object: the saved Document, linked CardPart, layout extension and scan control are the measured shape.
page 59060 "PAG ON Refresh Document"
{
    PageType = Document;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
            part(FirstLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "PAG ON Refresh Actions")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
            part(SecondLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;
    var
        ScanText: Text;
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "PAG ON Refresh Worker";
    begin
        Worker.ApplyScan(Rec);
        ScanText := '';
        CurrPage.Update(false);
    end;
}

// local object: the saved Document, linked CardPart, layout extension and scan control are the measured shape.
page 59062 "PAG ON Refresh Actions"
{
    PageType = CardPart;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Commands)
            {
                field(NewPackage; Count)
                {
                    ApplicationArea = All;

                    trigger OnDrillDown()
                    var
                        Header: Record "PAG ON Refresh Header";
                    begin
                        Rec.FilterGroup(4);
                        Header.Get(Rec.GetRangeMax("No."));
                        Rec.FilterGroup(0);
                        Header."Package Code" := 'SECOND';
                        Header.Modify(true);
                        CurrPage.Update(false);
                    end;
                }
            }
        }
    }

    var
        Count: Integer;
}

// local object: the saved Document, linked CardPart, layout extension and scan control are the measured shape.
pageextension 59060 "PAG ON Refresh Layout" extends "PAG ON Refresh Document"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package") { ApplicationArea = All; }
        }
    }
}

// local object: the saved Document, linked CardPart, layout extension and scan control are the measured shape.
codeunit 59060 "PAG ON Refresh Worker"
{
    procedure ApplyScan(var Header: Record "PAG ON Refresh Header")
    begin
        Header."Scanned Package" := Header."Package Code";
        Header.Modify();
    end;
}

// local object: the saved Document, linked CardPart, layout extension and scan control are the measured shape.
codeunit 59061 "PAG OpenNew Drilldown Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure LinkedDrilldownRefreshesHostBeforeValueWrite()
    var
        Document: TestPage "PAG ON Refresh Document";
        Header: Record "PAG ON Refresh Header";
    begin
        Initialize();
        // [GIVEN] A stored document opened with OpenNew and displaying the first package.
        OpenSavedDocument(Document);
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');

        // [WHEN] The part saves a second package and the host validates a variable's Value write.
        Document.PackageActions.NewPackage.DrillDown();
        Header.Get('HOST');
        Header.TestField("Package Code", 'SECOND');
        Document.Scan.Value('ORDER-2');

        // [THEN] The worker uses the newly stored package.
        Header.Get('HOST');
        Header.TestField("Scanned Package", 'SECOND');
        Document.Close();
    end;

    [Test]
    procedure ValueWriteWithoutDrilldownUsesInitialPackage()
    var
        Document: TestPage "PAG ON Refresh Document";
        Header: Record "PAG ON Refresh Header";
    begin
        Initialize();
        // [GIVEN] The first scan used the document's initial package.
        OpenSavedDocument(Document);
        Document.Scan.Value('ORDER-1');

        // [WHEN] A second scan validates without a part drilldown.
        Document.Scan.Value('ORDER-2');

        // [THEN] The worker uses the original package.
        Header.Get('HOST');
        Header.TestField("Scanned Package", 'FIRST');
        Document.Close();
    end;

    local procedure OpenSavedDocument(var Document: TestPage "PAG ON Refresh Document")
    var
        Header: Record "PAG ON Refresh Header";
    begin
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Header.Get('HOST');
    end;

    local procedure Initialize()
    var
        Header: Record "PAG ON Refresh Header";
        Line: Record "PAG ON Refresh Line";
    begin
        Line.DeleteAll();
        Header.DeleteAll();
    end;
}
