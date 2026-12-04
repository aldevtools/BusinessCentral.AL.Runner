// Shapes the change leaves refused, apart so that a refusal does not flag the passes of NB EX Tests.
codeunit 50663 "NB EX Refused Tests"
{
    Subtype = Test;

    local procedure Check(Language: Integer; Actual: Text; Want: Text)
    begin
        GlobalLanguage(1033);
        if Actual <> Want then
            Error('got %1, want %2', Actual, Want);
    end;

    local procedure FormatVar(): Text
    var
        E: Enum "NB EX A";
    begin
        E := E::AExtra;
        exit(Format(E));
    end;

    local procedure FormatField(): Text
    var
        R: Record "NB EX Row";
    begin
        R.S := R.S::AExtra;
        exit(Format(R.S));
    end;

    [Test]
    procedure C_Dutch_NlBeOnlyExtValue()
    begin
        GlobalLanguage(1043);
        Check(1043, Format(Enum::"NB EX C"::CBe), 'CBe EN');
    end;

    [Test]
    procedure D_Dutch_BaseUnit_ExtFileHasBaseUnit()
    begin
        GlobalLanguage(1043);
        Check(1043, Format(Enum::"NB EX D"::Draft), 'Draft D NL');
    end;

    [Test]
    procedure D_Dutch_ExtValue_ExtFileHasBaseUnit()
    begin
        GlobalLanguage(1043);
        Check(1043, Format(Enum::"NB EX D"::DExtra), 'DExtra NL');
    end;

    [Test]
    procedure F_Dutch_ExtUnit_EnumAppNoFile()
    begin
        GlobalLanguage(1043);
        Check(1043, Format(Enum::"NB EX F"::FExtra), 'FExtra NL');
    end;

    [Test]
    procedure F_Dutch_Base_EnumAppNoFile()
    begin
        GlobalLanguage(1043);
        Check(1043, Format(Enum::"NB EX F"::Draft), 'Draft F EN');
    end;

    [Test]
    procedure G_Dutch_Evaluate_OrdinalNoValue_NotExtended()
    var
        V: Enum "NB EX G";
        Ok: Boolean;
        Got: Text;
    begin
        V := V::Plain;
        GlobalLanguage(1043);
        Ok := Evaluate(V, '7');
        GlobalLanguage(1033);
        Got := Format(Ok, 0, 9) + ' ' + Format(V.AsInteger());
        if Got <> 'true 7' then
            Error('got %1', Got);
    end;
}
