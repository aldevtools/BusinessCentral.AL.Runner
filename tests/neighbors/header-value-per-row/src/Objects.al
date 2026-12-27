table 79700 "NB HV Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
    }
    keys
    {
        key(PK; "Entry No.") { }
    }
}

// The shape of the pinned cells: a Card over a temporary record with a repeater.
page 79700 "NB HV Card"
{
    PageType = Card;
    SourceTable = "NB HV Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            group(Head)
            {
                field(HV; Seen) { }
                field(HE; 'e' + Seen) { }
                field(HF; GetSeen()) { }
                field(HI; SeenNo) { }
                field(Typed; TypedTxt) { }
            }
            repeater(Rows)
            {
                field(No; Rec."Entry No.") { }
                field(RV; Seen) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Nop) { trigger OnAction() begin end; }
            action(Write) { trigger OnAction() begin Seen := 'act'; end; }
        }
    }
    trigger OnAfterGetRecord()
    begin
        Seen := Format(Rec."Entry No.");
        SeenNo := Rec."Entry No.";
    end;

    var
        Seen: Text;
        TypedTxt: Text;
        SeenNo: Integer;

    local procedure GetSeen(): Text
    begin
        exit('f' + Seen);
    end;
}

page 79701 "NB HV Plus"
{
    PageType = ListPlus;
    SourceTable = "NB HV Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            group(Head) { field(HV; Seen) { } }
            repeater(Rows)
            {
                field(No; Rec."Entry No.") { }
                field(RV; Seen) { }
            }
        }
    }
    trigger OnAfterGetRecord() begin Seen := Format(Rec."Entry No."); end;

    var
        Seen: Text;
}

page 79702 "NB HV List"
{
    PageType = List;
    SourceTable = "NB HV Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            group(Head) { field(HV; Seen) { } }
            repeater(Rows)
            {
                field(No; Rec."Entry No.") { }
                field(RV; Seen) { }
            }
        }
    }
    trigger OnAfterGetRecord() begin Seen := Format(Rec."Entry No."); end;

    var
        Seen: Text;
}

page 79703 "NB HV Sheet"
{
    PageType = Worksheet;
    SourceTable = "NB HV Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            group(Head) { field(HV; Seen) { } }
            repeater(Rows)
            {
                field(No; Rec."Entry No.") { }
                field(RV; Seen) { }
            }
        }
    }
    trigger OnAfterGetRecord() begin Seen := Format(Rec."Entry No."); end;

    var
        Seen: Text;
}

page 79704 "NB HV Plain"
{
    PageType = Card;
    SourceTable = "NB HV Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            group(Head)
            {
                field(No; Rec."Entry No.") { }
                field(HV; Seen) { }
            }
        }
    }
    trigger OnAfterGetRecord() begin Seen := Format(Rec."Entry No."); end;

    var
        Seen: Text;
}

page 79705 "NB HV Curr"
{
    PageType = Card;
    SourceTable = "NB HV Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            group(Head) { field(HV; Seen) { } }
            repeater(Rows)
            {
                field(No; Rec."Entry No.") { }
                field(RV; Seen) { }
            }
        }
    }
    trigger OnAfterGetRecord() begin Seen := Format(Rec."Entry No."); end;

    trigger OnAfterGetCurrRecord() begin end;

    var
        Seen: Text;
}

page 79706 "NB HV Part"
{
    PageType = ListPart;
    SourceTable = "NB HV Row";

    layout
    {
        area(Content)
        {
            repeater(Rows) { field(No; Rec."Entry No.") { } }
        }
    }
}

page 79707 "NB HV Host"
{
    PageType = Card;
    SourceTable = "NB HV Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            group(Head) { field(HV; Seen) { } }
            repeater(Rows)
            {
                field(No; Rec."Entry No.") { }
                field(RV; Seen) { }
            }
            part(Lines; "NB HV Part") { }
        }
    }
    trigger OnAfterGetRecord() begin Seen := Format(Rec."Entry No."); end;

    var
        Seen: Text;
}

// A control function that writes the variable while the test reads it.
page 79708 "NB HV Writes"
{
    PageType = Card;
    SourceTable = "NB HV Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            group(Head)
            {
                field(HW; Overwrite()) { }
                field(HV; Seen) { }
            }
            repeater(Rows)
            {
                field(No; Rec."Entry No.") { }
                field(RV; Seen) { }
            }
        }
    }
    trigger OnAfterGetRecord() begin Seen := Format(Rec."Entry No."); end;

    var
        Seen: Text;

    local procedure Overwrite(): Text
    begin
        Seen := 'w';
        exit('w');
    end;
}

// The stored record: the page reads the table itself.
page 79709 "NB HV Stored"
{
    PageType = Card;
    SourceTable = "NB HV Row";

    layout
    {
        area(Content)
        {
            group(Head) { field(HV; Seen) { } }
            repeater(Rows)
            {
                field(No; Rec."Entry No.") { }
                field(RV; Seen) { }
            }
        }
    }
    trigger OnAfterGetRecord() begin Seen := Format(Rec."Entry No."); end;

    var
        Seen: Text;
}

// The pinned shape plus a page extension with a control and a row trigger of its own.
page 79710 "NB HV Extd"
{
    PageType = Card;
    SourceTable = "NB HV Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            group(Head) { field(HV; Seen) { } }
            repeater(Rows)
            {
                field(No; Rec."Entry No.") { }
                field(RV; Seen) { }
            }
        }
    }
    trigger OnAfterGetRecord() begin Seen := Format(Rec."Entry No."); end;

    var
        Seen: Text;
}

pageextension 79700 "NB HV Card Ext" extends "NB HV Extd"
{
    layout
    {
        addlast(Head)
        {
            field(EV; ExtSeen) { }
        }
    }
    trigger OnAfterGetRecord() begin ExtSeen := 'x' + Format(Rec."Entry No."); end;

    var
        ExtSeen: Text;
}
