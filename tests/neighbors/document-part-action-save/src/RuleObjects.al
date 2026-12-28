// The pages of the save rule around an action: one page per page type and per set of row triggers.
table 55223 "Neutral Rule Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Title; Text[50]) { }
        field(3; Remark; Text[50]) { }
        field(4; Writes; Integer) { }
        field(5; "Detail Total"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("Neutral Rule Detail".Units where("Row Code" = field(Code)));
        }
    }

    keys { key(PK; Code) { Clustered = true; } }

    trigger OnModify()
    begin
        Writes += 1;
    end;
}

table 55224 "Neutral Rule Detail"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Row Code"; Code[10]) { }
        field(2; Units; Integer) { }
    }

    keys { key(PK; "Row Code") { Clustered = true; } }
}

codeunit 55225 "Neutral Rule Actions"
{
    procedure Calculate(var Row: Record "Neutral Rule Row")
    begin
        Row.CalcFields("Detail Total");
    end;

    procedure WriteCopy(var Row: Record "Neutral Rule Row"; WithCommit: Boolean)
    var
        Copy: Record "Neutral Rule Row";
    begin
        Row.CalcFields("Detail Total");
        Copy.Get(Row.Code);
        Copy.Remark := 'By the copy';
        Copy.Modify(true);
        if WithCommit then
            Commit();
    end;

    procedure WriteSelf(var Row: Record "Neutral Rule Row")
    begin
        Row.Remark := 'By the row';
        Row.Modify(true);
        Row.CalcFields("Detail Total");
    end;

    procedure Assign(var Row: Record "Neutral Rule Row")
    begin
        Row.Remark := 'Assigned';
    end;
}

page 55226 "Neutral Rule Part"
{
    PageType = ListPart;
    SourceTable = "Neutral Rule Detail";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Details) { field(Units; Rec.Units) { } }
        }
    }
}

page 55227 "Neutral Rule Card"
{
    PageType = Card;
    SourceTable = "Neutral Rule Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
            field(Title; Rec.Title) { }
            field(Remark; Rec.Remark) { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Calculate) { trigger OnAction() begin RowAction.Calculate(Rec); end; }
            action(WriteCopy) { trigger OnAction() begin RowAction.WriteCopy(Rec, true); end; }
            action(WriteCopyOpen) { trigger OnAction() begin RowAction.WriteCopy(Rec, false); end; }
            action(WriteSelf) { trigger OnAction() begin RowAction.WriteSelf(Rec); end; }
            action(Assign) { trigger OnAction() begin RowAction.Assign(Rec); end; }
        }
    }

    var
        RowAction: Codeunit "Neutral Rule Actions";
}

page 55228 "Neutral Rule List"
{
    PageType = List;
    SourceTable = "Neutral Rule Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Code; Rec.Code) { }
                field(Remark; Rec.Remark) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Calculate) { trigger OnAction() begin RowAction.Calculate(Rec); end; }
            action(WriteCopy) { trigger OnAction() begin RowAction.WriteCopy(Rec, true); end; }
            action(WriteSelf) { trigger OnAction() begin RowAction.WriteSelf(Rec); end; }
        }
    }

    var
        RowAction: Codeunit "Neutral Rule Actions";
}

page 55229 "Neutral Rule Worksheet"
{
    PageType = Worksheet;
    SourceTable = "Neutral Rule Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Code; Rec.Code) { }
                field(Remark; Rec.Remark) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Calculate) { trigger OnAction() begin RowAction.Calculate(Rec); end; }
            action(WriteSelf) { trigger OnAction() begin RowAction.WriteSelf(Rec); end; }
        }
    }

    var
        RowAction: Codeunit "Neutral Rule Actions";
}

page 55230 "Neutral Rule Document"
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
            field(Remark; Rec.Remark) { }
            part(Details; "Neutral Rule Part") { SubPageLink = "Row Code" = field(Code); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Calculate) { trigger OnAction() begin RowAction.Calculate(Rec); end; }
            action(WriteCopy) { trigger OnAction() begin RowAction.WriteCopy(Rec, true); end; }
            action(WriteSelf) { trigger OnAction() begin RowAction.WriteSelf(Rec); end; }
            action(Assign) { trigger OnAction() begin RowAction.Assign(Rec); end; }
        }
    }

    var
        RowAction: Codeunit "Neutral Rule Actions";
}

page 55231 "Neutral Rule Current Document"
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
            field(Remark; Rec.Remark) { }
            part(Details; "Neutral Rule Part") { SubPageLink = "Row Code" = field(Code); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Calculate) { trigger OnAction() begin Message(StoredTitle()); RowAction.Calculate(Rec); end; }
            action(WriteCopy) { trigger OnAction() begin Message(StoredTitle()); RowAction.WriteCopy(Rec, true); end; }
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

page 55232 "Neutral Rule Served Document"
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
            field(Remark; Rec.Remark) { }
            part(Details; "Neutral Rule Part") { SubPageLink = "Row Code" = field(Code); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Calculate) { trigger OnAction() begin RowAction.Calculate(Rec); end; }
            action(WriteSelf) { trigger OnAction() begin RowAction.WriteSelf(Rec); end; }
            action(Stay) { trigger OnAction() begin CurrPage.Update(false); end; }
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
}

page 55233 "Neutral Rule Saving Card"
{
    PageType = Card;
    SourceTable = "Neutral Rule Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
            field(Remark; Rec.Remark) { }
            field(PageSaves; PageSaves) { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Calculate) { trigger OnAction() begin RowAction.Calculate(Rec); end; }
            action(WriteCopyOpen) { trigger OnAction() begin RowAction.WriteCopy(Rec, false); end; }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        PageSaves += 1;
        exit(true);
    end;

    var
        RowAction: Codeunit "Neutral Rule Actions";
        PageSaves: Integer;
}

page 55234 "Neutral Rule Current Card"
{
    PageType = Card;
    SourceTable = "Neutral Rule Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
            field(Remark; Rec.Remark) { }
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

    var
        RowAction: Codeunit "Neutral Rule Actions";
        Reads: Integer;
}
