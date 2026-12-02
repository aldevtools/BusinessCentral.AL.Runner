// The pages and the pageextension modify() blocks of the neighbor shapes of al-runner issue 9956.

page 50910 "N9956 ListPlus"
{
    PageType = ListPlus;
    SourceTable = "N9956 Row";
    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('page.ViewBy(' + Format(ViewBy) + ')'); end; }
                field(Note; NoteText) { }
            }
        }
    }
    var Log: Codeunit "N9956 Log";
    protected var
        ViewBy: Enum "N9956 Period";
        NoteText: Text;
}

pageextension 50911 "N9956 ListPlus Low" extends "N9956 ListPlus"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnBeforeValidate() begin Log.Add('low.before.ViewBy(' + Format(ViewBy) + ')'); end;
            trigger OnAfterValidate() begin Log.Add('low.after.ViewBy(' + Format(ViewBy) + ')'); end;
        }
        modify(Note)
        {
            trigger OnBeforeValidate() begin Log.Add('low.before.Note(' + NoteText + ')'); end;
            trigger OnAfterValidate() begin Log.Add('low.after.Note(' + NoteText + ')'); end;
        }
    }
    var Log: Codeunit "N9956 Log";
}

pageextension 50912 "N9956 ListPlus High" extends "N9956 ListPlus"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnAfterValidate() begin Log.Add('high.after.ViewBy(' + Format(ViewBy) + ')'); end;
        }
        modify(Note)
        {
            trigger OnBeforeValidate() begin Log.Add('high.before.Note(' + NoteText + ')'); end;
            trigger OnAfterValidate() begin Log.Add('high.after.Note(' + NoteText + ')'); end;
        }
    }
    var Log: Codeunit "N9956 Log";
}

page 50913 "N9956 List"
{
    PageType = List;
    SourceTable = "N9956 Row";
    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('page.ViewBy(' + Format(ViewBy) + ')'); end; }
                field(FlagCtl; FlagValue) { trigger OnValidate() begin Log.Add('page.FlagCtl(' + Format(FlagValue) + ')'); end; }
            }
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field(RowViewBy; RowViewBy) { trigger OnValidate() begin Log.Add('page.RowViewBy(' + Format(RowViewBy) + ')'); end; }
            }
        }
    }
    var Log: Codeunit "N9956 Log";
    protected var
        ViewBy: Enum "N9956 Period";
        FlagValue: Boolean;
        RowViewBy: Enum "N9956 Period";
}

pageextension 50914 "N9956 List Ext" extends "N9956 List"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnBeforeValidate() begin Log.Add('ext.before.ViewBy(' + Format(ViewBy) + ')'); end;
            trigger OnAfterValidate() begin Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')'); end;
        }
        modify(FlagCtl)
        {
            trigger OnBeforeValidate() begin Log.Add('ext.before.FlagCtl(' + Format(FlagValue) + ')'); end;
            trigger OnAfterValidate() begin Log.Add('ext.after.FlagCtl(' + Format(FlagValue) + ')'); end;
        }
        modify(RowViewBy)
        {
            trigger OnBeforeValidate() begin Log.Add('ext.before.RowViewBy(' + Format(RowViewBy) + ')'); end;
            trigger OnAfterValidate() begin Log.Add('ext.after.RowViewBy(' + Format(RowViewBy) + ')'); end;
        }
    }
    var Log: Codeunit "N9956 Log";
}

page 50915 "N9956 Document"
{
    PageType = Document;
    SourceTable = "N9956 Row";
    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('page.ViewBy(' + Format(ViewBy) + ')'); end; }
                field(PlainCtl; PlainViewBy) { }
            }
        }
    }
    var Log: Codeunit "N9956 Log";
    protected var
        ViewBy: Enum "N9956 Period";
        PlainViewBy: Enum "N9956 Period";
}

pageextension 50916 "N9956 Document Ext" extends "N9956 Document"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnBeforeValidate() begin Log.Add('ext.before.ViewBy(' + Format(ViewBy) + ')'); end;
            trigger OnAfterValidate() begin Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')'); end;
        }
        modify(PlainCtl)
        {
            trigger OnBeforeValidate() begin Log.Add('ext.before.PlainCtl(' + Format(PlainViewBy) + ')'); end;
            trigger OnAfterValidate() begin Log.Add('ext.after.PlainCtl(' + Format(PlainViewBy) + ')'); end;
        }
    }
    var Log: Codeunit "N9956 Log";
}

page 50917 "N9956 Worksheet"
{
    PageType = Worksheet;
    SourceTable = "N9956 Row";
    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('page.ViewBy(' + Format(ViewBy) + ')'); end; }
            }
            repeater(Rows) { field("No."; Rec."No.") { } }
        }
    }
    var Log: Codeunit "N9956 Log";
    protected var ViewBy: Enum "N9956 Period";
}

pageextension 50918 "N9956 Worksheet Ext" extends "N9956 Worksheet"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnBeforeValidate() begin Log.Add('ext.before.ViewBy(' + Format(ViewBy) + ')'); end;
            trigger OnAfterValidate() begin Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')'); end;
        }
    }
    var Log: Codeunit "N9956 Log";
}

page 50919 "N9956 Navigate"
{
    PageType = NavigatePage;
    SourceTable = "N9956 Row";
    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('page.ViewBy(' + Format(ViewBy) + ')'); end; }
            }
        }
    }
    var Log: Codeunit "N9956 Log";
    protected var ViewBy: Enum "N9956 Period";
}

pageextension 50920 "N9956 Navigate Ext" extends "N9956 Navigate"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnBeforeValidate() begin Log.Add('ext.before.ViewBy(' + Format(ViewBy) + ')'); end;
            trigger OnAfterValidate() begin Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')'); end;
        }
    }
    var Log: Codeunit "N9956 Log";
}

page 50921 "N9956 Confirm"
{
    PageType = ConfirmationDialog;
    SourceTable = "N9956 Row";
    layout
    {
        area(Content)
        {
            field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('page.ViewBy(' + Format(ViewBy) + ')'); end; }
        }
    }
    var Log: Codeunit "N9956 Log";
    protected var ViewBy: Enum "N9956 Period";
}

pageextension 50922 "N9956 Confirm Ext" extends "N9956 Confirm"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnBeforeValidate() begin Log.Add('ext.before.ViewBy(' + Format(ViewBy) + ')'); end;
            trigger OnAfterValidate() begin Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')'); end;
        }
    }
    var Log: Codeunit "N9956 Log";
}

page 50923 "N9956 Dialog"
{
    PageType = StandardDialog;
    SourceTable = "N9956 Row";
    layout
    {
        area(Content)
        {
            field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('page.ViewBy(' + Format(ViewBy) + ')'); end; }
        }
    }
    var Log: Codeunit "N9956 Log";
    protected var ViewBy: Enum "N9956 Period";
}

pageextension 50924 "N9956 Dialog Ext" extends "N9956 Dialog"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnBeforeValidate() begin Log.Add('ext.before.ViewBy(' + Format(ViewBy) + ')'); end;
            trigger OnAfterValidate() begin Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')'); end;
        }
    }
    var Log: Codeunit "N9956 Log";
}

page 50925 "N9956 Bare Dialog"
{
    PageType = StandardDialog;
    layout
    {
        area(Content)
        {
            field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('page.ViewBy(' + Format(ViewBy) + ')'); end; }
        }
    }
    var Log: Codeunit "N9956 Log";
    protected var ViewBy: Enum "N9956 Period";
}

pageextension 50926 "N9956 Bare Dialog Ext" extends "N9956 Bare Dialog"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnBeforeValidate() begin Log.Add('ext.before.ViewBy(' + Format(ViewBy) + ')'); end;
            trigger OnAfterValidate() begin Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')'); end;
        }
    }
    var Log: Codeunit "N9956 Log";
}

page 50927 "N9956 Card"
{
    PageType = Card;
    SourceTable = "N9956 Row";
    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('page.ViewBy(' + Format(ViewBy) + ')'); end; }
            }
        }
    }
    var Log: Codeunit "N9956 Log";
    protected var ViewBy: Enum "N9956 Period";
}

pageextension 50928 "N9956 Card Ext" extends "N9956 Card"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnBeforeValidate() begin Log.Add('ext.before.ViewBy(' + Format(ViewBy) + ')'); end;
            trigger OnAfterValidate() begin Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')'); end;
        }
    }
    var Log: Codeunit "N9956 Log";
}

page 50929 "N9956 Bare ListPlus"
{
    PageType = ListPlus;
    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('page.ViewBy(' + Format(ViewBy) + ')'); end; }
            }
        }
    }
    var Log: Codeunit "N9956 Log";
    protected var ViewBy: Enum "N9956 Period";
}

pageextension 50930 "N9956 Bare ListPlus Ext" extends "N9956 Bare ListPlus"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnBeforeValidate() begin Log.Add('ext.before.ViewBy(' + Format(ViewBy) + ')'); end;
            trigger OnAfterValidate() begin Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')'); end;
        }
    }
    var Log: Codeunit "N9956 Log";
}

page 50931 "N9956 Part"
{
    PageType = ListPart;
    SourceTable = "N9956 Row";
    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('page.ViewBy(' + Format(ViewBy) + ')'); end; }
            }
            repeater(Rows) { field("No."; Rec."No.") { } }
        }
    }
    var Log: Codeunit "N9956 Log";
    protected var ViewBy: Enum "N9956 Period";
}

pageextension 50932 "N9956 Part Ext" extends "N9956 Part"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnBeforeValidate() begin Log.Add('ext.before.ViewBy(' + Format(ViewBy) + ')'); end;
            trigger OnAfterValidate() begin Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')'); end;
        }
    }
    var Log: Codeunit "N9956 Log";
}

// The part above on a Card: the control is set through the host.
page 50933 "N9956 Host"
{
    PageType = Card;
    SourceTable = "N9956 Row";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(Part; "N9956 Part") { }
        }
    }
}

// The cross-app cell: the dependency's ListPlus page with an OnAfterValidate only, as the reported extension of Work Center Load.
pageextension 50934 "N9956 XA ListPlus Ext" extends "N9956 XA ListPlus"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnAfterValidate() begin Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')'); end;
        }
    }
    var Log: Codeunit "N9956 Log";
}

// Controls of further types on a ListPlus page: Boolean and Date are measured (with OpenEdit), Time is not.
page 50935 "N9956 Types"
{
    PageType = ListPlus;
    SourceTable = "N9956 Row";
    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(FlagCtl; FlagValue) { trigger OnValidate() begin Log.Add('page.FlagCtl(' + Format(FlagValue) + ')'); end; }
                field(DayCtl; DayValue) { trigger OnValidate() begin Log.Add('page.DayCtl(' + Format(DayValue) + ')'); end; }
                field(TimeCtl; TimeValue) { trigger OnValidate() begin Log.Add('page.TimeCtl'); end; }
                field(GuidCtl; GuidValue) { trigger OnValidate() begin Log.Add('page.GuidCtl'); end; }
                field(DurCtl; DurValue) { trigger OnValidate() begin Log.Add('page.DurCtl'); end; }
                field(ArrCtl; ArrValue[1]) { trigger OnValidate() begin Log.Add('page.ArrCtl(' + Format(ArrValue[1]) + ')'); end; }
            }
        }
    }
    var Log: Codeunit "N9956 Log";
    protected var
        FlagValue: Boolean;
        DayValue: Date;
        TimeValue: Time;
        GuidValue: Guid;
        DurValue: Duration;
        ArrValue: array[2] of Enum "N9956 Period";
}

pageextension 50936 "N9956 Types Ext" extends "N9956 Types"
{
    layout
    {
        modify(FlagCtl)
        {
            trigger OnBeforeValidate() begin Log.Add('ext.before.FlagCtl(' + Format(FlagValue) + ')'); end;
            trigger OnAfterValidate() begin Log.Add('ext.after.FlagCtl(' + Format(FlagValue) + ')'); end;
        }
        modify(DayCtl)
        {
            trigger OnBeforeValidate() begin Log.Add('ext.before.DayCtl(' + Format(DayValue) + ')'); end;
            trigger OnAfterValidate() begin Log.Add('ext.after.DayCtl(' + Format(DayValue) + ')'); end;
        }
        modify(TimeCtl)
        {
            trigger OnBeforeValidate() begin Log.Add('ext.before.TimeCtl'); end;
            trigger OnAfterValidate() begin Log.Add('ext.after.TimeCtl'); end;
        }
        modify(GuidCtl)
        {
            trigger OnBeforeValidate() begin Log.Add('ext.before.GuidCtl'); end;
            trigger OnAfterValidate() begin Log.Add('ext.after.GuidCtl'); end;
        }
        modify(DurCtl)
        {
            trigger OnBeforeValidate() begin Log.Add('ext.before.DurCtl'); end;
            trigger OnAfterValidate() begin Log.Add('ext.after.DurCtl'); end;
        }
        modify(ArrCtl)
        {
            trigger OnBeforeValidate() begin Log.Add('ext.before.ArrCtl'); end;
            trigger OnAfterValidate() begin Log.Add('ext.after.ArrCtl'); end;
        }
    }
    var Log: Codeunit "N9956 Log";
}

// The neighbor app's extension of the page the dependency XB extends too.
pageextension 50937 "N9956 XA ListPlus Two Ext" extends "N9956 XA ListPlus Two"
{
    layout { modify(ViewBy) { trigger OnAfterValidate() begin Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')'); end; } }
    var Log: Codeunit "N9956 Log";
}
