codeunit 50661 "NB EX Tests"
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
    procedure A_Dutch_BaseUnit()
    begin
        GlobalLanguage(1043);
        Check(1043, Format(Enum::"NB EX A"::Draft), 'Draft A NL');
    end;

    [Test]
    procedure A_Dutch_BaseNoUnit()
    begin
        GlobalLanguage(1043);
        Check(1043, Format(Enum::"NB EX A"::Plain), 'Plain A EN');
    end;

    [Test]
    procedure A_Dutch_ExtUnit()
    begin
        GlobalLanguage(1043);
        Check(1043, Format(Enum::"NB EX A"::AExtra), 'AExtra NL');
    end;

    [Test]
    procedure A_Dutch_ExtNoUnit()
    begin
        GlobalLanguage(1043);
        Check(1043, Format(Enum::"NB EX A"::APlain), 'APlain EN');
    end;

    [Test]
    procedure A_Belgian_BaseUnit()
    begin
        GlobalLanguage(2067);
        Check(2067, Format(Enum::"NB EX A"::Draft), 'Draft A NL');
    end;

    [Test]
    procedure A_Belgian_ExtUnit()
    begin
        GlobalLanguage(2067);
        Check(2067, Format(Enum::"NB EX A"::AExtra), 'AExtra NL');
    end;

    [Test]
    procedure A_English_ExtUnit()
    begin
        GlobalLanguage(1033);
        Check(1033, Format(Enum::"NB EX A"::AExtra), 'AExtra EN');
    end;

    [Test]
    procedure A_Dutch_EnumVariable()
    begin
        GlobalLanguage(1043);
        Check(1043, FormatVar(), 'AExtra NL');
    end;

    [Test]
    procedure A_Dutch_RecordField()
    begin
        GlobalLanguage(1043);
        Check(1043, FormatField(), 'AExtra NL');
    end;

    [Test]
    procedure A_Dutch_StrSubstNo()
    begin
        GlobalLanguage(1043);
        Check(1043, StrSubstNo('%1', Enum::"NB EX A"::AExtra), 'AExtra NL');
    end;

    [Test]
    procedure B_Belgian_BaseUnit_ExtAppNoFile()
    begin
        GlobalLanguage(2067);
        Check(2067, Format(Enum::"NB EX B"::Draft), 'Draft B NL');
    end;

    [Test]
    procedure B_Belgian_ExtValue_ExtAppNoFile()
    begin
        GlobalLanguage(2067);
        Check(2067, Format(Enum::"NB EX B"::BExtra), 'BExtra EN');
    end;

    [Test]
    procedure B_Dutch_BaseUnit_ExtAppNoFile()
    begin
        GlobalLanguage(1043);
        Check(1043, Format(Enum::"NB EX B"::Draft), 'Draft B NL');
    end;

    [Test]
    procedure C_Belgian_BaseUnit_TwoExtApps()
    begin
        GlobalLanguage(2067);
        Check(2067, Format(Enum::"NB EX C"::Draft), 'Draft C NL');
    end;

    [Test]
    procedure C_Belgian_NlNlExtValue_TwoExtApps()
    begin
        GlobalLanguage(2067);
        Check(2067, Format(Enum::"NB EX C"::CMain), 'CMain NL');
    end;

    [Test]
    procedure C_Belgian_NlBeExtValue_TwoExtApps()
    begin
        GlobalLanguage(2067);
        Check(2067, Format(Enum::"NB EX C"::CBe), 'CBe BE');
    end;

    [Test]
    procedure C_Dutch_BaseUnit_TwoExtApps()
    begin
        GlobalLanguage(1043);
        Check(1043, Format(Enum::"NB EX C"::Draft), 'Draft C NL');
    end;

    [Test]
    procedure A_Dutch_Evaluate_ExtCaption()
    var
        V: Enum "NB EX A";
        Ok: Boolean;
        Got: Text;
    begin
        V := V::Plain;
        GlobalLanguage(1043);
        Ok := Evaluate(V, 'AExtra NL');
        GlobalLanguage(1033);
        Got := Format(Ok, 0, 9) + ' ' + Format(V.AsInteger());
        if Got <> 'true 10' then
            Error('got %1', Got);
    end;

    [Test]
    procedure A_Dutch_Evaluate_BaseEnglish()
    var
        V: Enum "NB EX A";
        Ok: Boolean;
        Got: Text;
    begin
        V := V::Plain;
        GlobalLanguage(1043);
        Ok := Evaluate(V, 'Draft A EN');
        GlobalLanguage(1033);
        Got := Format(Ok, 0, 9) + ' ' + Format(V.AsInteger());
        if Got <> 'false 1' then
            Error('got %1', Got);
    end;

    [Test]
    procedure A_Dutch_Evaluate_ExtNoUnitEnglish()
    var
        V: Enum "NB EX A";
        Ok: Boolean;
        Got: Text;
    begin
        V := V::Plain;
        GlobalLanguage(1043);
        Ok := Evaluate(V, 'APlain EN');
        GlobalLanguage(1033);
        Got := Format(Ok, 0, 9) + ' ' + Format(V.AsInteger());
        if Got <> 'true 11' then
            Error('got %1', Got);
    end;

    [Test]
    procedure B_Belgian_Evaluate_ExtAppNoFile()
    var
        V: Enum "NB EX B";
        Ok: Boolean;
        Got: Text;
    begin
        V := V::Plain;
        GlobalLanguage(2067);
        Ok := Evaluate(V, 'BExtra EN');
        GlobalLanguage(1033);
        Got := Format(Ok, 0, 9) + ' ' + Format(V.AsInteger());
        if Got <> 'true 10' then
            Error('got %1', Got);
    end;

    [Test]
    procedure C_Belgian_Evaluate_NlBe()
    var
        V: Enum "NB EX C";
        Ok: Boolean;
        Got: Text;
    begin
        V := V::Plain;
        GlobalLanguage(2067);
        Ok := Evaluate(V, 'CBe BE');
        GlobalLanguage(1033);
        Got := Format(Ok, 0, 9) + ' ' + Format(V.AsInteger());
        if Got <> 'true 20' then
            Error('got %1', Got);
    end;

    [Test]
    procedure A_Dutch_Evaluate_ExtOrdinal()
    var
        V: Enum "NB EX A";
        Ok: Boolean;
        Got: Text;
    begin
        V := V::Plain;
        GlobalLanguage(1043);
        Ok := Evaluate(V, '10');
        GlobalLanguage(1033);
        Got := Format(Ok, 0, 9) + ' ' + Format(V.AsInteger());
        if Got <> 'true 10' then
            Error('got %1', Got);
    end;

    [Test]
    procedure A_Dutch_Evaluate_BaseOrdinal()
    var
        V: Enum "NB EX A";
        Ok: Boolean;
        Got: Text;
    begin
        V := V::Plain;
        GlobalLanguage(1043);
        Ok := Evaluate(V, '0');
        GlobalLanguage(1033);
        Got := Format(Ok, 0, 9) + ' ' + Format(V.AsInteger());
        if Got <> 'true 0' then
            Error('got %1', Got);
    end;

    [Test]
    procedure G_Dutch_Evaluate_Ordinal_NotExtended()
    var
        V: Enum "NB EX G";
        Ok: Boolean;
        Got: Text;
    begin
        V := V::Plain;
        GlobalLanguage(1043);
        Ok := Evaluate(V, '0');
        GlobalLanguage(1033);
        Got := Format(Ok, 0, 9) + ' ' + Format(V.AsInteger());
        if Got <> 'true 0' then
            Error('got %1', Got);
    end;

    [Test]
    procedure G_Dutch_Evaluate_Caption_NotExtended()
    var
        V: Enum "NB EX G";
        Ok: Boolean;
        Got: Text;
    begin
        V := V::Plain;
        GlobalLanguage(1043);
        Ok := Evaluate(V, 'Draft G NL');
        GlobalLanguage(1033);
        Got := Format(Ok, 0, 9) + ' ' + Format(V.AsInteger());
        if Got <> 'true 0' then
            Error('got %1', Got);
    end;

    [Test]
    procedure A_Dutch_TestField_ExtValue()
    var
        R: Record "NB EX Row";
    begin
        R.S := R.S::AExtra;
        GlobalLanguage(1043);
        R.TestField(S, R.S::AExtra);
        GlobalLanguage(1033);
    end;
}
