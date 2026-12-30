// New rows no cell measured: a Document page, a subpage in a subpage, a request page, a Worksheet whose trigger only an
// extension adds. A vetoed insert there keeps main's answer.
page 78678 "Neighbors BE Doc"
{
    PageType = Document;
    SourceTable = "Neighbors BE Row";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean) Ok: Boolean
    begin
        S.Log('i');
        if S.Mode() = 'O:exit' then
            exit(false);
        if S.Mode() <> 'O:skip' then
            Ok := S.Mode() <> 'O:no';
    end;

    var
        S: Codeunit "Neighbors BE State";
}

page 78680 "Neighbors BE Deep Lines"
{
    PageType = ListPart;
    SourceTable = "Neighbors BE Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        S.Log('i');
        exit(S.Mode() <> 'O:exit');
    end;

    var
        S: Codeunit "Neighbors BE State";
}

page 78681 "Neighbors BE Deep Mid"
{
    PageType = CardPart;
    SourceTable = "Neighbors BE Head";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            part(Lines; "Neighbors BE Deep Lines") { ApplicationArea = All; }
        }
    }
}

page 78682 "Neighbors BE Deep Host"
{
    PageType = Card;
    SourceTable = "Neighbors BE Head";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            part(Mid; "Neighbors BE Deep Mid") { ApplicationArea = All; }
        }
    }
}

page 78683 "Neighbors BE Ext Work"
{
    PageType = Worksheet;
    SourceTable = "Neighbors BE Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}

pageextension 78683 "Neighbors BE Ext WorkX" extends "Neighbors BE Ext Work"
{
    trigger OnInsertRecord(BelowxRec: Boolean) Ok: Boolean
    begin
        Ok := S.Mode() <> 'X:no';
    end;

    var
        S: Codeunit "Neighbors BE State";
}

report 78678 "Neighbors BE Insert Report"
{
    ProcessingOnly = true;

    requestpage
    {
        SourceTable = "Neighbors BE Row";

        layout
        {
            area(Content)
            {
                repeater(Rows)
                {
                    field(Id; Rec.Id) { ApplicationArea = All; }
                    field(Name; Rec.Name) { ApplicationArea = All; }
                }
            }
        }

        trigger OnInsertRecord(BelowxRec: Boolean): Boolean
        var
            S: Codeunit "Neighbors BE State";
        begin
            S.Log('i');
            exit(S.Mode() <> 'O:exit');
        end;
    }
}
