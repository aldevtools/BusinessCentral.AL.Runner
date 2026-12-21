codeunit 50150 "NB Option Tests"
{
    Subtype = Test;

    [Test]
    procedure FlowFieldsWithAcceptedValues()
    var
        Src: Record "NB Src";
        Host: Record "NB Host";
    begin
        Src.Id := 1;
        Src.Opt := Src.Opt::B;
        Src.Kind := Src.Kind::B;
        Src.Amt := 5;
        Src.Insert();
        Host.Id := 1;
        Host.Insert();
        Host.CalcFields(SumConst, SumFilter, Has);
        if (Host.SumConst <> 5) or (Host.SumFilter <> 0) then
            Error('sum %1 %2', Host.SumConst, Host.SumFilter);
    end;

    [Test]
    procedure RelationsWithAcceptedValuesValidate()
    var
        Host: Record "NB Host";
    begin
        Host.Id := 2;
        Host.Insert();
        Host.Validate(RelOptConst, '');
        Host.Validate(RelOptOrdinal, '');
        Host.Validate(RelEnumExt, '');
    end;

    [Test]
    procedure QuotedSeparatorsStayInOneLiteral()
    var
        Host: Record "NB Wide Host";
    begin
        Host.Id := 10;
        Host.Insert();
        Host.CalcFields(SumQuotedSeparator, SumQuotedAnd, SumQuotedRange, SumQuotedList, SumQuotedAfterBare);
    end;

    [Test]
    procedure OrdinalsWithLeadingZeros()
    var
        Host: Record "NB Wide Host";
    begin
        Host.Id := 11;
        Host.Insert();
        Host.CalcFields(SumZeros, SumLeadingZero, SumMinusZero);
    end;

    [Test]
    procedure EnumOrdinalsAtAnyWidth()
    var
        Host: Record "NB Wide Host";
    begin
        Host.Id := 12;
        Host.Insert();
        Host.CalcFields(SumEnumBigOrdinal, SumEnumLeadingZeros, SumEnumRange);
    end;

    [Test]
    procedure NonAsciiMembers()
    var
        Host: Record "NB Wide Host";
    begin
        Host.Id := 13;
        Host.Insert();
        Host.CalcFields(SumWide, SumWideBare);
    end;

    [Test]
    procedure QualifiedOperandsAtEveryPosition()
    var
        Host: Record "NB Wide Host";
    begin
        Host.Id := 14;
        Host.Insert();
        Host.CalcFields(SumQualifiedAlone, SumQualifiedNegated, SumQualifiedRange, SumQualifiedOr, SumQualifiedAnd, SumQualifiedOther);
    end;

    [Test]
    procedure WhereConditionsOfOperandShapes()
    var
        Host: Record "NB Wide Host";
    begin
        Host.Id := 15;
        Host.Insert();
        Host.Validate(RelQuotedSeparator, 0);
        Host.Validate(RelQualifiedOr, 0);
    end;

    [Test]
    procedure RelationTargetOfAnotherNamespace()
    var
        Host: Record "NB Ns Host";
    begin
        Host.Id := 16;
        Host.Insert();
        Host.Validate(ThroughUsing, 0);
        Host.Validate(FullName, 0);
        Host.Validate(TableOnly, '');
    end;
}
