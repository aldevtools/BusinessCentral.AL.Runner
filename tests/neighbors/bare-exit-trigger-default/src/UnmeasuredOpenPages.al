// New rows on a page that was not opened by the test, or over a temporary source on a List: the vetoed insert is served on
// none of them, so each keeps main's answer.
pageextension 78669 "Neighbors BE BlankX" extends "Neighbors BE Blank"
{
    trigger OnInsertRecord(BelowxRec: Boolean) Ok: Boolean
    begin
        Ok := S.Mode() <> 'X:no';
    end;

    var
        S: Codeunit "Neighbors BE State";
}

page 78671 "Neighbors BE Modal Card"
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
        exit(S.Mode() <> 'O:exit');
    end;

    var
        S: Codeunit "Neighbors BE State";
}

page 78670 "Neighbors BE Temp"
{
    PageType = List;
    SourceTable = "Neighbors BE Row";
    SourceTableTemporary = true;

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

pageextension 78670 "Neighbors BE TempX" extends "Neighbors BE Temp"
{
    trigger OnInsertRecord(BelowxRec: Boolean) Ok: Boolean
    begin
        Ok := S.Mode() <> 'X:no';
    end;

    var
        S: Codeunit "Neighbors BE State";
}
