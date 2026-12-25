codeunit 50120 "BVC Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "BVC Log";
        Events: Codeunit "BVC Events";
        Taker: Codeunit "BVC Taker";

    [Test]
    procedure Plain_StoredToStored()
    begin
        RunState('Plain_StoredToStored', 0, false, false);
    end;

    [Test]
    procedure Plain_StoredToTemporary()
    begin
        RunState('Plain_StoredToTemporary', 0, false, true);
    end;

    [Test]
    procedure Plain_TemporaryToStored()
    begin
        RunState('Plain_TemporaryToStored', 0, true, false);
    end;

    [Test]
    procedure Plain_TemporaryToTemporary()
    begin
        RunState('Plain_TemporaryToTemporary', 0, true, true);
    end;

    [Test]
    procedure FiltersGroup0And2_StoredToStored()
    begin
        RunState('FiltersGroup0And2_StoredToStored', 1, false, false);
    end;

    [Test]
    procedure FiltersGroup0And2_StoredToTemporary()
    begin
        RunState('FiltersGroup0And2_StoredToTemporary', 1, false, true);
    end;

    [Test]
    procedure FiltersGroup0And2_TemporaryToStored()
    begin
        RunState('FiltersGroup0And2_TemporaryToStored', 1, true, false);
    end;

    [Test]
    procedure FiltersGroup0And2_TemporaryToTemporary()
    begin
        RunState('FiltersGroup0And2_TemporaryToTemporary', 1, true, true);
    end;

    [Test]
    procedure KeyDescending_StoredToStored()
    begin
        RunState('KeyDescending_StoredToStored', 2, false, false);
    end;

    [Test]
    procedure KeyDescending_StoredToTemporary()
    begin
        RunState('KeyDescending_StoredToTemporary', 2, false, true);
    end;

    [Test]
    procedure KeyDescending_TemporaryToStored()
    begin
        RunState('KeyDescending_TemporaryToStored', 2, true, false);
    end;

    [Test]
    procedure KeyDescending_TemporaryToTemporary()
    begin
        RunState('KeyDescending_TemporaryToTemporary', 2, true, true);
    end;

    [Test]
    procedure MarkedOnly_StoredToStored()
    begin
        RunState('MarkedOnly_StoredToStored', 3, false, false);
    end;

    [Test]
    procedure MarkedOnly_StoredToTemporary()
    begin
        RunState('MarkedOnly_StoredToTemporary', 3, false, true);
    end;

    [Test]
    procedure MarkedOnly_TemporaryToStored()
    begin
        RunState('MarkedOnly_TemporaryToStored', 3, true, false);
    end;

    [Test]
    procedure MarkedOnly_TemporaryToTemporary()
    begin
        RunState('MarkedOnly_TemporaryToTemporary', 3, true, true);
    end;

    [Test]
    procedure LoadFieldsThenGet_StoredToStored()
    begin
        RunState('LoadFieldsThenGet_StoredToStored', 4, false, false);
    end;

    [Test]
    procedure LoadFieldsThenGet_StoredToTemporary()
    begin
        RunState('LoadFieldsThenGet_StoredToTemporary', 4, false, true);
    end;

    [Test]
    procedure LoadFieldsThenGet_TemporaryToStored()
    begin
        RunState('LoadFieldsThenGet_TemporaryToStored', 4, true, false);
    end;

    [Test]
    procedure LoadFieldsThenGet_TemporaryToTemporary()
    begin
        RunState('LoadFieldsThenGet_TemporaryToTemporary', 4, true, true);
    end;

    [Test]
    procedure GetThenLoadFields_StoredToStored()
    begin
        RunState('GetThenLoadFields_StoredToStored', 5, false, false);
    end;

    [Test]
    procedure GetThenLoadFields_StoredToTemporary()
    begin
        RunState('GetThenLoadFields_StoredToTemporary', 5, false, true);
    end;

    [Test]
    procedure GetThenLoadFields_TemporaryToStored()
    begin
        RunState('GetThenLoadFields_TemporaryToStored', 5, true, false);
    end;

    [Test]
    procedure GetThenLoadFields_TemporaryToTemporary()
    begin
        RunState('GetThenLoadFields_TemporaryToTemporary', 5, true, true);
    end;

    [Test]
    procedure AutoCalcThenGet_StoredToStored()
    begin
        RunState('AutoCalcThenGet_StoredToStored', 6, false, false);
    end;

    [Test]
    procedure AutoCalcThenGet_StoredToTemporary()
    begin
        RunState('AutoCalcThenGet_StoredToTemporary', 6, false, true);
    end;

    [Test]
    procedure AutoCalcThenGet_TemporaryToStored()
    begin
        RunState('AutoCalcThenGet_TemporaryToStored', 6, true, false);
    end;

    [Test]
    procedure AutoCalcThenGet_TemporaryToTemporary()
    begin
        RunState('AutoCalcThenGet_TemporaryToTemporary', 6, true, true);
    end;

    [Test]
    procedure GetThenAutoCalc_StoredToStored()
    begin
        RunState('GetThenAutoCalc_StoredToStored', 7, false, false);
    end;

    [Test]
    procedure GetThenAutoCalc_StoredToTemporary()
    begin
        RunState('GetThenAutoCalc_StoredToTemporary', 7, false, true);
    end;

    [Test]
    procedure GetThenAutoCalc_TemporaryToStored()
    begin
        RunState('GetThenAutoCalc_TemporaryToStored', 7, true, false);
    end;

    [Test]
    procedure GetThenAutoCalc_TemporaryToTemporary()
    begin
        RunState('GetThenAutoCalc_TemporaryToTemporary', 7, true, true);
    end;

    [Test]
    procedure OtherCompany_StoredToStored()
    begin
        RunState('OtherCompany_StoredToStored', 8, false, false);
    end;

    [Test]
    procedure OtherCompany_StoredToTemporary()
    begin
        RunState('OtherCompany_StoredToTemporary', 8, false, true);
    end;

    [Test]
    procedure OtherCompany_TemporaryToStored()
    begin
        RunState('OtherCompany_TemporaryToStored', 8, true, false);
    end;

    [Test]
    procedure OtherCompany_TemporaryToTemporary()
    begin
        RunState('OtherCompany_TemporaryToTemporary', 8, true, true);
    end;

    [Test]
    procedure RepeatableRead_StoredToStored()
    begin
        RunState('RepeatableRead_StoredToStored', 9, false, false);
    end;

    [Test]
    procedure RepeatableRead_StoredToTemporary()
    begin
        RunState('RepeatableRead_StoredToTemporary', 9, false, true);
    end;

    [Test]
    procedure RepeatableRead_TemporaryToStored()
    begin
        RunState('RepeatableRead_TemporaryToStored', 9, true, false);
    end;

    [Test]
    procedure RepeatableRead_TemporaryToTemporary()
    begin
        RunState('RepeatableRead_TemporaryToTemporary', 9, true, true);
    end;

    [Test]
    procedure UpdLockAndFilter_StoredToStored()
    begin
        RunState('UpdLockAndFilter_StoredToStored', 10, false, false);
    end;

    [Test]
    procedure UpdLockAndFilter_StoredToTemporary()
    begin
        RunState('UpdLockAndFilter_StoredToTemporary', 10, false, true);
    end;

    [Test]
    procedure UpdLockAndFilter_TemporaryToStored()
    begin
        RunState('UpdLockAndFilter_TemporaryToStored', 10, true, false);
    end;

    [Test]
    procedure UpdLockAndFilter_TemporaryToTemporary()
    begin
        RunState('UpdLockAndFilter_TemporaryToTemporary', 10, true, true);
    end;

    [Test]
    procedure CalcFields_StoredToStored()
    begin
        RunState('CalcFields_StoredToStored', 11, false, false);
    end;

    [Test]
    procedure CalcFields_StoredToTemporary()
    begin
        RunState('CalcFields_StoredToTemporary', 11, false, true);
    end;

    [Test]
    procedure CalcFields_TemporaryToStored()
    begin
        RunState('CalcFields_TemporaryToStored', 11, true, false);
    end;

    [Test]
    procedure CalcFields_TemporaryToTemporary()
    begin
        RunState('CalcFields_TemporaryToTemporary', 11, true, true);
    end;

    [Test]
    procedure FilterGroup4_StoredToStored()
    begin
        RunState('FilterGroup4_StoredToStored', 12, false, false);
    end;

    [Test]
    procedure FilterGroup4_StoredToTemporary()
    begin
        RunState('FilterGroup4_StoredToTemporary', 12, false, true);
    end;

    [Test]
    procedure FilterGroup4_TemporaryToStored()
    begin
        RunState('FilterGroup4_TemporaryToStored', 12, true, false);
    end;

    [Test]
    procedure FilterGroup4_TemporaryToTemporary()
    begin
        RunState('FilterGroup4_TemporaryToTemporary', 12, true, true);
    end;

    [Test]
    procedure Together_StoredToStored()
    begin
        RunState('Together_StoredToStored', 13, false, false);
    end;

    [Test]
    procedure Together_StoredToTemporary()
    begin
        RunState('Together_StoredToTemporary', 13, false, true);
    end;

    [Test]
    procedure Together_TemporaryToStored()
    begin
        RunState('Together_TemporaryToStored', 13, true, false);
    end;

    [Test]
    procedure Together_TemporaryToTemporary()
    begin
        RunState('Together_TemporaryToTemporary', 13, true, true);
    end;

    [Test]
    procedure Callers_FiltersGroup0And2()
    begin
        RunCallers('Callers_FiltersGroup0And2', 1);
    end;

    [Test]
    procedure Callers_KeyDescending()
    begin
        RunCallers('Callers_KeyDescending', 2);
    end;

    [Test]
    procedure Callers_MarkedOnly()
    begin
        RunCallers('Callers_MarkedOnly', 3);
    end;

    [Test]
    procedure Callers_LoadFieldsThenGet()
    begin
        RunCallers('Callers_LoadFieldsThenGet', 4);
    end;

    [Test]
    procedure Callers_AutoCalcThenGet()
    begin
        RunCallers('Callers_AutoCalcThenGet', 6);
    end;

    [Test]
    procedure Callers_RepeatableRead()
    begin
        RunCallers('Callers_RepeatableRead', 9);
    end;

    [Test]
    procedure Callers_FilterGroup4()
    begin
        RunCallers('Callers_FilterGroup4', 12);
    end;

    [Test]
    procedure Buffer_Plain()
    begin
        RunBuffer('Buffer_Plain', 0);
    end;

    [Test]
    procedure Buffer_KeyDescending()
    begin
        RunBuffer('Buffer_KeyDescending', 1);
    end;

    [Test]
    procedure Buffer_AutoCalc()
    begin
        RunBuffer('Buffer_AutoCalc', 2);
    end;

    [Test]
    procedure Buffer_RepeatableRead()
    begin
        RunBuffer('Buffer_RepeatableRead', 3);
    end;

    [Test]
    procedure Buffer_Filter()
    begin
        RunBuffer('Buffer_Filter', 4);
    end;

    [Test]
    procedure Buffer_LoadFields()
    begin
        RunBuffer('Buffer_LoadFields', 5);
    end;

    [Test]
    procedure Pair_Codeunit()
    var
        Row: Record "BVC Row";
    begin
        Start(0);
        Row.Txt := 'own';
        Events.OnPair(Row, Row);
        Check('Pair_Codeunit', Log.All() + 'after=' + Row.Txt);
    end;

    [Test]
    procedure Pair_TemporaryParameter()
    var
        Row: Record "BVC Row";
    begin
        Start(0);
        Row.Txt := 'own';
        Events.OnPairTemp(Row, Row);
        Check('Pair_TemporaryParameter', Log.All() + 'after=' + Row.Txt);
    end;

    [Test]
    procedure Pair_Business()
    var
        Row: Record "BVC Row";
    begin
        Start(0);
        Row.Txt := 'own';
        Events.OnPairBusiness(Row, Row);
        Check('Pair_Business', Log.All() + 'after=' + Row.Txt);
    end;

    [Test]
    procedure Pair_Internal()
    var
        Row: Record "BVC Row";
    begin
        Start(0);
        Row.Txt := 'own';
        Events.OnPairInternal(Row, Row);
        Check('Pair_Internal', Log.All() + 'after=' + Row.Txt);
    end;

    [Test]
    procedure Pair_Isolated()
    var
        Row: Record "BVC Row";
    begin
        Start(0);
        Row.Txt := 'own';
        Events.OnPairIsolated(Row, Row);
        Check('Pair_Isolated', Log.All() + 'after=' + Row.Txt);
    end;

    [Test]
    procedure Pair_Table()
    var
        Row: Record "BVC Row";
    begin
        Start(0);
        Row.Txt := 'own';
        Row.Raise(Row);
        Check('Pair_Table', Log.All() + 'after=' + Row.Txt);
    end;

    [Test]
    procedure Pair_Report()
    var
        Row: Record "BVC Row";
        Rep: Report "BVC Report";
    begin
        Start(0);
        Row.Txt := 'own';
        Rep.Raise(Row);
        Check('Pair_Report', Log.All() + 'after=' + Row.Txt);
    end;

    [Test]
    procedure Pair_Page()
    var
        Row: Record "BVC Row";
        Pag: Page "BVC Page";
    begin
        Start(0);
        Row.Txt := 'own';
        Pag.Raise(Row);
        Check('Pair_Page', Log.All() + 'after=' + Row.Txt);
    end;

    [Test]
    procedure Pair_Forwarded()
    var
        Row: Record "BVC Row";
    begin
        Start(0);
        Row.Txt := 'own';
        Log.Raw('forwarded=' + Events.Forward(Row));
        Check('Pair_Forwarded', Log.All() + 'after=' + Row.Txt);
    end;

    [Test]
    procedure Pair_Variant()
    var
        Row: Record "BVC Row";
    begin
        Start(0);
        Row.Txt := 'own';
        Events.OnVariant(Row, Row);
        Check('Pair_Variant', Log.All() + 'after=' + Row.Txt);
    end;

    [Test]
    procedure Pair_VarPublisher()
    var
        Row: Record "BVC Row";
    begin
        Start(0);
        Row.Txt := 'own';
        Events.OnVarPublisher(Row);
        Check('Pair_VarPublisher', Log.All() + 'after=' + Row.Txt);
    end;

    [Test]
    procedure Pair_OwnProcedure()
    var
        Row: Record "BVC Row";
    begin
        Start(0);
        Row.Txt := 'own';
        Pair(Row, Row);
        Check('Pair_OwnProcedure', Log.All() + 'after=' + Row.Txt);
    end;

    [Test]
    procedure Pair_OtherCodeunit()
    var
        Row: Record "BVC Row";
    begin
        Start(0);
        Row.Txt := 'own';
        Taker.Pair(Row, Row);
        Check('Pair_OtherCodeunit', Log.All() + 'after=' + Row.Txt);
    end;

    [Test]
    procedure Pair_Interface()
    var
        Row: Record "BVC Row";
        Take: Interface "BVC Take";
    begin
        Start(0);
        Row.Txt := 'own';
        Take := Taker;
        Take.Pair(Row, Row);
        Check('Pair_Interface', Log.All() + 'after=' + Row.Txt);
    end;

    [Test]
    procedure Pair_FunctionResult()
    var
        Row: Record "BVC Row";
    begin
        Start(0);
        Row.Txt := 'own';
        Events.OnPair(Row, Same(Row));
        Check('Pair_FunctionResult', Log.All() + 'after=' + Row.Txt);
    end;

    [Test]
    procedure Pair_TwoVariables()
    var
        Row: Record "BVC Row";
        Two: Record "BVC Row";
    begin
        Start(0);
        Row.Txt := 'own';
        Two.Txt := 'two';
        Events.OnPair(Row, Two);
        Check('Pair_TwoVariables', Log.All() + 'after=' + Row.Txt);
    end;

    [Test]
    procedure OwnCopyChanged()
    var
        Row: Record "BVC Row";
    begin
        Start(0);
        Row.Txt := 'own';
        Events.OnOwnCopy(Row);
        Check('OwnCopyChanged', Log.All() + 'after=' + Row.Txt);
    end;

    [Test]
    procedure Pair_Manual()
    var
        Row: Record "BVC Row";
        Man1: Codeunit "BVC Manual";
        Man2: Codeunit "BVC Manual";
    begin
        Start(0);
        Row.Txt := 'own';
        BindSubscription(Man1);
        BindSubscription(Man2);
        Events.OnPairManual(Row, Row);
        Check('Pair_Manual', Log.All() + 'after=' + Row.Txt);
    end;

    [Test]
    procedure Pair_TemporarySource()
    var
        TempRow: Record "BVC Row" temporary;
    begin
        Start(0);
        TempRow.Txt := 'own';
        Events.OnPair(TempRow, TempRow);
        Check('Pair_TemporarySource', Log.All() + 'after=' + TempRow.Txt);
    end;

    [Test]
    procedure Pair_TemporarySourceAndParameter()
    var
        TempRow: Record "BVC Row" temporary;
    begin
        Start(0);
        TempRow.Txt := 'own';
        Events.OnPairTemp(TempRow, TempRow);
        Check('Pair_TemporarySourceAndParameter', Log.All() + 'after=' + TempRow.Txt);
    end;

    [Test]
    procedure Pair_PlatformEvent()
    var
        Row: Record "BVC Row";
    begin
        Start(0);
        Row.Get(1);
        Row.Txt := 'own';
        Row.Modify();
        Check('Pair_PlatformEvent', Log.All() + 'after=' + Row.Txt);
    end;

    [Test]
    procedure HeldGlobal()
    begin
        Start(0);
        Log.HoldTxt('own');
        Log.RaiseHeld();
        Check('HeldGlobal', Log.All() + 'after=' + Log.HeldTxt());
    end;

    [Test]
    procedure SenderGlobal()
    var
        Send: Codeunit "BVC Sender";
    begin
        Start(0);
        Send.SetTxt('own');
        Send.Raise();
        Check('SenderGlobal', Log.All() + 'after=' + Send.GetTxt());
    end;

    [Test]
    procedure ArrayOfRecords()
    var
        Rows: array[2] of Record "BVC Row";
    begin
        Start(0);
        Rows[1].Txt := 'a';
        Rows[2].Txt := 'b';
        Events.OnArray(Rows, Rows);
        Check('ArrayOfRecords', Log.All() + 'after=' + Rows[1].Txt);
    end;

    [Test]
    procedure ArrayElement()
    var
        Rows: array[2] of Record "BVC Row";
    begin
        Start(0);
        Rows[1].Txt := 'a';
        Events.OnPair(Rows[1], Rows[1]);
        Check('ArrayElement', Log.All() + 'after=' + Rows[1].Txt);
    end;

    [Test]
    procedure ArrayOfIntegers()
    var
        Ints: array[2] of Integer;
    begin
        Start(0);
        Ints[1] := 1;
        Ints[2] := 2;
        Events.OnIntArray(Ints, Ints);
        Check('ArrayOfIntegers', Log.All() + 'after=' + Format(Ints[1]));
    end;

    [Test]
    procedure IntegerValue()
    var
        I: Integer;
    begin
        Start(0);
        I := 1;
        Events.OnInt(I, I);
        Check('IntegerValue', Log.All() + 'after=' + Format(I));
    end;

    [Test]
    procedure TextValue()
    var
        T: Text;
    begin
        Start(0);
        T := 'own';
        Events.OnText(T, T);
        Check('TextValue', Log.All() + 'after=' + T);
    end;

    [Test]
    procedure IntegerIntoVariant()
    var
        I: Integer;
    begin
        Start(0);
        I := 1;
        Events.OnIntVariant(I, I);
        Check('IntegerIntoVariant', Log.All() + 'after=' + Format(I));
    end;

    [Test]
    procedure Changed_Unchanged_Stored()
    var
        Row: Record "BVC Row";
    begin
        Start(0);
        Row.Get(1);
        Events.OnMode(Row, Row);
        Check('Changed_Unchanged_Stored', Log.All());
    end;

    [Test]
    procedure Changed_Unchanged_Temporary()
    var
        Row: Record "BVC Row";
    begin
        Start(0);
        Row.Get(1);
        Events.OnModeTemp(Row, Row);
        Check('Changed_Unchanged_Temporary', Log.All());
    end;

    [Test]
    procedure Changed_Get_Stored()
    var
        Row: Record "BVC Row";
    begin
        Start(1);
        Row.Get(1);
        Events.OnMode(Row, Row);
        Check('Changed_Get_Stored', Log.All());
    end;

    [Test]
    procedure Changed_Get_Temporary()
    var
        Row: Record "BVC Row";
    begin
        Start(1);
        Row.Get(1);
        Events.OnModeTemp(Row, Row);
        Check('Changed_Get_Temporary', Log.All());
    end;

    [Test]
    procedure Changed_Clear_Stored()
    var
        Row: Record "BVC Row";
    begin
        Start(2);
        Row.Get(1);
        Events.OnMode(Row, Row);
        Check('Changed_Clear_Stored', Log.All());
    end;

    [Test]
    procedure Changed_Clear_Temporary()
    var
        Row: Record "BVC Row";
    begin
        Start(2);
        Row.Get(1);
        Events.OnModeTemp(Row, Row);
        Check('Changed_Clear_Temporary', Log.All());
    end;

    [Test]
    procedure Changed_Assign_Stored()
    var
        Row: Record "BVC Row";
    begin
        Start(3);
        Row.Get(1);
        Events.OnMode(Row, Row);
        Check('Changed_Assign_Stored', Log.All());
    end;

    [Test]
    procedure Changed_Assign_Temporary()
    var
        Row: Record "BVC Row";
    begin
        Start(3);
        Row.Get(1);
        Events.OnModeTemp(Row, Row);
        Check('Changed_Assign_Temporary', Log.All());
    end;

    [Test]
    procedure Changed_LoadFieldsGet_Stored()
    var
        Row: Record "BVC Row";
    begin
        Start(4);
        Row.Get(1);
        Events.OnMode(Row, Row);
        Check('Changed_LoadFieldsGet_Stored', Log.All());
    end;

    [Test]
    procedure Changed_LoadFieldsGet_Temporary()
    var
        Row: Record "BVC Row";
    begin
        Start(4);
        Row.Get(1);
        Events.OnModeTemp(Row, Row);
        Check('Changed_LoadFieldsGet_Temporary', Log.All());
    end;

    [Test]
    procedure Changed_AutoCalcGet_Stored()
    var
        Row: Record "BVC Row";
    begin
        Start(5);
        Row.Get(1);
        Events.OnMode(Row, Row);
        Check('Changed_AutoCalcGet_Stored', Log.All());
    end;

    [Test]
    procedure Changed_AutoCalcGet_Temporary()
    var
        Row: Record "BVC Row";
    begin
        Start(5);
        Row.Get(1);
        Events.OnModeTemp(Row, Row);
        Check('Changed_AutoCalcGet_Temporary', Log.All());
    end;

    [Test]
    procedure Changed_FiltersAndKey_Stored()
    var
        Row: Record "BVC Row";
    begin
        Start(6);
        Row.Get(1);
        Events.OnMode(Row, Row);
        Check('Changed_FiltersAndKey_Stored', Log.All());
    end;

    [Test]
    procedure Changed_FiltersAndKey_Temporary()
    var
        Row: Record "BVC Row";
    begin
        Start(6);
        Row.Get(1);
        Events.OnModeTemp(Row, Row);
        Check('Changed_FiltersAndKey_Temporary', Log.All());
    end;

    [Test]
    procedure Changed_ReadIsolation_Stored()
    var
        Row: Record "BVC Row";
    begin
        Start(7);
        Row.Get(1);
        Events.OnMode(Row, Row);
        Check('Changed_ReadIsolation_Stored', Log.All());
    end;

    [Test]
    procedure Changed_ReadIsolation_Temporary()
    var
        Row: Record "BVC Row";
    begin
        Start(7);
        Row.Get(1);
        Events.OnModeTemp(Row, Row);
        Check('Changed_ReadIsolation_Temporary', Log.All());
    end;

    [Test]
    procedure Changed_OtherCompany_Stored()
    var
        Row: Record "BVC Row";
    begin
        Start(8);
        Row.Get(1);
        Events.OnMode(Row, Row);
        Check('Changed_OtherCompany_Stored', Log.All());
    end;

    [Test]
    procedure Changed_OtherCompany_Temporary()
    var
        Row: Record "BVC Row";
    begin
        Start(8);
        Row.Get(1);
        Events.OnModeTemp(Row, Row);
        Check('Changed_OtherCompany_Temporary', Log.All());
    end;

    [Test]
    procedure Changed_Marks_Stored()
    var
        Row: Record "BVC Row";
    begin
        Start(9);
        Row.Get(1);
        Events.OnMode(Row, Row);
        Check('Changed_Marks_Stored', Log.All());
    end;

    [Test]
    procedure Changed_Marks_Temporary()
    var
        Row: Record "BVC Row";
    begin
        Start(9);
        Row.Get(1);
        Events.OnModeTemp(Row, Row);
        Check('Changed_Marks_Temporary', Log.All());
    end;

    [Test]
    procedure Changed_TransferFields_Stored()
    var
        Row: Record "BVC Row";
    begin
        Start(10);
        Row.Get(1);
        Events.OnMode(Row, Row);
        Check('Changed_TransferFields_Stored', Log.All());
    end;

    [Test]
    procedure Changed_TransferFields_Temporary()
    var
        Row: Record "BVC Row";
    begin
        Start(10);
        Row.Get(1);
        Events.OnModeTemp(Row, Row);
        Check('Changed_TransferFields_Temporary', Log.All());
    end;

    [Test]
    procedure Changed_Init_Stored()
    var
        Row: Record "BVC Row";
    begin
        Start(11);
        Row.Get(1);
        Events.OnMode(Row, Row);
        Check('Changed_Init_Stored', Log.All());
    end;

    [Test]
    procedure Changed_Init_Temporary()
    var
        Row: Record "BVC Row";
    begin
        Start(11);
        Row.Get(1);
        Events.OnModeTemp(Row, Row);
        Check('Changed_Init_Temporary', Log.All());
    end;

    [Test]
    procedure Changed_CalcFields_Stored()
    var
        Row: Record "BVC Row";
    begin
        Start(12);
        Row.Get(1);
        Events.OnMode(Row, Row);
        Check('Changed_CalcFields_Stored', Log.All());
    end;

    [Test]
    procedure Changed_CalcFields_Temporary()
    var
        Row: Record "BVC Row";
    begin
        Start(12);
        Row.Get(1);
        Events.OnModeTemp(Row, Row);
        Check('Changed_CalcFields_Temporary', Log.All());
    end;

    [Test]
    procedure Changed_Reset_Stored()
    var
        Row: Record "BVC Row";
    begin
        Start(13);
        Row.Get(1);
        Events.OnMode(Row, Row);
        Check('Changed_Reset_Stored', Log.All());
    end;

    [Test]
    procedure Changed_Reset_Temporary()
    var
        Row: Record "BVC Row";
    begin
        Start(13);
        Row.Get(1);
        Events.OnModeTemp(Row, Row);
        Check('Changed_Reset_Temporary', Log.All());
    end;

    local procedure Start(Mode: Integer)
    var
        Row: Record "BVC Row";
        Line: Record "BVC Line";
        Id: Integer;
    begin
        Row.DeleteAll();
        Line.DeleteAll();
        for Id := 1 to 3 do begin
            Row.Init();
            Row.Id := Id;
            Row.Txt := 'S' + Format(Id);
            Row.Qty := Id * 10;
            Row.Insert();
            Line.Id := Id;
            Line.RowId := Id;
            Line.Amt := Id + 6;
            Line.Insert();
        end;
        Log.Start(Mode);
    end;

    local procedure RunState(Name: Text; State: Integer; SourceTemporary: Boolean; ParameterTemporary: Boolean)
    var
        Row: Record "BVC Row";
        TempRow: Record "BVC Row" temporary;
        Id: Integer;
    begin
        Start(0);
        if not SourceTemporary then begin
            SetState(State, Row);
            Receivers(Name, Row, ParameterTemporary);
            exit;
        end;
        for Id := 1 to 3 do begin
            TempRow.Id := Id;
            TempRow.Txt := 'T' + Format(Id);
            TempRow.Qty := Id * 10;
            TempRow.Insert();
        end;
        SetState(State, TempRow);
        Receivers(Name, TempRow, ParameterTemporary);
    end;

    local procedure Receivers(Name: Text; var Row: Record "BVC Row"; ParameterTemporary: Boolean)
    var
        Take: Interface "BVC Take";
        Other: Record "BVC Row";
        Rep: Report "BVC Report";
        Pag: Page "BVC Page";
        Before: Text;
    begin
        Before := Caller(Row);
        Take := Taker;
        if ParameterTemporary then begin
            OwnTemp(Row);
            Taker.Temp(Row);
            Take.Temp(Row);
            Other.TakeTemp(Row);
            Rep.TakeTemp(Row);
            Pag.TakeTemp(Row);
            Events.OnTemp(Row);
            Events.OnDeclaredTemp(Row);
            Events.OnVarTemp(Row);
        end else begin
            OwnStored(Row);
            Taker.Stored(Row);
            Take.Stored(Row);
            Other.TakeStored(Row);
            Rep.TakeStored(Row);
            Pag.TakeStored(Row);
            Events.OnStored(Row);
            Events.OnVarStored(Row);
        end;
        if Caller(Row) = Before then
            Log.Raw(' caller=same')
        else
            Log.Raw(' before ' + Before + ' after ' + Caller(Row));
        Check(Name, Log.All());
    end;

    local procedure Caller(var Row: Record "BVC Row"): Text
    begin
        // The loaded fields first: a read of Txt loads it.
        exit(StrSubstNo('ld=%1 ', Row.AreFieldsLoaded(Row.Txt))
            + StrSubstNo('id=%1 tot=%2 tmp=%3 grp=%4 v=%5 mo=%6 mk=%7', Row.Id, Row.Total, Row.IsTemporary(), Row.FilterGroup(), Row.GetView(), Row.MarkedOnly(), Row.Mark())
            + StrSubstNo(' ses=%1 iso=%2 ld=%3', Row.CurrentCompany() = CompanyName(), Row.ReadIsolation(), Row.AreFieldsLoaded(Row.Txt)));
    end;

    local procedure SetState(State: Integer; var Row: Record "BVC Row")
    var
        Company: Record Company;
    begin
        case State of
            0:
                Row.Get(1);
            1:
                begin
                    Row.SetRange(Qty, 10, 20);
                    Row.FilterGroup(2);
                    Row.SetRange(Id, 1, 2);
                    Row.FindFirst();
                end;
            2:
                begin
                    Row.SetCurrentKey(Qty);
                    Row.Ascending(false);
                    Row.FindFirst();
                end;
            3:
                begin
                    Row.Get(2);
                    Row.Mark(true);
                    Row.MarkedOnly(true);
                end;
            4:
                begin
                    Row.SetLoadFields(Qty);
                    Row.Get(1);
                end;
            5:
                begin
                    Row.Get(1);
                    Row.SetLoadFields(Qty);
                end;
            6:
                begin
                    Row.SetAutoCalcFields(Total);
                    Row.Get(1);
                end;
            7:
                begin
                    Row.Get(1);
                    Row.SetAutoCalcFields(Total);
                end;
            8:
                begin
                    Row.Get(1);
                    Company.SetFilter(Name, '<>%1', CompanyName());
                    Company.FindFirst();
                    Row.ChangeCompany(Company.Name);
                end;
            9:
                begin
                    Row.ReadIsolation := IsolationLevel::RepeatableRead;
                    Row.Get(1);
                end;
            10:
                begin
                    Row.ReadIsolation := IsolationLevel::UpdLock;
                    Row.SetRange(Qty, 10, 20);
                    Row.FindFirst();
                end;
            11:
                begin
                    Row.Get(1);
                    Row.CalcFields(Total);
                end;
            12:
                begin
                    Row.FilterGroup(4);
                    Row.SetRange(Id, 1, 2);
                    Row.FindFirst();
                end;
            13:
                begin
                    Row.SetAutoCalcFields(Total);
                    Row.SetRange(Qty, 10, 20);
                    Row.ReadIsolation := IsolationLevel::RepeatableRead;
                    Row.FindFirst();
                    Company.SetFilter(Name, '<>%1', CompanyName());
                    Company.FindFirst();
                    Row.ChangeCompany(Company.Name);
                end;
        end;
    end;

    local procedure RunCallers(Name: Text; State: Integer)
    var
        Row: Record "BVC Row";
        Line: Record "BVC Line";
        Rep: Report "BVC Report";
        Pag: Page "BVC Page";
    begin
        Start(0);
        SetState(State, Row);
        Line.Hand(Row);
        Rep.Hand(Row);
        Pag.Hand(Row);
        Row.Hand();
        Check(Name, Log.All());
    end;

    local procedure RunBuffer(Name: Text; State: Integer)
    var
        Buf: Record "BVC Buffer";
        Id: Integer;
    begin
        Start(0);
        for Id := 1 to 3 do begin
            Buf.Id := Id;
            Buf.Txt := 'B' + Format(Id);
            Buf.Qty := Id * 10;
            Buf.Insert();
        end;
        case State of
            1:
                begin
                    Buf.SetCurrentKey(Qty);
                    Buf.Ascending(false);
                end;
            2:
                Buf.SetAutoCalcFields(Total);
            3:
                Buf.ReadIsolation := IsolationLevel::RepeatableRead;
            4:
                Buf.SetRange(Qty, 10, 20);
            5:
                Buf.SetLoadFields(Qty);
        end;
        Buf.FindFirst();
        OwnBuffer(Buf);
        Events.OnBuffer(Buf);
        Check(Name, Log.All());
    end;

    local procedure OwnBuffer(Buf: Record "BVC Buffer")
    begin
        Log.Add('own', Log.DescribeBuffer(Buf));
    end;

    local procedure OwnStored(R: Record "BVC Row")
    begin
        Log.Add('own', Log.Describe(R));
    end;

    local procedure OwnTemp(R: Record "BVC Row" temporary)
    begin
        Log.Add('own', Log.Describe(R));
    end;

    local procedure Pair(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Given.Txt += '+';
        Log.Raw('got=' + Got.Txt);
    end;

    local procedure Same(var Row: Record "BVC Row"): Record "BVC Row"
    begin
        exit(Row);
    end;

    local procedure Check(Name: Text; Actual: Text)
    var
        Expected: Text;
    begin
        Expected := Expect(Name);
        if Actual <> Expected then
            Error('OBS %1', Actual);
    end;

    local procedure Expect(Name: Text): Text
    begin
        case Name of
            'Plain_StoredToStored':
                exit('own:ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'Plain_StoredToTemporary':
                exit('own:ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'Plain_TemporaryToStored':
                exit('own:ld=Yes t=T1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'Plain_TemporaryToTemporary':
                exit('own:ld=Yes t=T1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'FiltersGroup0And2_StoredToStored':
                exit('own:ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'FiltersGroup0And2_StoredToTemporary':
                exit('own:ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'FiltersGroup0And2_TemporaryToStored':
                exit('own:ld=Yes t=T1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'FiltersGroup0And2_TemporaryToTemporary':
                exit('own:ld=Yes t=T1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'KeyDescending_StoredToStored':
                exit('own:ld=Yes t=S3 q=30 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'KeyDescending_StoredToTemporary':
                exit('own:ld=Yes t=S3 q=30 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'KeyDescending_TemporaryToStored':
                exit('own:ld=Yes t=T3 q=30 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'KeyDescending_TemporaryToTemporary':
                exit('own:ld=Yes t=T3 q=30 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'MarkedOnly_StoredToStored':
                exit('own:ld=Yes t=S2 q=20 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'MarkedOnly_StoredToTemporary':
                exit('own:ld=Yes t=S2 q=20 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'MarkedOnly_TemporaryToStored':
                exit('own:ld=Yes t=T2 q=20 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'MarkedOnly_TemporaryToTemporary':
                exit('own:ld=Yes t=T2 q=20 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'LoadFieldsThenGet_StoredToStored':
                exit('own:ld=No t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'LoadFieldsThenGet_StoredToTemporary':
                exit('own:ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= before ld=No id=1 tot=0 tmp=No grp=0 v=VERSION(1) SORTING(Id) mo=No mk=No ses=Yes iso=Default ld=No after ld=Yes id=1 tot=0 tmp=No grp=0 v=VERSION(1) SORTING(Id) mo=No mk=No ses=Yes iso=Default ld=Yes;');
            'LoadFieldsThenGet_TemporaryToStored':
                exit('own:ld=Yes t=T1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'LoadFieldsThenGet_TemporaryToTemporary':
                exit('own:ld=Yes t=T1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'GetThenLoadFields_StoredToStored':
                exit('own:ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'GetThenLoadFields_StoredToTemporary':
                exit('own:ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'GetThenLoadFields_TemporaryToStored':
                exit('own:ld=Yes t=T1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'GetThenLoadFields_TemporaryToTemporary':
                exit('own:ld=Yes t=T1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'AutoCalcThenGet_StoredToStored':
                exit('own:ld=Yes t=S1 q=10 tot=7 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'AutoCalcThenGet_StoredToTemporary':
                exit('own:ld=Yes t=S1 q=10 tot=7 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'AutoCalcThenGet_TemporaryToStored':
                exit('own:ld=Yes t=T1 q=10 tot=7 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'AutoCalcThenGet_TemporaryToTemporary':
                exit('own:ld=Yes t=T1 q=10 tot=7 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'GetThenAutoCalc_StoredToStored':
                exit('own:ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'GetThenAutoCalc_StoredToTemporary':
                exit('own:ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'GetThenAutoCalc_TemporaryToStored':
                exit('own:ld=Yes t=T1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'GetThenAutoCalc_TemporaryToTemporary':
                exit('own:ld=Yes t=T1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'OtherCompany_StoredToStored':
                exit('own:ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'OtherCompany_StoredToTemporary':
                exit('own:ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'OtherCompany_TemporaryToStored':
                exit('own:ld=Yes t=T1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'OtherCompany_TemporaryToTemporary':
                exit('own:ld=Yes t=T1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'RepeatableRead_StoredToStored':
                exit('own:ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'RepeatableRead_StoredToTemporary':
                exit('own:ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'RepeatableRead_TemporaryToStored':
                exit('own:ld=Yes t=T1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'RepeatableRead_TemporaryToTemporary':
                exit('own:ld=Yes t=T1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'UpdLockAndFilter_StoredToStored':
                exit('own:ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'UpdLockAndFilter_StoredToTemporary':
                exit('own:ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'UpdLockAndFilter_TemporaryToStored':
                exit('own:ld=Yes t=T1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'UpdLockAndFilter_TemporaryToTemporary':
                exit('own:ld=Yes t=T1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'CalcFields_StoredToStored':
                exit('own:ld=Yes t=S1 q=10 tot=7 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'CalcFields_StoredToTemporary':
                exit('own:ld=Yes t=S1 q=10 tot=7 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'CalcFields_TemporaryToStored':
                exit('own:ld=Yes t=T1 q=10 tot=7 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'CalcFields_TemporaryToTemporary':
                exit('own:ld=Yes t=T1 q=10 tot=7 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'FilterGroup4_StoredToStored':
                exit('own:ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'FilterGroup4_StoredToTemporary':
                exit('own:ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'FilterGroup4_TemporaryToStored':
                exit('own:ld=Yes t=T1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'FilterGroup4_TemporaryToTemporary':
                exit('own:ld=Yes t=T1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'Together_StoredToStored':
                exit('own:ld=Yes t=S1 q=10 tot=7 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'Together_StoredToTemporary':
                exit('own:ld=Yes t=S1 q=10 tot=7 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'Together_TemporaryToStored':
                exit('own:ld=Yes t=T1 q=10 tot=7 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= oth:= tab:= rep:= pag:= s1:= s2:= vs1:= vs2:= caller=same;');
            'Together_TemporaryToTemporary':
                exit('own:ld=Yes t=T1 q=10 tot=7 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new oth:= oth:= tab:= rep:= pag:= s1:= s2:= ds1:= ds2:= vs1:= vs2:= caller=same;');
            'Callers_FiltersGroup0And2':
                exit('oth:ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= tab:= oth:= oth:= tab:= oth:= oth:= tab:= oth:= oth:= tab:=');
            'Callers_KeyDescending':
                exit('oth:ld=Yes t=S3 q=30 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= tab:= oth:= oth:= tab:= oth:= oth:= tab:= oth:= oth:= tab:=');
            'Callers_MarkedOnly':
                exit('oth:ld=Yes t=S2 q=20 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= tab:= oth:= oth:= tab:= oth:= oth:= tab:= oth:= oth:= tab:=');
            'Callers_LoadFieldsThenGet':
                exit('oth:ld=No t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= tab:= oth:= oth:= tab:= oth:= oth:= tab:= oth:= oth:= tab:=');
            'Callers_AutoCalcThenGet':
                exit('oth:ld=Yes t=S1 q=10 tot=7 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= tab:= oth:= oth:= tab:= oth:= oth:= tab:= oth:= oth:= tab:=');
            'Callers_RepeatableRead':
                exit('oth:ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= tab:= oth:= oth:= tab:= oth:= oth:= tab:= oth:= oth:= tab:=');
            'Callers_FilterGroup4':
                exit('oth:ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1 oth:= tab:= oth:= oth:= tab:= oth:= oth:= tab:= oth:= oth:= tab:=');
            'Buffer_Plain':
                exit('own:t=B1 tot=0 grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default ld=Yes f0={} n=0 get=0/Yes s1:= s2:=');
            'Buffer_KeyDescending':
                exit('own:t=B3 tot=0 grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default ld=Yes f0={} n=0 get=0/Yes s1:= s2:=');
            'Buffer_AutoCalc':
                exit('own:t=B1 tot=7 grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default ld=Yes f0={} n=0 get=0/Yes s1:= s2:=');
            'Buffer_RepeatableRead':
                exit('own:t=B1 tot=0 grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default ld=Yes f0={} n=0 get=0/Yes s1:= s2:=');
            'Buffer_Filter':
                exit('own:t=B1 tot=0 grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default ld=Yes f0={} n=0 get=0/Yes s1:= s2:=');
            'Buffer_LoadFields':
                exit('own:t=B1 tot=0 grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default ld=Yes f0={} n=0 get=0/Yes s1:= s2:=');
            'Pair_Codeunit':
                exit('got=own;got=own+;got=own++;after=own+++');
            'Pair_TemporaryParameter':
                exit('got=own;got=own+;got=own++;after=own+++');
            'Pair_Business':
                exit('got=own;got=own+;got=own++;after=own+++');
            'Pair_Internal':
                exit('got=own;got=own+;got=own++;after=own+++');
            'Pair_Isolated':
                exit('got=own;got=own+;got=own++;after=own+++');
            'Pair_Table':
                exit('got=own;got=own+;got=own++;after=own+++');
            'Pair_Report':
                exit('got=own;got=own+;got=own++;after=own+++');
            'Pair_Page':
                exit('got=own;got=own+;got=own++;after=own+++');
            'Pair_Forwarded':
                exit('got=own;got=own+;got=own++;forwarded=own+++;after=own');
            'Pair_Variant':
                exit('got=own;got=own;after=own++');
            'Pair_VarPublisher':
                exit('got=own;write;got=own+;after=own+');
            'Pair_OwnProcedure':
                exit('got=own;after=own+');
            'Pair_OtherCodeunit':
                exit('got=own;after=own+');
            'Pair_Interface':
                exit('got=own;after=own+');
            'Pair_FunctionResult':
                exit('got=own;got=own;got=own;after=own+++');
            'Pair_TwoVariables':
                exit('got=two;got=two;got=two;after=own+++');
            'OwnCopyChanged':
                exit('got=own;got=own;after=own');
            'Pair_Manual':
                exit('got=own;got=own+;after=own++');
            'Pair_TemporarySource':
                exit('got=own;got=own+;got=own++;after=own+++');
            'Pair_TemporarySourceAndParameter':
                exit('got=own;got=own+;got=own++;after=own+++');
            'Pair_PlatformEvent':
                exit('got=own;write;got=own+;after=own+');
            'HeldGlobal':
                exit('got=own;got=own+;after=own++');
            'SenderGlobal':
                exit('got=own;got=own+;after=own++');
            'ArrayOfRecords':
                exit('got=a/b;got=a+/b;after=a++');
            'ArrayElement':
                exit('got=a;got=a+;got=a++;after=a+++');
            'ArrayOfIntegers':
                exit('got=1/2;got=2/2;after=3');
            'IntegerValue':
                exit('got=1;got=1;after=3');
            'TextValue':
                exit('got=own;got=own;after=own++');
            'IntegerIntoVariant':
                exit('got=1;got=1;after=3');
            'Changed_Unchanged_Stored':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;two ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;');
            'Changed_Unchanged_Temporary':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;two ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;');
            'Changed_Get_Stored':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;two ld=Yes t=S2 q=20 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;');
            'Changed_Get_Temporary':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;two ld=Yes t=S2 q=20 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;');
            'Changed_Clear_Stored':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;two ld=No t= q=0 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;');
            'Changed_Clear_Temporary':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;two ld=No t= q=0 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;');
            'Changed_Assign_Stored':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;two ld=Yes t=other q=0 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;');
            'Changed_Assign_Temporary':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;two ld=Yes t=other q=0 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;');
            'Changed_LoadFieldsGet_Stored':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;two ld=No t=S2 q=20 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;');
            'Changed_LoadFieldsGet_Temporary':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;two ld=Yes t=S2 q=20 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;');
            'Changed_AutoCalcGet_Stored':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;two ld=Yes t=S2 q=20 tot=8 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;');
            'Changed_AutoCalcGet_Temporary':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;two ld=Yes t=S2 q=20 tot=8 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;');
            'Changed_FiltersAndKey_Stored':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;two ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;');
            'Changed_FiltersAndKey_Temporary':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;two ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;');
            'Changed_ReadIsolation_Stored':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;two ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;');
            'Changed_ReadIsolation_Temporary':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;two ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;');
            'Changed_OtherCompany_Stored':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;two ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;');
            'Changed_OtherCompany_Temporary':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;two ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;');
            'Changed_Marks_Stored':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;two ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;');
            'Changed_Marks_Temporary':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;two ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;');
            'Changed_TransferFields_Stored':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;two ld=Yes t= q=0 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;');
            'Changed_TransferFields_Temporary':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;two ld=Yes t= q=0 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;');
            'Changed_Init_Stored':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;two ld=Yes t= q=0 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;');
            'Changed_Init_Temporary':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;two ld=Yes t= q=0 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;');
            'Changed_CalcFields_Stored':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;two ld=Yes t=S1 q=10 tot=7 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;');
            'Changed_CalcFields_Temporary':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;two ld=Yes t=S1 q=10 tot=7 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;');
            'Changed_Reset_Stored':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;two ld=Yes t=S1 q=10 tot=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=3 get=0/Yes/S1;');
            'Changed_Reset_Temporary':
                exit('one ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;two ld=Yes t=S1 q=10 tot=0 tmp=Yes grp=0 key=Id asc=Yes mo=No mk=No ses=Yes iso=Default f0={} f2={} f4={} n=0 get=0/Yes/new;');
            else
                exit('');
        end;
    end;
}
