table 50100 "NTC Row"
{
    DataClassification = CustomerContent;
    fields
    {
        field(1; Id; Integer) { }
        field(2; SumF; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NTC Line".Amount where("Row Id" = field(Id)));
        }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50101 "NTC Line"
{
    DataClassification = CustomerContent;
    fields
    {
        field(1; "Row Id"; Integer) { }
        field(2; Amount; Decimal) { }
    }
    keys
    {
        key(PK; "Row Id") { Clustered = true; }
    }
}

table 50102 "NTC Temp Kind"
{
    TableType = Temporary;
    DataClassification = CustomerContent;
    fields
    {
        field(1; Id; Integer) { }
        field(2; SumF; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NTC Line".Amount where("Row Id" = field(Id)));
        }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

page 50100 "NTC Card"
{
    PageType = Card;
    SourceTable = "NTC Row";
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field(SumF; Rec.SumF) { ApplicationArea = All; }
        }
    }
}

page 50101 "NTC Temp List"
{
    PageType = List;
    SourceTable = "NTC Row";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(SumF; Rec.SumF) { ApplicationArea = All; }
            }
        }
    }

    procedure Load(var Source: Record "NTC Row" temporary)
    begin
        Rec.Copy(Source, true);
    end;
}
