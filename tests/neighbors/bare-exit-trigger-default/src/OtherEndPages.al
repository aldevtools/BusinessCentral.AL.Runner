// Pages without triggers of their own, for the shapes where BC ends an unnamed exit not run another way and an extension's
// trigger must keep main's veto. `X:self`: the trigger stores the row itself. `O:self` is the page's own trigger doing so.
page 78658 "Neighbors BE ECard"
{
    PageType = Card;
    SourceTable = "Neighbors BE Row";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }
}

pageextension 78658 "Neighbors BE ECardX" extends "Neighbors BE ECard"
{
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        X.Log('xi');
        if X.Mode() = 'X:self' then
            Rec.Insert();
        if X.Mode() = 'X:no' then
            exit(false);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        X.Log('xm');
        if X.Mode() = 'X:no' then
            exit(false);
    end;

    var
        X: Codeunit "Neighbors BE State";
}

page 78659 "Neighbors BE EList"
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
}

pageextension 78659 "Neighbors BE EListX" extends "Neighbors BE EList"
{
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        X.Log('xi');
        if X.Mode() = 'X:self' then
            Rec.Insert();
        if X.Mode() = 'X:no' then
            exit(false);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        X.Log('xm');
        if X.Mode() = 'X:no' then
            exit(false);
    end;

    var
        X: Codeunit "Neighbors BE State";
}

page 78660 "Neighbors BE SelfCard"
{
    PageType = Card;
    SourceTable = "Neighbors BE Row";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        S.Log('i');
        if S.Mode() = 'O:self' then
            Rec.Insert();
        if S.Mode() = 'O:no' then
            exit(false);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        S.Log('m');
        if S.Mode() = 'O:no' then
            exit(false);
    end;

    var
        S: Codeunit "Neighbors BE State";
}
