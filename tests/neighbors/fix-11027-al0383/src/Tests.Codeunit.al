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
}
