codeunit 78757 "BE Neighbor Tests"
{
    Subtype = Test;

    var
        Shared: Enum "BE Space First";
        SharedArray: array[2] of Enum "BE Space First";

    local procedure Check(Actual: Integer)
    begin
        if Actual <> 0 then
            Error('got %1', Actual);
    end;

    [Test]
    procedure GlobalStatementTwoSpaces()
    begin
        Shared := Shared::Last;
        Evaluate(Shared, '  ');
        Check(Shared.AsInteger());
    end;

    [Test]
    procedure ValueParameterStatementTab()
    var
        Tab: Text[1];
    begin
        Tab[1] := 9;
        InValueParameter(Shared::Last, Tab);
    end;

    local procedure InValueParameter(E: Enum "BE Space First"; Word: Text)
    begin
        Evaluate(E, Word);
        Check(E.AsInteger());
    end;

    [Test]
    procedure VarParameterUsed()
    var
        E: Enum "BE Space First";
    begin
        E := E::Last;
        InVarParameter(E);
        Check(E.AsInteger());
    end;

    local procedure InVarParameter(var E: Enum "BE Space First")
    var
        Ok: Boolean;
    begin
        Ok := Evaluate(E, ' ');
    end;

    [Test]
    procedure NamedReturnValue()
    begin
        Check(Returned().AsInteger());
    end;

    local procedure Returned() E: Enum "BE Space First"
    begin
        E := E::Last;
        Evaluate(E, ' ');
    end;

    [Test]
    procedure GlobalArrayElement()
    begin
        SharedArray[2] := SharedArray[2] ::Last;
        Evaluate(SharedArray[2], ' ');
        Check(SharedArray[2].AsInteger());
    end;

    [Test]
    procedure RecordArrayElementFieldStatement()
    var
        Rows: array[2] of Record "BE Row" temporary;
    begin
        Rows[2].Kind := Rows[2].Kind::Last;
        Evaluate(Rows[2].Kind, '  ');
        Check(Rows[2].Kind.AsInteger());
    end;

    // The reporter's other shape: a record field, one space, the result unused.
    [Test]
    procedure RecordFieldStatementOneSpace()
    var
        Row: Record "BE Row" temporary;
    begin
        Row.Kind := Row.Kind::Last;
        Evaluate(Row.Kind, ' ');
        Check(Row.Kind.AsInteger());
    end;

    // The shapes below keep main's answer.

    [Test]
    procedure GlobalEmptyMidStatementSpace()
    var
        E: Enum "BE Empty Mid";
    begin
        E := E::Last;
        InEmptyMidParameter(E, ' ');
    end;

    local procedure InEmptyMidParameter(E: Enum "BE Empty Mid"; Word: Text)
    begin
        Evaluate(E, Word);
        if E.AsInteger() <> 1 then
            Error('got %1', E.AsInteger());
    end;

    [Test]
    procedure ParameterEmptyMidUsed()
    var
        E: Enum "BE Empty Mid";
    begin
        E := E::Last;
        EmptyMidUsed(E);
    end;

    local procedure EmptyMidUsed(E: Enum "BE Empty Mid")
    begin
        if Evaluate(E, '') then
            Error('got %1', E.AsInteger());
    end;

    [Test]
    procedure ParameterTwoBlankMembers()
    var
        E: Enum "BE Two Blank";
    begin
        InTwoBlankParameter(E);
    end;

    local procedure InTwoBlankParameter(E: Enum "BE Two Blank")
    begin
        E := E::Last;
        Evaluate(E, ' ');
        Check(E.AsInteger());
    end;

    [Test]
    procedure ParameterExtendedEnum()
    var
        E: Enum "BE Extended";
    begin
        InExtendedParameter(E);
    end;

    local procedure InExtendedParameter(E: Enum "BE Extended")
    begin
        E := E::Last;
        Evaluate(E, ' ');
        Check(E.AsInteger());
    end;

    [Test]
    procedure GlobalOtherLanguage()
    var
        Previous: Integer;
    begin
        Previous := GlobalLanguage(1031);
        Shared := Shared::Last;
        Evaluate(Shared, ' ');
        GlobalLanguage(Previous);
        Check(Shared.AsInteger());
    end;

    [Test]
    procedure GlobalFormatNumberNine()
    begin
        Shared := Shared::Last;
        Evaluate(Shared, ' ', 9);
        Check(Shared.AsInteger());
    end;

    [Test]
    procedure FieldRefTarget()
    var
        Row: Record "BE Row" temporary;
        Ref: RecordRef;
        Fld: FieldRef;
        Ok: Boolean;
    begin
        Row.Kind := Row.Kind::Last;
        Ref.GetTable(Row);
        Fld := Ref.Field(2);
        Ok := Evaluate(Fld, ' ');
        Check(Fld.Value());
    end;
}
