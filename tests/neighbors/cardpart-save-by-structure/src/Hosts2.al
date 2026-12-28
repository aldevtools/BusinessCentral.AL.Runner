// Review round 2: shapes whose line part, line table or property the reread would run again. Each host differs from
// "Nb Served" in one fact.
table 78623 "Nb Validate Line"
{
    fields
    {
        field(1; "Header No."; Code[20]) { trigger OnValidate() begin end; }
        field(2; "Line No."; Integer) { }
    }
    keys { key(PK; "Header No.", "Line No.") { } }
}

table 78624 "Nb Sub Line"
{
    fields { field(1; "Header No."; Code[20]) { } field(2; "Line No."; Integer) { } }
    keys { key(PK; "Header No.", "Line No.") { } }
}

table 78625 "Nb Extd Line"
{
    fields { field(1; "Header No."; Code[20]) { } field(2; "Line No."; Integer) { } }
    keys { key(PK; "Header No.", "Line No.") { } }
}

tableextension 78625 "Nb Extd Line Ext" extends "Nb Extd Line"
{
    fields { field(78625; Extra; Integer) { } }
}

codeunit 78652 "Nb Line Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"Nb Sub Line", 'OnAfterValidateEvent', 'Header No.', false, false)]
    local procedure HeaderNoValidated()
    begin
    end;
}

page 78669 "Nb New Lines"
{
    PageType = ListPart;
    SourceTable = "Nb Line";
    layout { area(Content) { repeater(Lines) { field(LineNo; Rec."Line No.") { } } } }
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;
}

page 78670 "Nb Control Lines"
{
    PageType = ListPart;
    SourceTable = "Nb Line";
    layout { area(Content) { repeater(Lines) { field(LineNo; Rec."Line No.") { trigger OnValidate() begin end; } } } }
}

page 78671 "Nb Validate Lines"
{
    PageType = ListPart;
    SourceTable = "Nb Validate Line";
    layout { area(Content) { repeater(Lines) { field(LineNo; Rec."Line No.") { } } } }
}

page 78672 "Nb Sub Lines"
{
    PageType = ListPart;
    SourceTable = "Nb Sub Line";
    layout { area(Content) { repeater(Lines) { field(LineNo; Rec."Line No.") { } } } }
}

page 78673 "Nb Extd Lines"
{
    PageType = ListPart;
    SourceTable = "Nb Extd Line";
    layout { area(Content) { repeater(Lines) { field(LineNo; Rec."Line No.") { } } } }
}

page 78674 "Nb Caption Lines"
{
    PageType = ListPart;
    SourceTable = "Nb Line";
    layout { area(Content) { repeater(Lines) { field(LineNo; Rec."Line No.") { CaptionClass = LineCaption(); } } } }

    local procedure LineCaption(): Text
    begin
        exit('1,5,,Line');
    end;
}

page 78651 "Nb List New Host"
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
                field(Scan; ScanText) { trigger OnValidate() var Worker: Codeunit "Nb Worker"; begin Worker.Apply(Rec, ScanText); CurrPage.Update(false); ScanText := ''; end; }
            }
            part(Before; "Nb New Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb New Lines") { SubPageLink = "Header No." = field("No."); }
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

pageextension 78651 "Nb List New Host Ext" extends "Nb List New Host"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78652 "Nb List Control Host"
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
                field(Scan; ScanText) { trigger OnValidate() var Worker: Codeunit "Nb Worker"; begin Worker.Apply(Rec, ScanText); CurrPage.Update(false); ScanText := ''; end; }
            }
            part(Before; "Nb Control Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Control Lines") { SubPageLink = "Header No." = field("No."); }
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

pageextension 78652 "Nb List Control Host Ext" extends "Nb List Control Host"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78653 "Nb List Validate Host"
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
                field(Scan; ScanText) { trigger OnValidate() var Worker: Codeunit "Nb Worker"; begin Worker.Apply(Rec, ScanText); CurrPage.Update(false); ScanText := ''; end; }
            }
            part(Before; "Nb Validate Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Validate Lines") { SubPageLink = "Header No." = field("No."); }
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

pageextension 78653 "Nb List Validate Host Ext" extends "Nb List Validate Host"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78654 "Nb List Sub Host"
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
                field(Scan; ScanText) { trigger OnValidate() var Worker: Codeunit "Nb Worker"; begin Worker.Apply(Rec, ScanText); CurrPage.Update(false); ScanText := ''; end; }
            }
            part(Before; "Nb Sub Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Sub Lines") { SubPageLink = "Header No." = field("No."); }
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

pageextension 78654 "Nb List Sub Host Ext" extends "Nb List Sub Host"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78655 "Nb List Extd Host"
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
                field(Scan; ScanText) { trigger OnValidate() var Worker: Codeunit "Nb Worker"; begin Worker.Apply(Rec, ScanText); CurrPage.Update(false); ScanText := ''; end; }
            }
            part(Before; "Nb Extd Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Extd Lines") { SubPageLink = "Header No." = field("No."); }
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

pageextension 78655 "Nb List Extd Host Ext" extends "Nb List Extd Host"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78656 "Nb Caption Host"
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
                field(Description; Rec.Description) { CaptionClass = DescriptionCaption(); }
                field(Scan; ScanText) { trigger OnValidate() var Worker: Codeunit "Nb Worker"; begin Worker.Apply(Rec, ScanText); CurrPage.Update(false); ScanText := ''; end; }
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

    local procedure DescriptionCaption(): Text
    begin
        exit('1,5,,Description');
    end;

    var
        ScanText: Text;
        CurrentDescription: Text[50];
}

pageextension 78656 "Nb Caption Host Ext" extends "Nb Caption Host"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78657 "Nb Line Caption Host"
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
                field(Scan; ScanText) { trigger OnValidate() var Worker: Codeunit "Nb Worker"; begin Worker.Apply(Rec, ScanText); CurrPage.Update(false); ScanText := ''; end; }
            }
            part(Before; "Nb Caption Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Caption Lines") { SubPageLink = "Header No." = field("No."); }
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

pageextension 78657 "Nb Line Caption Host Ext" extends "Nb Line Caption Host"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}
