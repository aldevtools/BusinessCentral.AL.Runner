codeunit 50942 "XDR Tests"
{
    Subtype = Test;

    [Test]
    procedure OrRightTrue_Decimal()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('or-right-true');
        Run(Line);
        if not Cfg.GetResult() then
            Error('or-right-true: the result must be true');
    end;

    [Test]
    procedure OrRightFalse_Refused()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('or-right-false');
        Run(Line);
        if not Cfg.GetResult() then
            Error('or-right-false: the result must be true');
    end;

    [Test]
    procedure OrLeftTrue_XRecRight()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('or-left-true');
        Run(Line);
        if not Cfg.GetResult() then
            Error('or-left-true: the result must be true');
    end;

    [Test]
    procedure IfCondition_OrRightTrue()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('if-or-right-true');
        Run(Line);
        if not Cfg.GetResult() then
            Error('if-or-right-true: the result must be true');
    end;

    [Test]
    procedure OrRightTrue_XRecAgainstLiteral()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('or-const');
        Run(Line);
        if not Cfg.GetResult() then
            Error('or-const: the result must be true');
    end;

    [Test]
    procedure OrRightTrue_Integer()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('or-integer');
        Run(Line);
        if not Cfg.GetResult() then
            Error('or-integer: the result must be true');
    end;

    [Test]
    procedure OrRightTrue_Code()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('or-code');
        Run(Line);
        if not Cfg.GetResult() then
            Error('or-code: the result must be true');
    end;

    [Test]
    procedure OrCodeAgainstGuid_Refused()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('or-code-guid');
        Run(Line);
        if not Cfg.GetResult() then
            Error('or-code-guid: the result must be true');
    end;

    [Test]
    procedure OrCodeAgainstText_RightTrue()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('or-code-text');
        Run(Line);
        if not Cfg.GetResult() then
            Error('or-code-text: the result must be true');
    end;

    [Test]
    procedure OrIntegerAgainstDecimal_RightTrue()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('or-integer-decimal');
        Run(Line);
        if not Cfg.GetResult() then
            Error('or-integer-decimal: the result must be true');
    end;

    [Test]
    procedure OrNestedOnOtherSide_RightTrue()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('or-nested-other-side');
        Run(Line);
        if not Cfg.GetResult() then
            Error('or-nested-other-side: the result must be true');
    end;

    [Test]
    procedure OrRightTrue_Text_Refused()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('or-text');
        Run(Line);
        if not Cfg.GetResult() then
            Error('or-text: the result must be true');
    end;

    [Test]
    procedure OrRightTrue_Date_Refused()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('or-date');
        Run(Line);
        if not Cfg.GetResult() then
            Error('or-date: the result must be true');
    end;

    [Test]
    procedure OrRightTrue_Boolean_Refused()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('or-boolean');
        Run(Line);
        if not Cfg.GetResult() then
            Error('or-boolean: the result must be true');
    end;

    [Test]
    procedure OrRightTrue_GreaterThan()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('or-greater');
        Run(Line);
        if not Cfg.GetResult() then
            Error('or-greater: the result must be true');
    end;

    [Test]
    procedure AndRightFalse_Refused()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('and-right-false');
        Run(Line);
        if not Cfg.GetResult() then
            Error('and-right-false: the result must be true');
    end;

    [Test]
    procedure Xor_Refused()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('xor');
        Run(Line);
        if not Cfg.GetResult() then
            Error('xor: the result must be true');
    end;

    [Test]
    procedure OrBothOperandsXRec_Refused()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('or-both-xrec');
        Run(Line);
        if not Cfg.GetResult() then
            Error('or-both-xrec: the result must be true');
    end;

    [Test]
    procedure OrNested_Refused()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('or-nested');
        Run(Line);
        if not Cfg.GetResult() then
            Error('or-nested: the result must be true');
    end;

    [Test]
    procedure OrCallOperand_Refused()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('or-call-operand');
        Run(Line);
        if not Cfg.GetResult() then
            Error('or-call-operand: the result must be true');
    end;

    [Test]
    procedure OrPlainBooleanField_Refused()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('or-plain-field');
        Run(Line);
        if not Cfg.GetResult() then
            Error('or-plain-field: the result must be true');
    end;

    [Test]
    procedure PlainCompare_Refused()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('plain-compare');
        Run(Line);
        if not Cfg.GetResult() then
            Error('plain-compare: the result must be true');
    end;

    [Test]
    procedure OrOtherRecord_AsMain()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('or-other-record');
        Run(Line);
        if not Cfg.GetResult() then
            Error('or-other-record: the result must be true');
    end;

    [Test]
    procedure OrRightRaises_ErrorStillRaised()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('or-right-raises');
        Prepare(Line);
        asserterror Line.Validate(Mode, 1);
        if GetLastErrorText() <> 'right operand raised' then
            Error('unexpected error: %1', GetLastErrorText());
    end;

    [Test]
    procedure OrRightSideEffect_RunsOnce()
    var
        Line: Record "XDR Line";
        Cfg: Codeunit "XDR Cfg";
    begin
        Cfg.SetShape('or-right-side-effect');
        Run(Line);
        if not Cfg.GetResult() then
            Error('the result must be true');
        if Cfg.GetCalls() <> 1 then
            Error('the right operand must run once, ran %1', Cfg.GetCalls());
    end;

    local procedure Prepare(var Line: Record "XDR Line")
    begin
        Line.DeleteAll();
        Line.Init();
        Line."No." := 1;
        Line.Insert(true);
        Line.Validate(Cost, 5);
        Line.Modify(true);
    end;

    local procedure Run(var Line: Record "XDR Line")
    begin
        Prepare(Line);
        Line.Validate(Mode, 1);
    end;
}
