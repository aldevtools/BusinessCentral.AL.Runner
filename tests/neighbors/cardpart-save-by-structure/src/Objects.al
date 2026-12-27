table 78620 "Nb Header"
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
        "Package Code" := 'FIRST';
    end;
}

table 78621 "Nb Line"
{
    fields { field(1; "Header No."; Code[20]) { } field(2; "Line No."; Integer) { } }
    keys { key(PK; "Header No.", "Line No.") { } }
}

codeunit 78620 "Nb Worker"
{
    // The scan text picks how the validation ends.
    procedure Apply(var Header: Record "Nb Header"; ScanText: Text)
    begin
        Header."Scanned Package" := Header."Package Code";
        if ScanText <> 'NOMODIFY' then
            Header.Modify();
    end;
}

page 78620 "Nb Actions"
{
    PageType = CardPart;
    SourceTable = "Nb Header";
    layout
    {
        area(Content)
        {
            cuegroup(Commands)
            {
                field(NewPackage; Count)
                {
                    trigger OnDrillDown()
                    var
                        Header: Record "Nb Header";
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

page 78621 "Nb Lines"
{
    PageType = ListPart;
    SourceTable = "Nb Line";
    layout { area(Content) { repeater(Lines) { field(LineNo; Rec."Line No.") { } } } }
}

page 78622 "Nb Trigger Lines"
{
    PageType = ListPart;
    SourceTable = "Nb Line";
    layout { area(Content) { repeater(Lines) { field(LineNo; Rec."Line No.") { } } } }
    trigger OnAfterGetRecord()
    begin
    end;
}

// No extension, other names than the corpus objects, one plain ListPart.
page 78623 "Nb Plain"
{
    PageType = Document;
    SourceTable = "Nb Header";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { }
                field(PackageCode; Rec."Package Code") { }
                field(Description; Rec.Description) { }
                field(Scan; ScanText)
                {
                    trigger OnValidate()
                    var
                        Worker: Codeunit "Nb Worker";
                    begin
                        Worker.Apply(Rec, ScanText);
                        if ScanText <> 'NOUPDATE' then
                            CurrPage.Update(false);
                        ScanText := '';
                    end;
                }
                field(ScannedPackage; Rec."Scanned Package") { }
            }
            part(Lines; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue;"Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
        }
    }
    var
        ScanText: Text;
}

page 78624 "Nb Extended"
{
    PageType = Document;
    SourceTable = "Nb Header";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { }
                field(PackageCode; Rec."Package Code") { }
                field(Description; Rec.Description) { }
                field(Scan; ScanText)
                {
                    trigger OnValidate()
                    var
                        Worker: Codeunit "Nb Worker";
                    begin
                        Worker.Apply(Rec, ScanText);
                        CurrPage.Update(false);
                    end;
                }
            }
            part(Cue;"Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
        }
    }
    var
        ScanText: Text;
}

pageextension 78620 "Nb Extended Field" extends "Nb Extended"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78625 "Nb Host Row Trigger"
{
    PageType = Document;
    SourceTable = "Nb Header";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { }
                field(Description; Rec.Description) { }
                field(Scan; ScanText)
                {
                    trigger OnValidate()
                    var
                        Worker: Codeunit "Nb Worker";
                    begin
                        Worker.Apply(Rec, ScanText);
                        CurrPage.Update(false);
                    end;
                }
                field(ScannedPackage; Rec."Scanned Package") { }
            }
            part(Cue;"Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
        }
    }
    trigger OnAfterGetRecord()
    begin
    end;

    var
        ScanText: Text;
}

page 78626 "Nb Part Row Trigger"
{
    PageType = Document;
    SourceTable = "Nb Header";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { }
                field(Description; Rec.Description) { }
                field(Scan; ScanText)
                {
                    trigger OnValidate()
                    var
                        Worker: Codeunit "Nb Worker";
                    begin
                        Worker.Apply(Rec, ScanText);
                        CurrPage.Update(false);
                    end;
                }
                field(ScannedPackage; Rec."Scanned Package") { }
            }
            part(Lines; "Nb Trigger Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue;"Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
        }
    }
    var
        ScanText: Text;
}

page 78627 "Nb Unlinked Part"
{
    PageType = Document;
    SourceTable = "Nb Header";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { }
                field(Description; Rec.Description) { }
                field(Scan; ScanText)
                {
                    trigger OnValidate()
                    var
                        Worker: Codeunit "Nb Worker";
                    begin
                        Worker.Apply(Rec, ScanText);
                        CurrPage.Update(false);
                    end;
                }
                field(ScannedPackage; Rec."Scanned Package") { }
            }
            part(Lines; "Nb Lines") { }
            part(Cue;"Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
        }
    }
    var
        ScanText: Text;
}

page 78628 "Nb Hidden Part"
{
    PageType = Document;
    SourceTable = "Nb Header";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { }
                field(Description; Rec.Description) { }
                field(Scan; ScanText)
                {
                    trigger OnValidate()
                    var
                        Worker: Codeunit "Nb Worker";
                    begin
                        Worker.Apply(Rec, ScanText);
                        CurrPage.Update(false);
                    end;
                }
                field(ScannedPackage; Rec."Scanned Package") { }
            }
            part(Lines; "Nb Lines") { SubPageLink = "Header No." = field("No."); Visible = false; }
            part(Cue;"Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
        }
    }
    var
        ScanText: Text;
}

page 78629 "Nb Subscribed"
{
    PageType = Document;
    SourceTable = "Nb Header";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { }
                field(Description; Rec.Description) { }
                field(Scan; ScanText)
                {
                    trigger OnValidate()
                    var
                        Worker: Codeunit "Nb Worker";
                    begin
                        Worker.Apply(Rec, ScanText);
                        CurrPage.Update(false);
                    end;
                }
                field(ScannedPackage; Rec."Scanned Package") { }
            }
            part(Cue;"Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
        }
    }
    var
        ScanText: Text;
}

codeunit 78621 "Nb Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"Nb Subscribed", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure AfterGetCurr(var Rec: Record "Nb Header")
    begin
    end;
}

page 78630 "Nb Extension Trigger"
{
    PageType = Document;
    SourceTable = "Nb Header";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { }
                field(Description; Rec.Description) { }
                field(Scan; ScanText)
                {
                    trigger OnValidate()
                    var
                        Worker: Codeunit "Nb Worker";
                    begin
                        Worker.Apply(Rec, ScanText);
                        CurrPage.Update(false);
                    end;
                }
                field(ScannedPackage; Rec."Scanned Package") { }
            }
            part(Cue;"Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
        }
    }
    var
        ScanText: Text;
}

pageextension 78621 "Nb Extension Trigger Ext" extends "Nb Extension Trigger"
{
    trigger OnOpenPage()
    begin
    end;
}

page 78631 "Nb Extension Variable"
{
    PageType = Document;
    SourceTable = "Nb Header";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { }
                field(Description; Rec.Description) { }
                field(Scan; ScanText)
                {
                    trigger OnValidate()
                    var
                        Worker: Codeunit "Nb Worker";
                    begin
                        Worker.Apply(Rec, ScanText);
                        CurrPage.Update(false);
                    end;
                }
                field(ScannedPackage; Rec."Scanned Package") { }
            }
            part(Cue;"Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
        }
    }
    var
        ScanText: Text;
}

pageextension 78622 "Nb Extension Variable Ext" extends "Nb Extension Variable"
{
    layout { addlast(General) { field(Extra; ExtraText) { } } }
    var
        ExtraText: Text;
}
