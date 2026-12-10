// The pages of the neighbor shapes of al-runner issue 10254: a ListPlus page with a source table, two controls bound to
// protected page variables (an Enum one with its own OnValidate, a Text one without), a control of Rec and an action; a
// control with a Visible variable, one with Editable = false and one with Visible = false; a pageextension of this app that gives both variable controls OnBeforeValidate and OnAfterValidate through modify() and adds a
// control of its own bound to a variable of the extension; a List page with the same Enum control.
table 51000 "N10254 Row"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

enum 51001 "N10254 Period"
{
    value(0; Day) { Caption = 'Day'; }
    value(1; Week) { Caption = 'Week'; }
    value(2; Month) { Caption = 'Month'; }
}

codeunit 51002 "N10254 Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take(): Text
    var
        Taken: Text;
    begin
        Taken := Entries;
        Entries := '';
        exit(Taken);
    end;

    procedure Expect(Want: Text)
    var
        Got: Text;
    begin
        Got := Take();
        if Got <> Want then
            Error('The triggers ran as %1, not as %2', Got, Want);
    end;
}

page 51003 "N10254 ListPlus"
{
    PageType = ListPlus;
    SourceTable = "N10254 Row";

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field("No."; Rec."No.") { }
                field(ViewBy; ViewBy)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('page.ViewBy(' + Format(ViewBy) + ')');
                    end;
                }
                field(Note; NoteText) { }
                field(Shown; ShownText) { Visible = ShowIt; }
                field(Locked; LockedText) { Editable = false; }
                field(Hidden; HiddenText) { Visible = false; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Refresh)
            {
                trigger OnAction()
                begin
                    Log.Add('page.Refresh');
                end;
            }
        }
    }

    var
        Log: Codeunit "N10254 Log";

    protected var
        ViewBy: Enum "N10254 Period";
        NoteText: Text;
        ShownText: Text;
        ShowIt: Boolean;
        LockedText: Text;
        HiddenText: Text;
}

pageextension 51004 "N10254 ListPlus Ext" extends "N10254 ListPlus"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnBeforeValidate()
            begin
                Log.Add('ext.before.ViewBy(' + Format(ViewBy) + ')');
            end;

            trigger OnAfterValidate()
            begin
                Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')');
            end;
        }
        modify(Note)
        {
            trigger OnBeforeValidate()
            begin
                Log.Add('ext.before.Note(' + NoteText + ')');
            end;

            trigger OnAfterValidate()
            begin
                Log.Add('ext.after.Note(' + NoteText + ')');
            end;
        }
        addlast(Options)
        {
            field(ExtFlag; ExtFlag) { }
        }
    }

    var
        Log: Codeunit "N10254 Log";
        ExtFlag: Boolean;
}

page 51005 "N10254 List"
{
    PageType = List;
    SourceTable = "N10254 Row";

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('page.ViewBy(' + Format(ViewBy) + ')');
                    end;
                }
            }
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
            }
        }
    }

    var
        Log: Codeunit "N10254 Log";

    protected var
        ViewBy: Enum "N10254 Period";
}

pageextension 51006 "N10254 List Ext" extends "N10254 List"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnBeforeValidate()
            begin
                Log.Add('ext.before.ViewBy(' + Format(ViewBy) + ')');
            end;

            trigger OnAfterValidate()
            begin
                Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')');
            end;
        }
    }

    var
        Log: Codeunit "N10254 Log";
}
