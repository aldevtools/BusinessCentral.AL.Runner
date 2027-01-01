table 78920 "FFN Row"
{
    fields
    {
        field(1; PK; Integer) { }
        field(2; MinOnly; Decimal) { DecimalPlaces = 3 :; }
        field(3; Two; Decimal) { DecimalPlaces = 2 : 2; }
        field(4; UnitBeside; Decimal) { AutoFormatType = 2; DecimalPlaces = 0 : 5; }
        field(5; Amount; Decimal) { AutoFormatType = 1; }
        field(6; CodeBeside; Decimal) { AutoFormatType = 1; AutoFormatExpression = 'ZZZ'; DecimalPlaces = 0 : 5; }
        field(7; ZeroConst; Decimal) { AutoFormatType = 0; AutoFormatExpression = 'ZZZ'; }
        field(8; Four; Decimal) { AutoFormatType = 4; AutoFormatExpression = 'FFN'; }
        field(9; Five; Decimal) { AutoFormatType = 5; AutoFormatExpression = 'FFN'; }
        field(10; ProcPlaces; Decimal) { AutoFormatType = 1; AutoFormatExpression = Cur(); }
    }
    keys { key(PK; PK) { Clustered = true; } }

    procedure Cur(): Code[10]
    begin
        exit('FFN');
    end;
}

page 78920 "FFN Rows"
{
    PageType = List;
    SourceTable = "FFN Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(MinOnly; Rec.MinOnly) { ApplicationArea = All; }
            }
        }
    }
}
