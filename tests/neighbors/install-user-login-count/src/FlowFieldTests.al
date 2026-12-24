codeunit 50301 "LT NC Flow Tests"
{
    Subtype = Test;

    local procedure Check(Shape: Code[50]; Expected: Text)
    var
        R: Record "LT NC Result";
    begin
        if not R.Get(Shape) then
            Error('no row');
        if R.Answer <> Expected then
            Error('%1', R.Answer);
    end;

    [Test]
    procedure CountApproxNamed()
    begin
        Check('COUNTAPPROXNAMED', '2');
    end;

    [Test]
    procedure CountApproxOther()
    begin
        Check('COUNTAPPROXOTHER', '1');
    end;

    [Test]
    procedure CountApproxBlank()
    begin
        Check('COUNTAPPROXBLANK', 'error: You must choose a company before you can access the "LT NC Head" table.');
    end;

    [Test]
    procedure CalcFieldsNamed()
    begin
        Check('CALCFIELDSNAMED', '1 10');
    end;

    [Test]
    procedure CalcFieldsOther()
    begin
        Check('CALCFIELDSOTHER', '1 30');
    end;

    [Test]
    procedure CalcFieldsBlank()
    begin
        Check('CALCFIELDSBLANK', 'error: You must choose a company before you can access the "LT NC Per Company" table.');
    end;

    [Test]
    procedure CountFlowFilterNamed()
    begin
        Check('COUNTFLOWFILTERNAMED', '2');
    end;

    [Test]
    procedure CountFlowFilterBlank()
    begin
        Check('COUNTFLOWFILTERBLANK', 'error: You must choose a company before you can access the "LT NC Head" table.');
    end;

    [Test]
    procedure FindSetAutoNamed()
    begin
        Check('FINDSETAUTONAMED', '10 20 ');
    end;

    [Test]
    procedure FindSetAutoBlank()
    begin
        Check('FINDSETAUTOBLANK', 'error: You must choose a company before you can access the "LT NC Head" table.');
    end;

    [Test]
    procedure PeriodCalcFieldsNamed()
    begin
        Check('PERIODCALCFIELDSNAMED', 'Yes');
    end;

    [Test]
    procedure PeriodCalcFieldsBlank()
    begin
        Check('PERIODCALCFIELDSBLANK', 'error: You must choose a company before you can access the "Accounting Period" table.');
    end;

    [Test]
    procedure PeriodCountFilterNamed()
    begin
        Check('PERIODCOUNTFILTERNAMED', '2');
    end;

    [Test]
    procedure FieldRefCalcNamed()
    begin
        Check('FIELDREFCALCNAMED', '1');
    end;

    [Test]
    procedure FieldRefCalcBlank()
    begin
        Check('FIELDREFCALCBLANK', 'error: You must choose a company before you can access the "LT NC Per Company" table.');
    end;

    [Test]
    procedure FieldRefPeriodCountNamed()
    begin
        Check('FIELDREFPERIODCOUNTNAMED', '36');
    end;

    [Test]
    procedure FieldRefPeriodNamed()
    begin
        Check('FIELDREFPERIODNAMED', 'Yes');
    end;

    [Test]
    procedure RetentionIsEmptyNamed()
    begin
        Check('RETENTIONISEMPTYNAMED', 'No');
    end;

    [Test]
    procedure EmailOutboxFindFirstNamed()
    begin
        Check('EMAILOUTBOXFINDFIRSTNAMED', 'No');
    end;

    [Test]
    procedure GetBySystemIdNamed()
    begin
        Check('GETBYSYSTEMIDNAMED', 'No');
    end;

    [Test]
    procedure GetBySystemIdBlank()
    begin
        Check('GETBYSYSTEMIDBLANK', 'No');
    end;

    [Test]
    procedure TemporaryHeadCalcFields()
    begin
        Check('TEMPORARYHEADCALCFIELDS', '0');
    end;

    [Test]
    procedure GlobalHeadCountApprox()
    begin
        Check('GLOBALHEADCOUNTAPPROX', '0');
    end;

    [Test]
    procedure GlobalHeadCountFlowFilter()
    begin
        Check('GLOBALHEADCOUNTFLOWFILTER', '0');
    end;
}
