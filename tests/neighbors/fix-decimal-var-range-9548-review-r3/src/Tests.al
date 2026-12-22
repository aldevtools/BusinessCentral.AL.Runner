// One test per cell of corpus pull request 1669 (codeunit 73116 "LT DOX Var Tests" and VarArgument_Cells), with BC's reading.
codeunit 50526 "NB DVR3 Tests"
{
    Subtype = Test;

    var
        Probe: Codeunit "NB DVR3 Var Probe";

    [Test]
    procedure Cell_FieldVarsetNeg1e16()
    begin
        Check('field_varset_neg1e16', Probe.Cell('field_varset_neg1e16'), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: -10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Cell_LocalVarset1e16()
    begin
        Check('local_varset_1e16', Probe.Cell('local_varset_1e16'), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after not readable');
    end;

    [Test]
    procedure Cell_GlobalVarset1e16()
    begin
        Check('global_varset_1e16', Probe.Cell('global_varset_1e16'), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Cell_FieldPlaincaller1e16()
    begin
        Check('field_plaincaller_1e16', Probe.Cell('field_plaincaller_1e16'), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Cell_FieldOthercodeunit1e16()
    begin
        Check('field_othercodeunit_1e16', Probe.Cell('field_othercodeunit_1e16'), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Cell_FieldInterface1e16()
    begin
        Check('field_interface_1e16', Probe.Cell('field_interface_1e16'), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Cell_FieldEvent1e16()
    begin
        Check('field_event_1e16', Probe.Cell('field_event_1e16'), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Cell_FieldEventBack()
    begin
        Check('field_event_back', Probe.Cell('field_event_back'), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Cell_FieldTrycallee1e16()
    begin
        Check('field_trycallee_1e16', Probe.Cell('field_trycallee_1e16'), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Cell_PropTableproc1e16()
    begin
        Check('prop_tableproc_1e16', Probe.Cell('prop_tableproc_1e16'), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Cell_FieldPlusassign1e16()
    begin
        Check('field_plusassign_1e16', Probe.Cell('field_plusassign_1e16'), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,001. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Cell_FieldTimes101e15()
    begin
        Check('field_times10_1e15', Probe.Cell('field_times10_1e15'), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Cell_FieldEvaluateBack()
    begin
        Check('field_evaluate_back', Probe.Cell('field_evaluate_back'), 'E: The value "10000000000000000" can''t be evaluated into type Decimal. | Evaluate; after 1');
    end;

    [Test]
    procedure Cell_FieldPasson1e16()
    begin
        Check('field_passon_1e16', Probe.Cell('field_passon_1e16'), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Cell_FieldPassonBack()
    begin
        Check('field_passon_back', Probe.Cell('field_passon_back'), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Cell_PropCaption1e16()
    begin
        Check('prop_caption_1e16', Probe.Cell('prop_caption_1e16'), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Cell_PropMax500()
    begin
        Check('prop_max_500', Probe.Cell('prop_max_500'), 'ok: 500');
    end;

    [Test]
    procedure Cell_PropMax1e16()
    begin
        Check('prop_max_1e16', Probe.Cell('prop_max_1e16'), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Cell_PropMaxint500()
    begin
        Check('prop_maxint_500', Probe.Cell('prop_maxint_500'), 'ok: 500');
    end;

    [Test]
    procedure Cell_FieldVarset995()
    begin
        Check('field_varset_995', Probe.Cell('field_varset_995'), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 999,999,999,999,999.995. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Cell_FieldListget1e16()
    begin
        Check('field_listget_1e16', Probe.Cell('field_listget_1e16'), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Cell_FieldListgetBack()
    begin
        Check('field_listget_back', Probe.Cell('field_listget_back'), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Cell_FieldVarset1e16()
    begin
        Check('field_varset_1e16', Probe.Cell('field_varset_1e16'), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure Cell_FieldVarleave()
    begin
        Check('field_varleave', Probe.Cell('field_varleave'), 'ok: 1');
    end;

    [Test]
    procedure Discard_FieldVarset1e16Error()
    begin
        asserterror Probe.DiscardCell('field_varset_1e16');
        Check('discard_field_varset_1e16_error', GetLastErrorText() + ' | ' + GetLastErrorCode(), 'The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange');
    end;

    [Test]
    procedure Discard_FieldVarleave()
    begin
        Check('discard_field_varleave', Probe.DiscardCell('field_varleave'), 'reached: 1');
    end;

    [Test]
    procedure Asserterror_FieldVarset1e16()
    begin
        Check('asserterror_field_varset_1e16', Probe.AsserterrorCell('field_varset_1e16'), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure GlobalRow_FieldVarset1e16()
    begin
        Check('globalrow_field_varset_1e16', Probe.GlobalRowCell('field_varset_1e16'), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure VarRow_FieldVarset1e16()
    var
        Row: Record "NB DVR3 Row";
    begin
        Check('varrow_field_varset_1e16', Probe.VarRowCell('field_varset_1e16', Row), 'E: The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99. | OutsidePermittedRange; after 1');
    end;

    local procedure Check(Name: Text; Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1: expected <%2>, got <%3>', Name, Expected, Actual);
    end;
}
