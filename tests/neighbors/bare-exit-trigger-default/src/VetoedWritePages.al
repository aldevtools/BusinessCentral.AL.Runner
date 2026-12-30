// A vetoed insert or modify at a write, on the routes that need a handler or a second move.
page 78672 "Neighbors BE VList"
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
        exit(false);
    end;
}

page 78673 "Neighbors BE VTemp"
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
        exit(false);
    end;
}

page 78674 "Neighbors BE VCard"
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
        exit(true);
    end;
}

page 78675 "Neighbors BE VBoom"
{
    PageType = Card;
    SourceTable = "Neighbors BE Row";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    if Rec.Id = 9 then
                        Error('key boom');
                end;
            }
            field(Name; Rec.Name)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    Error('boom');
                end;
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        exit(false);
    end;
}

page 78676 "Neighbors BE VNamed"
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

    trigger OnModifyRecord() Ok: Boolean
    begin
        Ok := false;
    end;
}

page 78677 "Neighbors BE VNamedExit"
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

    trigger OnModifyRecord() Ok: Boolean
    begin
        Ok := false;
        exit;
    end;
}
