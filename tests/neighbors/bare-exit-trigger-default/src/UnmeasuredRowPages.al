// New rows no cell measured: AutoSplitKey, DelayedInsert, another page type, a key the test did not type. A vetoed insert
// there keeps main's answer: an `exit(false)` of the page raises nothing, an extension's or a named No is refused.
page 78665 "Neighbors BE Split"
{
    PageType = ListPart;
    SourceTable = "Neighbors BE Row";
    AutoSplitKey = true;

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
        if S.Mode() = 'O:exit' then
            exit(false);
        exit(true);
    end;

    var
        S: Codeunit "Neighbors BE State";
}

pageextension 78665 "Neighbors BE SplitX" extends "Neighbors BE Split"
{
    trigger OnInsertRecord(BelowxRec: Boolean) Ok: Boolean
    begin
        Ok := S.Mode() <> 'X:no';
    end;

    var
        S: Codeunit "Neighbors BE State";
}

page 78666 "Neighbors BE SplitHost"
{
    PageType = Card;
    SourceTable = "Neighbors BE Head";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            part(Lines; "Neighbors BE Split") { ApplicationArea = All; }
        }
    }
}

page 78667 "Neighbors BE Delayed"
{
    PageType = Card;
    SourceTable = "Neighbors BE Row";
    DelayedInsert = true;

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
        Ok := S.Mode() <> 'O:no';
    end;

    var
        S: Codeunit "Neighbors BE State";
}

page 78668 "Neighbors BE Work"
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

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        S.Log('i');
        exit(S.Mode() <> 'O:exit');
    end;

    var
        S: Codeunit "Neighbors BE State";
}

page 78669 "Neighbors BE Blank"
{
    PageType = List;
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
