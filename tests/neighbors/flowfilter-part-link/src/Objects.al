enum 50900 "NFF Kind"
{
    value(0; Zero) { }
    value(1; One) { }
}

table 50900 "NFF Entry"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Dim; Code[10]) { }
        field(3; Note; Text[10]) { }
        field(4; Amount; Integer) { }
        field(5; Host; Code[10]) { }
    }
    keys { key(PK; "No.") { } }
}

table 50901 "NFF Host"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Code[10]) { }
        field(2; "Dim Filter"; Code[10]) { FieldClass = FlowFilter; }
        field(3; "Note Filter"; Text[10]) { FieldClass = FlowFilter; }
        field(4; "Long Filter"; Code[20]) { FieldClass = FlowFilter; }
        field(5; Dim; Code[10]) { }
        field(6; Total; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NFF Entry".Amount where(Dim = field("Dim Filter")));
        }
        field(7; "Note Total"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NFF Entry".Amount where(Note = field("Note Filter")));
        }
        field(8; "Long Total"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NFF Entry".Amount where(Dim = field("Long Filter")));
        }
    }
    keys { key(PK; Id) { } }
}

page 50900 "NFF Part"
{
    PageType = CardPart;
    SourceTable = "NFF Host";
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field(Total; Rec.Total) { ApplicationArea = All; }
            field(NoteTotal; Rec."Note Total") { ApplicationArea = All; }
            field(LongTotal; Rec."Long Total") { ApplicationArea = All; }
            field(Filters; LinkFilters()) { ApplicationArea = All; }
        }
    }
    local procedure LinkFilters() Result: Text
    begin
        Rec.FilterGroup(4);
        Result := Rec.GetFilters();
        Rec.FilterGroup(0);
    end;
}

page 50901 "NFF List Part"
{
    PageType = ListPart;
    SourceTable = "NFF Host";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Total; Rec.Total) { ApplicationArea = All; }
            }
        }
    }
}

page 50902 "NFF Card"
{
    PageType = Card;
    SourceTable = "NFF Host";
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Part; "NFF Part")
            {
                ApplicationArea = All;
                SubPageLink = Id = field(Id), "Dim Filter" = field("Dim Filter");
            }
        }
    }
}

page 50903 "NFF Whole Card"
{
    PageType = Card;
    SourceTable = "NFF Host";
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Part; "NFF Part")
            {
                ApplicationArea = All;
                SubPageLink = Id = field(Id), "Dim Filter" = field(filter("Dim Filter"));
            }
        }
    }
}

page 50904 "NFF List Card"
{
    PageType = Card;
    SourceTable = "NFF Host";
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            part(Part; "NFF List Part")
            {
                ApplicationArea = All;
                SubPageLink = Id = field(Id), "Dim Filter" = field("Dim Filter");
            }
        }
    }
}

page 50905 "NFF Text Card"
{
    PageType = Card;
    SourceTable = "NFF Host";
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Part; "NFF Part")
            {
                ApplicationArea = All;
                SubPageLink = Id = field(Id), "Note Filter" = field("Note Filter");
            }
        }
    }
}

page 50906 "NFF Length Card"
{
    PageType = Card;
    SourceTable = "NFF Host";
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Part; "NFF Part")
            {
                ApplicationArea = All;
                SubPageLink = Id = field(Id), "Long Filter" = field("Dim Filter");
            }
        }
    }
}

page 50907 "NFF Target Card"
{
    PageType = Card;
    SourceTable = "NFF Host";
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Part; "NFF Part")
            {
                ApplicationArea = All;
                SubPageLink = Dim = field("Dim Filter");
            }
        }
    }
}

page 50908 "NFF Normal Card"
{
    PageType = Card;
    SourceTable = "NFF Host";
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Part; "NFF Part")
            {
                ApplicationArea = All;
                SubPageLink = Dim = field(Dim);
            }
        }
    }
}

page 50909 "NFF Provider Card"
{
    PageType = Card;
    SourceTable = "NFF Host";
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Base; "NFF Part")
            {
                ApplicationArea = All;
                SubPageLink = Id = field(Id);
            }
            part(Part; "NFF Part")
            {
                ApplicationArea = All;
                Provider = Base;
                SubPageLink = Id = field(Id), "Dim Filter" = field("Dim Filter");
            }
        }
    }
}

codeunit 50901 "NFF Log"
{
    SingleInstance = true;

    var
        Calls: Integer;

    procedure Add()
    begin
        Calls += 1;
    end;

    procedure Reset()
    begin
        Calls := 0;
    end;

    procedure Get(): Integer
    begin
        exit(Calls);
    end;
}

page 50910 "NFF Find List"
{
    PageType = ListPart;
    SourceTable = "NFF Host";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NFF Log";
    begin
        Log.Add();
        exit(Rec.Find(Which));
    end;
}

page 50911 "NFF Find Card"
{
    PageType = Card;
    SourceTable = "NFF Host";
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Rows; "NFF Find List")
            {
                ApplicationArea = All;
                SubPageLink = "Dim Filter" = field("Dim Filter");
            }
        }
    }
}

page 50912 "NFF Action Card"
{
    PageType = Card;
    SourceTable = "NFF Host";
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Part; "NFF Part")
            {
                ApplicationArea = All;
                SubPageLink = Id = field(Id), "Dim Filter" = field("Dim Filter");
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(ClearDim)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange("Dim Filter");
                    CurrPage.Update(false);
                end;
            }
            action(CrossDim)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.FilterGroup(-1);
                    Rec.SetFilter("Dim Filter", 'D1');
                    Rec.FilterGroup(0);
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

table 50902 "NFF Other"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Code[10]) { }
        field(2; "Dim Filter"; Code[10]) { FieldClass = FlowFilter; }
    }
    keys { key(PK; Id) { } }
}

page 50913 "NFF Empty Part"
{
    PageType = ListPart;
    SourceTable = "NFF Other";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(ReadRec)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Error('{%1}', Rec.Id);
                end;
            }
        }
    }
}

page 50914 "NFF Empty Card"
{
    PageType = Card;
    SourceTable = "NFF Host";
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Part; "NFF Empty Part")
            {
                ApplicationArea = All;
                SubPageLink = Id = field(Id), "Dim Filter" = field("Dim Filter");
            }
        }
    }
}

