// One test per cell of codeunit "NB DVR Probe". Measured_* and the cells codeunit 73116 of corpus pull request 1669 measures
// (round 3) expect BC's reading; the others change one fact and expect what main gives.
codeunit 97962 "NB DVR Tests"
{
    Subtype = Test;

    var
        Probe: Codeunit "NB DVR Probe";

    [Test]
    procedure Measured_FieldVarSet1e16()
    begin
        Expect('field_varset_1e16', 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Measured_FieldVarSetBack()
    begin
        Expect('field_varset_back', 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Measured_FieldVarLeave()
    begin
        Expect('field_varleave', 'ok: 1');
    end;

    [Test]
    procedure Measured_TempVarSet1e16()
    begin
        Expect('temp_varset_1e16', 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Measured_VariableVarSet1e16()
    begin
        Expect('varset_1e16', 'ok: big 10 e15');
    end;

    [Test]
    procedure Value_Negative1e16()
    begin
        Expect('field_varset_neg1e16', 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: -10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Value_FieldMax()
    begin
        Expect('field_varset_max', 'ok: 999,999,999,999,999.99');
    end;

    [Test]
    procedure Value_JustPast()
    begin
        Expect('field_varset_justpast', 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 999,999,999,999,999.995. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Value_JustPastLiteral()
    begin
        Expect('field_varset_literal995', 'ok: big 0.999999999999999995 e15');
    end;

    [Test]
    procedure Param_Past32()
    begin
        Expect('field_varset_param33', 'ok: big 10 e15');
    end;

    [Test]
    procedure Write_CompoundAdd()
    begin
        Expect('field_varadd', 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,001. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Write_Expression()
    begin
        Expect('field_varexpr', 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Write_PassedOn()
    begin
        Expect('field_passon', 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Write_Evaluate()
    begin
        Expect('field_evaluate', 'E: The value "10000000000000000" can''t be evaluated into type Decimal. | Evaluate; after 1');
    end;

    [Test]
    procedure Caller_NotTryFunction()
    begin
        Expect('field_plaincaller', 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Callee_OtherCodeunit()
    begin
        Expect('field_othercu', 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Callee_TryFunction()
    begin
        Expect('field_trycallee', 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Callee_EventSubscriber()
    begin
        Expect('field_event', 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Callee_Interface()
    begin
        Expect('field_iface', 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Record_LocalVariable()
    begin
        Expect('local_varset_1e16', 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Record_GlobalVariable()
    begin
        Expect('global_varset_1e16', 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Field_WithCaption()
    begin
        Expect('capt_varset_1e16', 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Field_WithMaxValue()
    begin
        Expect('maxv_varset_1e16', 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Field_Integer()
    begin
        Expect('int_varset_max', 'ok: 2147483647');
    end;

    [Test]
    procedure Record_LocalVariable_SetBack()
    begin
        Expect('local_setback', 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Write_PassedOn_SetBack()
    begin
        Expect('field_passon_back', 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Callee_EventSubscriber_SetBack()
    begin
        Expect('field_event_back', 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    // Review round 1. Each keeps main's answer; the expected text is main's.
    [Test]
    procedure Caller_TryFunctionResultDiscarded()
    begin
        // Corpus PR 1669 VarArg_TryResultDiscarded `discard_field_varset_1e16_error`: the error leaves the discarded TryFunction.
        asserterror Probe.WrapDiscarded();
        if GetLastErrorText() + ' | ' + GetLastErrorCode() <> 'The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange' then
            Error('%1 | %2', GetLastErrorText(), GetLastErrorCode());
    end;

    [Test]
    procedure Caller_TryFunctionInAssertError()
    begin
        // Corpus PR 1669 VarArg_CallerAndRecordOrigin `asserterror_field_varset_1e16`.
        if Probe.WrapInAssertError() <> 'OutsidePermittedRange; after 1' then
            Error('%1', Probe.WrapInAssertError());
    end;

    [Test]
    procedure Record_GlobalOfTryFunctionCaller()
    begin
        // Corpus PR 1669 VarArg_CallerAndRecordOrigin `globalrow_field_varset_1e16`.
        if Probe.WrapUsedGlobal() <> 'OutsidePermittedRange; after 1' then
            Error('%1', Probe.WrapUsedGlobal());
    end;

    [Test]
    procedure Field_HeldOutOfRange_Leave()
    begin
        if Probe.HeldLeave() <> 'big 10 e15' then
            Error('%1', Probe.HeldLeave());
    end;

    local procedure Expect(Name: Text; Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Probe.Cell(Name);
        if Actual <> Expected then
            Error('%1: expected <%2>, got <%3>', Name, Expected, Actual);
    end;
}
