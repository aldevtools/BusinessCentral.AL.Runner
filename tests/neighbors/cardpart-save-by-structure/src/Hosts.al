// Hosts that differ from "Nb Served" in one fact: the host trigger body, or the page of one part.

page 78640 "Nb Host Writes"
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
            part(Before; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
        }
    }
    trigger OnAfterGetCurrRecord()
    var
        Log: Record "Nb Log";
    begin
        CurrentDescription := Rec.Description;
        Log.Insert();
    end;

    var
        ScanText: Text;
        CurrentDescription: Text[50];
}

pageextension 78640 "Nb Host Writes Ext" extends "Nb Host Writes"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78641 "Nb Host Calls"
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
            part(Before; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := CopyStr(Rec.Description, 1, 50);
    end;

    var
        ScanText: Text;
        CurrentDescription: Text[50];
}

pageextension 78641 "Nb Host Calls Ext" extends "Nb Host Calls"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78642 "Nb Cue Row Host"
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
            part(Before; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Cue Row") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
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

pageextension 78642 "Nb Cue Row Host Ext" extends "Nb Cue Row Host"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78643 "Nb Cue Curr Host"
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
            part(Before; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Cue Curr") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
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

pageextension 78643 "Nb Cue Curr Host Ext" extends "Nb Cue Curr Host"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78644 "Nb Cue Open Host"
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
            part(Before; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Cue Open") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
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

pageextension 78644 "Nb Cue Open Host Ext" extends "Nb Cue Open Host"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78645 "Nb Cue Ext Host"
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
            part(Before; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Cue Ext") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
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

pageextension 78645 "Nb Cue Ext Host Ext" extends "Nb Cue Ext Host"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78646 "Nb Cue Sub Host"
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
            part(Before; "Nb Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Cue Sub") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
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

pageextension 78646 "Nb Cue Sub Host Ext" extends "Nb Cue Sub Host"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78647 "Nb List Find Host"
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
            part(Before; "Nb Find Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Find Lines") { SubPageLink = "Header No." = field("No."); }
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

pageextension 78647 "Nb List Find Host Ext" extends "Nb List Find Host"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78648 "Nb List Next Host"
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
            part(Before; "Nb Next Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Next Lines") { SubPageLink = "Header No." = field("No."); }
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

pageextension 78648 "Nb List Next Host Ext" extends "Nb List Next Host"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78649 "Nb List Open Host"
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
            part(Before; "Nb Open Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Open Lines") { SubPageLink = "Header No." = field("No."); }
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

pageextension 78649 "Nb List Open Host Ext" extends "Nb List Open Host"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}

page 78650 "Nb List Ext Host"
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
            part(Before; "Nb Ext Lines") { SubPageLink = "Header No." = field("No."); }
            part(Cue; "Nb Actions") { SubPageLink = "No." = field("No."); UpdatePropagation = Both; }
            part(After; "Nb Ext Lines") { SubPageLink = "Header No." = field("No."); }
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

pageextension 78650 "Nb List Ext Host Ext" extends "Nb List Ext Host"
{
    layout { addlast(General) { field(ScannedPackage; Rec."Scanned Package") { } } }
}
