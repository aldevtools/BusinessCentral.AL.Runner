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
        field(11; ProcNone; Decimal) { AutoFormatExpression = Cur(); }
        field(12; ProcZero; Decimal) { AutoFormatType = 0; AutoFormatExpression = Cur(); }
        field(13; ProcFour; Decimal) { AutoFormatType = 4; AutoFormatExpression = Cur(); }
        field(14; ProcFive; Decimal) { AutoFormatType = 5; AutoFormatExpression = Cur(); }
        field(15; BlankCode; Decimal) { AutoFormatType = 1; AutoFormatExpression = ''; }
        field(16; Wide; Decimal) { DecimalPlaces = 3 : 28; }
        field(17; ProcRefusing; Decimal) { AutoFormatType = 1; AutoFormatExpression = CurRefusing(); }
        field(18; ProcNoCurrency; Decimal) { AutoFormatType = 1; AutoFormatExpression = CurNone(); }
        field(19; ProcBlank; Decimal) { AutoFormatType = 1; AutoFormatExpression = CurBlank(); }
    }
    keys { key(PK; PK) { Clustered = true; } }

    procedure Cur(): Code[10]
    begin
        exit('FFN');
    end;

    procedure CurNone(): Code[10]
    begin
        exit('NOCUR');
    end;

    procedure CurBlank(): Code[10]
    begin
        exit('');
    end;

    // The runner refuses this format string for DecimalPlaces beside a code, so the procedure stops in a refusal.
    procedure CurRefusing(): Code[10]
    begin
        Message(Format(Rec.CodeBeside, 10, '<Standard Format,3>'));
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

report 78920 "FFN Region Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    var
        Case_: Integer;

    procedure SetCase(NewCase: Integer)
    begin
        Case_ := NewCase;
    end;

    trigger OnPreReport()
    var
        R: Record "FFN Row";
    begin
        CurrReport.FormatRegion('de-DE');
        R.Get(1);
        case Case_ of
            1:
                // Under a region the field keeps main's answer, which is wrong in the separators: runner issue 13001.
                Error(Format(R.MinOnly) + '|' + Format(R.Wide));
            4:
                Error('%1', Format(R.MinOnly, 14));
            2:
                Error('%1|%2', Format(R.ZeroConst), StrSubstNo('%1', R.ZeroConst));
            3:
                Error('%1|%2', Format(R.CodeBeside), StrSubstNo('%1', R.CodeBeside));
        end;
    end;
}
