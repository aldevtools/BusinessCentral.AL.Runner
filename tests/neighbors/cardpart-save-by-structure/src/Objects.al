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
    var
        Own: Record "Nb Header";
    begin
        case ScanText of
            // Another variable stores the row, then Rec reads it again.
            'OWNVAR':
                begin
                    Own.Get(Header."No.");
                    Own."Scanned Package" := Own."Package Code";
                    Own.Modify();
                    Header.Get(Header."No.");
                end;
            // Rec's row is not stored; Rec reads another header that was stored later than Rec's.
            'READOTHER':
                begin
                    Own.Get('Z');
                    Own.Modify();
                    Header.Get('Z');
                end;
            // Rec moves to another header and stores that one.
            'MODOTHER':
                begin
                    Header.Get('Z');
                    Header.Modify();
                end;
            else begin
                Header."Scanned Package" := Header."Package Code";
                if ScanText <> 'NOMODIFY' then
                    Header.Modify();
            end;
        end;
    end;

    procedure WantsUpdate(ScanText: Text): Boolean
    begin
        exit(ScanText <> 'NOUPDATE');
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

page 78622 "Nb Other Lines"
{
    PageType = ListPart;
    SourceTable = "Nb Line";
    layout { area(Content) { repeater(Lines) { field(LineNo; Rec."Line No.") { } } } }
}

page 78623 "Nb Trigger Lines"
{
    PageType = ListPart;
    SourceTable = "Nb Line";
    layout { area(Content) { repeater(Lines) { field(LineNo; Rec."Line No.") { } } } }
    trigger OnAfterGetRecord()
    begin
    end;
}

// The served shape, with other names than the corpus objects: one extension that adds one field, two equal
// ListParts around the CardPart, OnAfterGetCurrRecord. Every page below differs from it in one fact.
page 78624 "Nb Served"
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
                        if ScanText = 'UPDATETRUE' then
                            CurrPage.Update(true)
                        else
                            if Worker.WantsUpdate(ScanText) then
                                CurrPage.Update(false);
                        ScanText := '';
                    end;
                }
            }
            part(Before; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;

    var
        ScanText: Text;
        CurrentDescription: Text[50];
}

pageextension 78620 "Nb Served Ext" extends "Nb Served"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78625 "Nb No Extension"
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
            part(Before; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;

    var
        ScanText: Text;
        CurrentDescription: Text[50];
}

page 78626 "Nb One List"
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
            }
            part(Before; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;

    var
        ScanText: Text;
        CurrentDescription: Text[50];
}

pageextension 78621 "Nb One List Ext" extends "Nb One List"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78627 "Nb Three Lists"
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
            }
            part(Before; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
            part(Last; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;

    var
        ScanText: Text;
        CurrentDescription: Text[50];
}

pageextension 78622 "Nb Three Lists Ext" extends "Nb Three Lists"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78628 "Nb Same Side"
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
            }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(Before; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
            part(After; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;

    var
        ScanText: Text;
        CurrentDescription: Text[50];
}

pageextension 78623 "Nb Same Side Ext" extends "Nb Same Side"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78629 "Nb Two List Pages"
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
            }
            part(Before; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Other Lines") { SubPageLink = "Header No." = field("No."); }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;

    var
        ScanText: Text;
        CurrentDescription: Text[50];
}

pageextension 78624 "Nb Two List Pages Ext" extends "Nb Two List Pages"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78630 "Nb No Curr Trigger"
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
            }
            part(Before; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
        }
    }
    var
        ScanText: Text;
}

pageextension 78625 "Nb No Curr Trigger Ext" extends "Nb No Curr Trigger"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78631 "Nb Host Row Trigger"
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
            }
            part(Before; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
        }
    }
    trigger OnAfterGetRecord()
    begin
    end;

    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;

    var
        ScanText: Text;
        CurrentDescription: Text[50];
}

pageextension 78626 "Nb Host Row Trigger Ext" extends "Nb Host Row Trigger"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78632 "Nb Part Row Trigger"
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
            }
            part(Before; "Nb Trigger Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Trigger Lines") { SubPageLink = "Header No." = field("No."); }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;

    var
        ScanText: Text;
        CurrentDescription: Text[50];
}

pageextension 78627 "Nb Part Row Trigger Ext" extends "Nb Part Row Trigger"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78633 "Nb Unlinked Part"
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
            }
            part(Before; "Nb Lines") { }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;

    var
        ScanText: Text;
        CurrentDescription: Text[50];
}

pageextension 78628 "Nb Unlinked Part Ext" extends "Nb Unlinked Part"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78634 "Nb Hidden Part"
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
            }
            part(Before; "Nb Lines") { SubPageLink = "Header No." = field("No."); Visible = false; }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;

    var
        ScanText: Text;
        CurrentDescription: Text[50];
}

pageextension 78629 "Nb Hidden Part Ext" extends "Nb Hidden Part"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78635 "Nb Subscribed"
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
            }
            part(Before; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;

    var
        ScanText: Text;
        CurrentDescription: Text[50];
}

pageextension 78630 "Nb Subscribed Ext" extends "Nb Subscribed"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

codeunit 78621 "Nb Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"Nb Subscribed", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure AfterGetCurr(var Rec: Record "Nb Header")
    begin
    end;
}

page 78636 "Nb Extension Trigger"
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
            }
            part(Before; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;

    var
        ScanText: Text;
        CurrentDescription: Text[50];
}

pageextension 78631 "Nb Extension Trigger Ext" extends "Nb Extension Trigger"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
    trigger OnOpenPage()
    begin
    end;
}

page 78637 "Nb Extension Variable"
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
            part(Before; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;

    var
        ScanText: Text;
        CurrentDescription: Text[50];
}

pageextension 78632 "Nb Extension Variable Ext" extends "Nb Extension Variable"
{
    layout { addlast(General) { field(Extra; ExtraText) { } } }
    var
        ExtraText: Text;
}

page 78638 "Nb Two Fields"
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
            part(Before; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;

    var
        ScanText: Text;
        CurrentDescription: Text[50];
}

pageextension 78633 "Nb Two Fields Ext" extends "Nb Two Fields"
{
    layout { addlast(General) { field(Description; Rec.Description) { } field(ScannedPackage; Rec."Scanned Package") { } } }
}
