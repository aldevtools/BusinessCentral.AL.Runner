// Train review of the Decimal field range check: an explicit `Row.Amount := Row.Amount op x` is an ordinary assignment
// (1669 `temp_assign_1e15`, 1630 `field_minusassign_negmax_max` for a negative value on a normal record), while the
// compound form keeps its own cells; and a limit-valued InitValue marks decimal-limit-rounds-down in every test.
codeunit 61940 "DOV Review Tests"
{
    Subtype = Test;

    [Test]
    procedure FieldRange_TemporaryExplicitTimesRaises()
    var
        Row: Record "DOV Review Row" temporary;
    begin
        Row.Amount := 900000000000000.0;
        asserterror Row.Amount := Row.Amount * 2;
        if GetLastErrorCode() <> 'OutsidePermittedRange' then
            Error('got [%1]', GetLastErrorText());
        if Row.Amount <> 900000000000000.0 then
            Error('changed');
    end;

    [Test]
    procedure FieldRange_NormalExplicitNegativeSumRaises()
    var
        Row: Record "DOV Review Row";
    begin
        Row.Amount := -900000000000000.0;
        asserterror Row.Amount := Row.Amount + -200000000000000.0;
        if GetLastErrorCode() <> 'OutsidePermittedRange' then
            Error('got [%1]', GetLastErrorText());
        if Row.Amount <> -900000000000000.0 then
            Error('changed');
    end;

    // No cell: a temporary `*=` and a normal `+=` of a negative value keep main's store.
    [Test]
    procedure Main_TemporaryCompoundTimesStores()
    var
        Row: Record "DOV Review Row" temporary;
    begin
        Row.Amount := 900000000000000.0;
        Row.Amount *= 2;
        if Row.Amount <> 1800000000000000.0 then
            Error('changed');
    end;

    [Test]
    procedure Main_NormalCompoundNegativeSumStores()
    var
        Row: Record "DOV Review Row";
    begin
        Row.Amount := -900000000000000.0;
        Row.Amount += -200000000000000.0;
        if Row.Amount <> -1100000000000000.0 then
            Error('changed');
    end;

    [Test]
    procedure RoundDown_LimitInitValueFirst()
    var
        Row: Record "DOV Review Limit";
    begin
        if Row.Amount <> 79228162514264337500000000000.0 then
            Error('got %1', Row.Amount);
    end;

    [Test]
    procedure RoundDown_LimitInitValueSecond()
    var
        Row: Record "DOV Review Limit";
    begin
        if Row.Amount <> 79228162514264337500000000000.0 then
            Error('got %1', Row.Amount);
    end;
}

table 61941 "DOV Review Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Decimal) { }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

table 61942 "DOV Review Limit"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Decimal) { InitValue = 79228162514264337593543950335.0; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}
