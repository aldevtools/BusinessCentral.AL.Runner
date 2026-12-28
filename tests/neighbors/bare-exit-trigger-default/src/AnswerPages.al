// The four forms of an answer: `Ok := <value>` and `exit(<value>)`, in the page (O) and in its extension (X).
// The mode says which trigger answers how; every other trigger ends with Yes.
page 78651 "Neighbors BE NCard"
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

    trigger OnInsertRecord(BelowxRec: Boolean) Ok: Boolean
    begin
        S.Log('i');
        if S.Mode() = 'O:bare' then
            exit;
        Ok := S.Mode() <> 'O:no';
    end;

    trigger OnModifyRecord() Ok: Boolean
    begin
        S.Log('m');
        if S.Mode() = 'O:bare' then
            exit;
        Ok := S.Mode() <> 'O:no';
    end;

    var
        S: Codeunit "Neighbors BE State";
}

pageextension 78651 "Neighbors BE NCardX" extends "Neighbors BE NCard"
{
    trigger OnInsertRecord(BelowxRec: Boolean) Ok: Boolean
    begin
        X.Log('xi');
        if X.Mode() = 'X:bare' then
            exit;
        Ok := X.Mode() <> 'X:no';
    end;

    trigger OnModifyRecord() Ok: Boolean
    begin
        X.Log('xm');
        if X.Mode() = 'X:bare' then
            exit;
        Ok := X.Mode() <> 'X:no';
    end;

    var
        X: Codeunit "Neighbors BE State";
}

page 78652 "Neighbors BE NList"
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

    trigger OnInsertRecord(BelowxRec: Boolean) Ok: Boolean
    begin
        S.Log('i');
        if S.Mode() = 'O:bare' then
            exit;
        Ok := S.Mode() <> 'O:no';
    end;

    trigger OnModifyRecord() Ok: Boolean
    begin
        S.Log('m');
        if S.Mode() = 'O:bare' then
            exit;
        Ok := S.Mode() <> 'O:no';
    end;

    var
        S: Codeunit "Neighbors BE State";
}

pageextension 78652 "Neighbors BE NListX" extends "Neighbors BE NList"
{
    trigger OnInsertRecord(BelowxRec: Boolean) Ok: Boolean
    begin
        X.Log('xi');
        if X.Mode() = 'X:bare' then
            exit;
        Ok := X.Mode() <> 'X:no';
    end;

    trigger OnModifyRecord() Ok: Boolean
    begin
        X.Log('xm');
        if X.Mode() = 'X:bare' then
            exit;
        Ok := X.Mode() <> 'X:no';
    end;

    var
        X: Codeunit "Neighbors BE State";
}

page 78653 "Neighbors BE UCard"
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
        if S.Mode() = 'O:bare' then
            exit;
        if S.Mode() = 'O:no' then
            exit(false);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        S.Log('m');
        if S.Mode() = 'O:bare' then
            exit;
        if S.Mode() = 'O:no' then
            exit(false);
    end;

    var
        S: Codeunit "Neighbors BE State";
}

pageextension 78653 "Neighbors BE UCardX" extends "Neighbors BE UCard"
{
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        X.Log('xi');
        if X.Mode() = 'X:bare' then
            exit;
        if X.Mode() = 'X:no' then
            exit(false);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        X.Log('xm');
        if X.Mode() = 'X:bare' then
            exit;
        if X.Mode() = 'X:no' then
            exit(false);
    end;

    var
        X: Codeunit "Neighbors BE State";
}

page 78654 "Neighbors BE UList"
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

pageextension 78654 "Neighbors BE UListX" extends "Neighbors BE UList"
{
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        X.Log('xi');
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

page 78655 "Neighbors BE Lines"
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

    trigger OnInsertRecord(BelowxRec: Boolean) Ok: Boolean
    begin
        S.Log('i');
        Ok := S.Mode() <> 'O:no';
    end;

    trigger OnModifyRecord() Ok: Boolean
    begin
        S.Log('m');
        Ok := S.Mode() <> 'O:no';
    end;

    var
        S: Codeunit "Neighbors BE State";
}

table 78656 "Neighbors BE Head"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

page 78656 "Neighbors BE Host"
{
    PageType = Card;
    SourceTable = "Neighbors BE Head";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            part(Lines; "Neighbors BE Lines") { ApplicationArea = All; }
        }
    }
}

page 78657 "Neighbors BE Member"
{
    PageType = Card;
    SourceTable = "Neighbors BE Row";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field(NameField; Rec.Name) { ApplicationArea = All; }
        }
    }

    // The return value has the name of a field; `Rec.Name` is the field.
    trigger OnModifyRecord() Name: Boolean
    begin
        if Rec.Name = 'b' then
            S.Log(Rec.Name);
        Name := true;
    end;

    var
        S: Codeunit "Neighbors BE State";
}
