// DateFormula texts that are only a sign (al-runner issue 12763).
codeunit 50371 "N12762 Formula Tests"
{
    Subtype = Test;

    [Test]
    procedure Evaluate_Used()
    var
        DF: DateFormula;
    begin
        if Evaluate(DF, '<->') then
            Error('true');
        Expect(GetLastErrorText(), 'The date formula ''-'' should include a number.');
    end;

    [Test]
    procedure Evaluate_Statement()
    var
        DF: DateFormula;
    begin
        asserterror Evaluate(DF, '-');
        Expect(GetLastErrorText(), 'The date formula ''-'' should include a number.');
    end;

    [Test]
    procedure Evaluate_NumberNine()
    var
        DF: DateFormula;
    begin
        if Evaluate(DF, '+', 9) then
            Error('true');
        Expect(GetLastErrorText(), 'The date formula ''+'' should include a number.');
    end;

    [Test]
    procedure Evaluate_NumberNine_Statement()
    var
        DF: DateFormula;
    begin
        asserterror Evaluate(DF, '+', 9);
        Expect(GetLastErrorText(), 'The date formula ''+'' should include a number.');
    end;

    [Test]
    procedure Evaluate_RecordField()
    var
        Row: Record "N12762 Row";
    begin
        if Evaluate(Row.DF, '--') then
            Error('true');
        Expect(GetLastErrorText(), 'The date formula ''--'' should include a number.');
    end;

    [Test]
    procedure Evaluate_TextNotInList()
    var
        DF: DateFormula;
    begin
        if Evaluate(DF, '<<->>') then
            Error('true');
    end;

    [Test]
    procedure Evaluate_French()
    var
        DF: DateFormula;
        Old: Integer;
        Ok: Boolean;
    begin
        Old := GlobalLanguage();
        GlobalLanguage(1036);
        Ok := Evaluate(DF, '-');
        GlobalLanguage(Old);
        if Ok then
            Error('true');
        Expect(GetLastErrorText(), '');
    end;

    [Test]
    procedure Evaluate_PinnedPlus()
    var
        DF: DateFormula;
    begin
        if Evaluate(DF, '<+>') then
            Error('true');
    end;

    [Test]
    procedure CalcDate_SignWithoutBrackets()
    begin
        asserterror Message('%1', CalcDate('-', 20260101D));
        Expect(GetLastErrorText(), 'The date formula ''-'' should include a number.');
    end;

    [Test]
    procedure CalcDate_WithBaseDate()
    begin
        asserterror Message('%1', CalcDate('<->', 20260101D));
        Expect(GetLastErrorText(), 'The date formula ''-'' should include a number.');
    end;

    [Test]
    procedure CalcDate_WithoutBaseDate()
    begin
        asserterror Message('%1', CalcDate('<->'));
        Expect(GetLastErrorText(), 'The date formula ''-'' should include a number.');
    end;

    [Test]
    procedure German1D_Used_NoErrorRead()
    var
        DF: DateFormula;
        Old: Integer;
        Ok: Boolean;
    begin
        Old := GlobalLanguage();
        GlobalLanguage(1031);
        Ok := Evaluate(DF, '1D');
        GlobalLanguage(Old);
        if Ok then
            Error('true');
    end;

    [Test]
    procedure German1D_Used_ErrorRead()
    var
        DF: DateFormula;
        Old: Integer;
        Ok: Boolean;
        LastError: Text;
    begin
        Old := GlobalLanguage();
        GlobalLanguage(1031);
        Ok := Evaluate(DF, '1D');
        LastError := GetLastErrorText();
        GlobalLanguage(Old);
        if Ok then
            Error('true');
        if StrPos(LastError, 'muss eine Zeiteinheit enthalten') = 0 then
            Error('got [%1]', LastError);
    end;

    local procedure Expect(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] but got [%2]', Expected, Actual);
    end;
}
