// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-table-ext-object
// Scope: in-scope
// Objects of codeunit "TBL XPK Tests" (XRecPartKeyLinkTests.al): a table extension of Comment Line that logs its insert and modify triggers, and list parts on
// Comment Line in card pages on Country/Region.
// local object: the triggers of the table extension, the link and the properties of the part are the thing under test.

codeunit 82777 "TBL XPK Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        LastPayload: Text;

    procedure Reset()
    begin
        Clear(Lines);
        LastPayload := '';
    end;

    procedure Step(Name: Text)
    begin
        Lines.Add('#' + Name);
        LastPayload := '';
    end;

    // Consecutive triggers with the same Rec and xRec share one line: "IB,I,IA r=<Rec> x=<xRec>".
    procedure Add(Tag: Text; Payload: Text)
    begin
        if Payload = LastPayload then
            Lines.Set(Lines.Count(), Lines.Get(Lines.Count()).Replace(' r=', ',' + Tag + ' r='))
        else
            Lines.Add(Tag + Payload);
        LastPayload := Payload;
    end;

    procedure Count(): Integer
    begin
        exit(Lines.Count());
    end;

    procedure Line(Index: Integer): Text
    begin
        exit(Lines.Get(Index));
    end;

    procedure Row(Com: Record "Comment Line"): Text
    var
        DateMark: Text;
    begin
        if Com.Date <> 0D then
            DateMark := '|' + Format(Com.Date, 0, 9);
        exit(Com."No." + '|' + Format(Com."Line No.", 0, 9) + '|' + Com.Code + '|' + Com.Comment + DateMark);
    end;
}

tableextension 82776 "TBL XPK Comment Line Ext" extends "Comment Line"
{
    trigger OnBeforeInsert()
    begin
        XpkAdd('IB', XpkLog.Row(xRec));
    end;

    trigger OnInsert()
    begin
        XpkAdd('I', XpkLog.Row(xRec));
    end;

    trigger OnAfterInsert()
    begin
        XpkAdd('IA', XpkLog.Row(xRec));
    end;

    trigger OnBeforeModify()
    begin
        XpkAdd('MB', XpkLog.Row(xRec));
    end;

    trigger OnModify()
    begin
        XpkAdd('M', XpkLog.Row(xRec));
    end;

    trigger OnAfterModify()
    begin
        XpkAdd('MA', XpkLog.Row(xRec));
    end;

    var
        XpkLog: Codeunit "TBL XPK Log";

    // xRec read in the trigger (Before) and in this procedure; the second one is logged only when it differs.
    local procedure XpkAdd(Tag: Text; Before: Text)
    var
        Payload: Text;
    begin
        Payload := ' r=' + XpkLog.Row(Rec) + ' x=' + Before;
        if XpkLog.Row(xRec) <> Before then
            Payload += ' p=' + XpkLog.Row(xRec);
        XpkLog.Add(Tag, Payload);
    end;
}

page 82779 "TBL XPK Key Plain Lines"
{
    PageType = ListPart;
    SourceTable = "Comment Line";
    SourceTableView = where("Table Name" = const("Nonstock Item"));
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineF; Rec."Line No.") { ApplicationArea = All; }
                field(CommentF; Rec.Comment) { ApplicationArea = All; }
                field(DateF; Rec.Date) { ApplicationArea = All; }
            }
        }
    }
}

page 82780 "TBL XPK Key Delayed Lines"
{
    PageType = ListPart;
    SourceTable = "Comment Line";
    SourceTableView = where("Table Name" = const("Nonstock Item"));
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineF; Rec."Line No.") { ApplicationArea = All; }
                field(CommentF; Rec.Comment) { ApplicationArea = All; }
                field(DateF; Rec.Date) { ApplicationArea = All; }
            }
        }
    }
}

page 82781 "TBL XPK Key Split Lines"
{
    PageType = ListPart;
    SourceTable = "Comment Line";
    SourceTableView = where("Table Name" = const("Nonstock Item"));
    ApplicationArea = All;
    UsageCategory = None;
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineF; Rec."Line No.") { ApplicationArea = All; }
                field(CommentF; Rec.Comment) { ApplicationArea = All; }
                field(DateF; Rec.Date) { ApplicationArea = All; }
            }
        }
    }
}

page 82782 "TBL XPK Key SplitDelayed Lines"
{
    PageType = ListPart;
    SourceTable = "Comment Line";
    SourceTableView = where("Table Name" = const("Nonstock Item"));
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineF; Rec."Line No.") { ApplicationArea = All; }
                field(CommentF; Rec.Comment) { ApplicationArea = All; }
                field(DateF; Rec.Date) { ApplicationArea = All; }
            }
        }
    }
}

page 82783 "TBL XPK Key Update Lines"
{
    PageType = ListPart;
    SourceTable = "Comment Line";
    SourceTableView = where("Table Name" = const("Nonstock Item"));
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineF; Rec."Line No.") { ApplicationArea = All; }
                field(CommentF; Rec.Comment)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Update(true);
                    end;
                }
                field(DateF; Rec.Date) { ApplicationArea = All; }
            }
        }
    }
}

page 82784 "TBL XPK Key Save Lines"
{
    PageType = ListPart;
    SourceTable = "Comment Line";
    SourceTableView = where("Table Name" = const("Nonstock Item"));
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineF; Rec."Line No.") { ApplicationArea = All; }
                field(CommentF; Rec.Comment)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.SaveRecord();
                    end;
                }
                field(DateF; Rec.Date) { ApplicationArea = All; }
            }
        }
    }
}

page 82785 "TBL XPK Key Var Lines"
{
    PageType = ListPart;
    SourceTable = "Comment Line";
    SourceTableView = where("Table Name" = const("Nonstock Item"));
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CommentF; CommentFValue)
                {
                    ApplicationArea = All;
                    Caption = 'CommentF';

                    trigger OnValidate()
                    begin
                        Rec.Validate(Comment, CommentFValue);
                        CurrPage.Update(true);
                    end;
                }
                field(DateF; DateFValue)
                {
                    ApplicationArea = All;
                    Caption = 'DateF';

                    trigger OnValidate()
                    begin
                        Rec.Validate(Date, DateFValue);
                        CurrPage.Update(true);
                    end;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CommentFValue := Rec.Comment;
        DateFValue := Rec.Date;
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        XpkLog.Add('NR', ' r=' + XpkLog.Row(Rec) + ' x=' + XpkLog.Row(xRec));
        CommentFValue := '';
        DateFValue := 0D;
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Com: Record "Comment Line";
    begin
        XpkLog.Add('IR', ' r=' + XpkLog.Row(Rec) + ' x=' + XpkLog.Row(xRec));
        Com.SetRange("Table Name", Rec."Table Name");
        Com.SetRange("No.", Rec."No.");
        if Com.FindLast() then;
        Rec."Line No." := Com."Line No." + 10000;
        CurrPage.Update(false);
        exit(true);
    end;

    var
        XpkLog: Codeunit "TBL XPK Log";
        CommentFValue: Text[80];
        DateFValue: Date;
}

page 82786 "TBL XPK All Plain Lines"
{
    PageType = ListPart;
    SourceTable = "Comment Line";
    SourceTableView = where("Table Name" = const("Nonstock Item"));
    ApplicationArea = All;
    UsageCategory = None;
    PopulateAllFields = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineF; Rec."Line No.") { ApplicationArea = All; }
                field(CommentF; Rec.Comment) { ApplicationArea = All; }
                field(DateF; Rec.Date) { ApplicationArea = All; }
            }
        }
    }
}

page 82787 "TBL XPK All Delayed Lines"
{
    PageType = ListPart;
    SourceTable = "Comment Line";
    SourceTableView = where("Table Name" = const("Nonstock Item"));
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;
    PopulateAllFields = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineF; Rec."Line No.") { ApplicationArea = All; }
                field(CommentF; Rec.Comment) { ApplicationArea = All; }
                field(DateF; Rec.Date) { ApplicationArea = All; }
            }
        }
    }
}

page 82788 "TBL XPK All Split Lines"
{
    PageType = ListPart;
    SourceTable = "Comment Line";
    SourceTableView = where("Table Name" = const("Nonstock Item"));
    ApplicationArea = All;
    UsageCategory = None;
    AutoSplitKey = true;
    PopulateAllFields = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineF; Rec."Line No.") { ApplicationArea = All; }
                field(CommentF; Rec.Comment) { ApplicationArea = All; }
                field(DateF; Rec.Date) { ApplicationArea = All; }
            }
        }
    }
}

page 82789 "TBL XPK All SplitDelayed Lines"
{
    PageType = ListPart;
    SourceTable = "Comment Line";
    SourceTableView = where("Table Name" = const("Nonstock Item"));
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;
    AutoSplitKey = true;
    PopulateAllFields = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineF; Rec."Line No.") { ApplicationArea = All; }
                field(CommentF; Rec.Comment) { ApplicationArea = All; }
                field(DateF; Rec.Date) { ApplicationArea = All; }
            }
        }
    }
}

page 82790 "TBL XPK All Update Lines"
{
    PageType = ListPart;
    SourceTable = "Comment Line";
    SourceTableView = where("Table Name" = const("Nonstock Item"));
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;
    PopulateAllFields = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineF; Rec."Line No.") { ApplicationArea = All; }
                field(CommentF; Rec.Comment)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Update(true);
                    end;
                }
                field(DateF; Rec.Date) { ApplicationArea = All; }
            }
        }
    }
}

page 82791 "TBL XPK All Save Lines"
{
    PageType = ListPart;
    SourceTable = "Comment Line";
    SourceTableView = where("Table Name" = const("Nonstock Item"));
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;
    PopulateAllFields = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineF; Rec."Line No.") { ApplicationArea = All; }
                field(CommentF; Rec.Comment)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.SaveRecord();
                    end;
                }
                field(DateF; Rec.Date) { ApplicationArea = All; }
            }
        }
    }
}

page 82792 "TBL XPK All Var Lines"
{
    PageType = ListPart;
    SourceTable = "Comment Line";
    SourceTableView = where("Table Name" = const("Nonstock Item"));
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;
    PopulateAllFields = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CommentF; CommentFValue)
                {
                    ApplicationArea = All;
                    Caption = 'CommentF';

                    trigger OnValidate()
                    begin
                        Rec.Validate(Comment, CommentFValue);
                        CurrPage.Update(true);
                    end;
                }
                field(DateF; DateFValue)
                {
                    ApplicationArea = All;
                    Caption = 'DateF';

                    trigger OnValidate()
                    begin
                        Rec.Validate(Date, DateFValue);
                        CurrPage.Update(true);
                    end;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CommentFValue := Rec.Comment;
        DateFValue := Rec.Date;
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        XpkLog.Add('NR', ' r=' + XpkLog.Row(Rec) + ' x=' + XpkLog.Row(xRec));
        CommentFValue := '';
        DateFValue := 0D;
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Com: Record "Comment Line";
    begin
        XpkLog.Add('IR', ' r=' + XpkLog.Row(Rec) + ' x=' + XpkLog.Row(xRec));
        Com.SetRange("Table Name", Rec."Table Name");
        Com.SetRange("No.", Rec."No.");
        if Com.FindLast() then;
        Rec."Line No." := Com."Line No." + 10000;
        CurrPage.Update(false);
        exit(true);
    end;

    var
        XpkLog: Codeunit "TBL XPK Log";
        CommentFValue: Text[80];
        DateFValue: Date;
}

page 82793 "TBL XPK Key Plain Host"
{
    PageType = Card;
    SourceTable = "Country/Region";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL XPK Key Plain Lines")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field(Code);
            }
        }
    }
}

page 82794 "TBL XPK Key Delayed Host"
{
    PageType = Card;
    SourceTable = "Country/Region";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL XPK Key Delayed Lines")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field(Code);
            }
        }
    }
}

page 82795 "TBL XPK Key Split Host"
{
    PageType = Card;
    SourceTable = "Country/Region";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL XPK Key Split Lines")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field(Code);
            }
        }
    }
}

page 82796 "TBL XPK Key SplitDelayed Host"
{
    PageType = Card;
    SourceTable = "Country/Region";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL XPK Key SplitDelayed Lines")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field(Code);
            }
        }
    }
}

page 82797 "TBL XPK Key Update Host"
{
    PageType = Card;
    SourceTable = "Country/Region";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL XPK Key Update Lines")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field(Code);
            }
        }
    }
}

page 82798 "TBL XPK Key Save Host"
{
    PageType = Card;
    SourceTable = "Country/Region";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL XPK Key Save Lines")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field(Code);
            }
        }
    }
}

page 82799 "TBL XPK Key Var Host"
{
    PageType = Card;
    SourceTable = "Country/Region";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL XPK Key Var Lines")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field(Code);
            }
        }
    }
}

page 80836 "TBL XPK All Plain Host"
{
    PageType = Card;
    SourceTable = "Country/Region";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL XPK All Plain Lines")
            {
                ApplicationArea = All;
                SubPageLink = Code = field(Code);
            }
        }
    }
}

page 80837 "TBL XPK All Delayed Host"
{
    PageType = Card;
    SourceTable = "Country/Region";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL XPK All Delayed Lines")
            {
                ApplicationArea = All;
                SubPageLink = Code = field(Code);
            }
        }
    }
}

page 80838 "TBL XPK All Split Host"
{
    PageType = Card;
    SourceTable = "Country/Region";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL XPK All Split Lines")
            {
                ApplicationArea = All;
                SubPageLink = Code = field(Code);
            }
        }
    }
}

page 80839 "TBL XPK All SplitDelayed Host"
{
    PageType = Card;
    SourceTable = "Country/Region";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL XPK All SplitDelayed Lines")
            {
                ApplicationArea = All;
                SubPageLink = Code = field(Code);
            }
        }
    }
}

page 80840 "TBL XPK All Update Host"
{
    PageType = Card;
    SourceTable = "Country/Region";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL XPK All Update Lines")
            {
                ApplicationArea = All;
                SubPageLink = Code = field(Code);
            }
        }
    }
}

page 80841 "TBL XPK All Save Host"
{
    PageType = Card;
    SourceTable = "Country/Region";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL XPK All Save Lines")
            {
                ApplicationArea = All;
                SubPageLink = Code = field(Code);
            }
        }
    }
}

page 80842 "TBL XPK All Var Host"
{
    PageType = Card;
    SourceTable = "Country/Region";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL XPK All Var Lines")
            {
                ApplicationArea = All;
                SubPageLink = Code = field(Code);
            }
        }
    }
}
