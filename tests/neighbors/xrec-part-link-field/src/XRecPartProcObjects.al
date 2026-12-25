// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-table-ext-object
// Scope: in-scope
// Objects of codeunit "TBL QXP Tests" (XRecPartProcTests.al): a table whose link field "No." is in the primary key, a table extension of it that logs its
// insert and modify triggers, and list parts on it in Card and Document pages.
// local object: the triggers of the table extension, the calls they make and the properties of the parts are the thing under test.

codeunit 82725 "TBL QXP Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        LastPayload: Text;
        Qualified: Boolean;

    procedure Reset()
    begin
        Clear(Lines);
        LastPayload := '';
    end;

    // How the table extension triggers call their procedure: false = QxpXRec(), true = Rec.QxpXRec().
    procedure SetQualified(Value: Boolean)
    begin
        Qualified := Value;
    end;

    procedure IsQualified(): Boolean
    begin
        exit(Qualified);
    end;

    procedure Step(Name: Text)
    begin
        Lines.Add('#' + Name);
        LastPayload := '';
    end;

    // Consecutive triggers with the same values share one line: "IB,I,IA r=<Rec> x=<xRec> p=<xRec in the procedure>".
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

    procedure Row(QxpLine: Record "TBL QXP Line"): Text
    begin
        exit(QxpLine."No." + '|' + Format(QxpLine."Line No.", 0, 9) + '|' + QxpLine.Comment);
    end;
}

table 82700 "TBL QXP Head"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

table 82701 "TBL QXP Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Kind; Option) { OptionMembers = Other,Shown; }
        field(2; "No."; Code[20]) { }
        field(3; "Line No."; Integer) { }
        field(4; Comment; Text[80]) { }
    }

    keys
    {
        key(PK; Kind, "No.", "Line No.") { Clustered = true; }
    }
}

tableextension 82700 "TBL QXP Line Ext" extends "TBL QXP Line"
{
    trigger OnBeforeInsert()
    begin
        QxpAdd('IB', QxpLog.Row(xRec));
    end;

    trigger OnInsert()
    begin
        QxpAdd('I', QxpLog.Row(xRec));
    end;

    trigger OnAfterInsert()
    begin
        QxpAdd('IA', QxpLog.Row(xRec));
    end;

    trigger OnBeforeModify()
    begin
        QxpAdd('MB', QxpLog.Row(xRec));
    end;

    trigger OnModify()
    begin
        QxpAdd('M', QxpLog.Row(xRec));
    end;

    trigger OnAfterModify()
    begin
        QxpAdd('MA', QxpLog.Row(xRec));
    end;

    var
        QxpLog: Codeunit "TBL QXP Log";

    procedure QxpXRec(): Text
    begin
        exit(QxpLog.Row(xRec));
    end;

    // x= is xRec read in the trigger, p= is xRec read in the procedure that the trigger calls.
    local procedure QxpAdd(Tag: Text; InTrigger: Text)
    var
        InProcedure: Text;
    begin
        if QxpLog.IsQualified() then
            InProcedure := Rec.QxpXRec()
        else
            InProcedure := QxpXRec();
        QxpLog.Add(Tag, ' r=' + QxpLog.Row(Rec) + ' x=' + InTrigger + ' p=' + InProcedure);
    end;
}

page 82700 "TBL QXP Plain Lines"
{
    PageType = ListPart;
    SourceTable = "TBL QXP Line";
    SourceTableView = where(Kind = const(Shown));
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
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        QxpLog.Add('IR', ' r=' + QxpLog.Row(Rec) + ' x=' + QxpLog.Row(xRec));
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        QxpLog.Add('MR', ' r=' + QxpLog.Row(Rec) + ' x=' + QxpLog.Row(xRec));
        exit(true);
    end;

    var
        QxpLog: Codeunit "TBL QXP Log";
}

page 82701 "TBL QXP Plain Card"
{
    PageType = Card;
    SourceTable = "TBL QXP Head";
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
            part(Lines; "TBL QXP Plain Lines")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field(Code);
            }
        }
    }
}

page 82702 "TBL QXP Plain Document"
{
    PageType = Document;
    SourceTable = "TBL QXP Head";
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
            part(Lines; "TBL QXP Plain Lines")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field(Code);
            }
        }
    }
}

page 82703 "TBL QXP Split Lines"
{
    PageType = ListPart;
    SourceTable = "TBL QXP Line";
    SourceTableView = where(Kind = const(Shown));
    ApplicationArea = All;
    UsageCategory = None;
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CommentF; Rec.Comment) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        QxpLog.Add('IR', ' r=' + QxpLog.Row(Rec) + ' x=' + QxpLog.Row(xRec));
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        QxpLog.Add('MR', ' r=' + QxpLog.Row(Rec) + ' x=' + QxpLog.Row(xRec));
        exit(true);
    end;

    var
        QxpLog: Codeunit "TBL QXP Log";
}

page 82704 "TBL QXP Split Card"
{
    PageType = Card;
    SourceTable = "TBL QXP Head";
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
            part(Lines; "TBL QXP Split Lines")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field(Code);
            }
        }
    }
}

page 82705 "TBL QXP Split Document"
{
    PageType = Document;
    SourceTable = "TBL QXP Head";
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
            part(Lines; "TBL QXP Split Lines")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field(Code);
            }
        }
    }
}

page 82706 "TBL QXP Update Lines"
{
    PageType = ListPart;
    SourceTable = "TBL QXP Line";
    SourceTableView = where(Kind = const(Shown));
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
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        QxpLog.Add('IR', ' r=' + QxpLog.Row(Rec) + ' x=' + QxpLog.Row(xRec));
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        QxpLog.Add('MR', ' r=' + QxpLog.Row(Rec) + ' x=' + QxpLog.Row(xRec));
        exit(true);
    end;

    var
        QxpLog: Codeunit "TBL QXP Log";
}

page 82707 "TBL QXP Update Card"
{
    PageType = Card;
    SourceTable = "TBL QXP Head";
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
            part(Lines; "TBL QXP Update Lines")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field(Code);
            }
        }
    }
}

page 82708 "TBL QXP Update Document"
{
    PageType = Document;
    SourceTable = "TBL QXP Head";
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
            part(Lines; "TBL QXP Update Lines")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field(Code);
            }
        }
    }
}

page 82709 "TBL QXP Var Lines"
{
    PageType = ListPart;
    SourceTable = "TBL QXP Line";
    SourceTableView = where(Kind = const(Shown));
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CommentF; CommentV)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Validate(Comment, CommentV);
                        CurrPage.Update(true);
                    end;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CommentV := Rec.Comment;
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        CommentV := '';
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        QxpLine: Record "TBL QXP Line";
    begin
        QxpLog.Add('IR', ' r=' + QxpLog.Row(Rec) + ' x=' + QxpLog.Row(xRec));
        QxpLine.SetRange(Kind, Rec.Kind);
        QxpLine.SetRange("No.", Rec."No.");
        if QxpLine.FindLast() then;
        Rec."Line No." := QxpLine."Line No." + 10000;
        CurrPage.Update(false);
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        QxpLog.Add('MR', ' r=' + QxpLog.Row(Rec) + ' x=' + QxpLog.Row(xRec));
        exit(true);
    end;

    var
        QxpLog: Codeunit "TBL QXP Log";
        CommentV: Text[80];
}

page 82710 "TBL QXP Var Card"
{
    PageType = Card;
    SourceTable = "TBL QXP Head";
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
            part(Lines; "TBL QXP Var Lines")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field(Code);
            }
        }
    }
}

page 82711 "TBL QXP Var Document"
{
    PageType = Document;
    SourceTable = "TBL QXP Head";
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
            part(Lines; "TBL QXP Var Lines")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field(Code);
            }
        }
    }
}

page 82712 "TBL QXP Twin Plain Lines"
{
    PageType = ListPart;
    SourceTable = "TBL QXP Line";
    SourceTableView = where(Kind = const(Shown));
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
            }
        }
    }
}

page 82713 "TBL QXP Twin Plain Document"
{
    PageType = Document;
    SourceTable = "TBL QXP Head";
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
            part(Lines; "TBL QXP Twin Plain Lines")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field(Code);
            }
        }
    }
}

page 82714 "TBL QXP Twin Delayed Lines"
{
    PageType = ListPart;
    SourceTable = "TBL QXP Line";
    SourceTableView = where(Kind = const(Shown));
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
            }
        }
    }
}

page 82715 "TBL QXP Twin Delayed Document"
{
    PageType = Document;
    SourceTable = "TBL QXP Head";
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
            part(Lines; "TBL QXP Twin Delayed Lines")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field(Code);
            }
        }
    }
}

page 82719 "TBL QXP Own Card"
{
    PageType = Card;
    SourceTable = "TBL QXP Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(LineF; Rec."Line No.") { ApplicationArea = All; }
                field(CommentF; Rec.Comment) { ApplicationArea = All; }
            }
        }
    }
}

page 82720 "TBL QXP Own List"
{
    PageType = List;
    SourceTable = "TBL QXP Line";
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
            }
        }
    }
}
