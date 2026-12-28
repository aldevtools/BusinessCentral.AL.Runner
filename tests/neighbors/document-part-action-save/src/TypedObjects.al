// Documents for a typed value: OnModifyRecord present or absent, with and without parts.
page 55235 "Neutral Rule Guarded Document"
{
    PageType = Document;
    SourceTable = "Neutral Rule Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
            field(Title; Rec.Title) { }
            part(Details; "Neutral Rule Part") { SubPageLink = "Row Code" = field(Code); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Calculate) { trigger OnAction() begin Message(StoredTitle()); RowAction.Calculate(Rec); end; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        Reads += 1;
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Guards += 1;
    end;

    var
        RowAction: Codeunit "Neutral Rule Actions";
        Reads: Integer;
        Guards: Integer;

    local procedure StoredTitle(): Text
    var
        Stored: Record "Neutral Rule Row";
    begin
        Stored.Get(Rec.Code);
        exit(Stored.Title);
    end;
}

page 55236 "Neutral Rule Solo Document"
{
    PageType = Document;
    SourceTable = "Neutral Rule Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
            field(Title; Rec.Title) { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Calculate) { trigger OnAction() begin Message(StoredTitle()); RowAction.Calculate(Rec); end; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        Reads += 1;
    end;

    var
        RowAction: Codeunit "Neutral Rule Actions";
        Reads: Integer;

    local procedure StoredTitle(): Text
    var
        Stored: Record "Neutral Rule Row";
    begin
        Stored.Get(Rec.Code);
        exit(Stored.Title);
    end;
}

page 55237 "Neutral Rule Solo Served Doc"
{
    PageType = Document;
    SourceTable = "Neutral Rule Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
            field(Title; Rec.Title) { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Calculate) { trigger OnAction() begin Message(StoredTitle()); RowAction.Calculate(Rec); end; }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    var
        RowAction: Codeunit "Neutral Rule Actions";

    local procedure StoredTitle(): Text
    var
        Stored: Record "Neutral Rule Row";
    begin
        Stored.Get(Rec.Code);
        exit(Stored.Title);
    end;
}

page 55238 "Neutral Rule Guarded Solo Doc"
{
    PageType = Document;
    SourceTable = "Neutral Rule Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
            field(Title; Rec.Title) { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Calculate) { trigger OnAction() begin RowAction.Calculate(Rec); end; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        Reads += 1;
    end;

    trigger OnModifyRecord(): Boolean
    begin
        exit(true);
    end;

    var
        RowAction: Codeunit "Neutral Rule Actions";
        Reads: Integer;
}
