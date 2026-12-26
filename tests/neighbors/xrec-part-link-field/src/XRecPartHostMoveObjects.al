// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-table-ext-object
// Scope: in-scope
// Objects of codeunit "TBL QXP Move Tests" (XRecPartProcTests.al): a list part that logs OnNewRecord and OnAfterGetCurrRecord, in a Card page and in a
// Document page. The tables, the table extension and the log are those of XRecPartProcObjects.al.
// local object: the two triggers of the part and the link of the part are the thing under test.

page 82716 "TBL QXP Move Lines"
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

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        QxpLog.Add('NR', ' r=' + QxpLog.Row(Rec) + ' x=' + QxpLog.Row(xRec));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        QxpLog.Add('GC', ' r=' + QxpLog.Row(Rec) + ' x=' + QxpLog.Row(xRec));
    end;

    var
        QxpLog: Codeunit "TBL QXP Log";
}

page 82717 "TBL QXP Move Card"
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
            part(Lines; "TBL QXP Move Lines")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field(Code);
            }
        }
    }
}

page 82718 "TBL QXP Move Document"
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
            part(Lines; "TBL QXP Move Lines")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field(Code);
            }
        }
    }
}
