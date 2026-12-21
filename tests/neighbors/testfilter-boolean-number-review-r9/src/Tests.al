codeunit 52252 "R9 Tests"
{
    Subtype = Test;

    [Test]
    procedure Prev_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.Previous() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Last_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.Last() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure First_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.First() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure PrevPrev_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.Previous() then;
        if C.Previous() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Props_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', StrSubstNo('%1 %2 %3', C.IdCtl.Editable(), C.IdCtl.Visible(), C.IdCtl.Caption()));
    end;

    [Test]
    procedure SetFilterZeroRead_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SetFilterOneRead_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '1');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SetFilterIdRange_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Id, '2..4');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SetFilterIdThree_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Id, '3');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SetFilterIdView_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoThree.Invoke();
        C.Filter.SetFilter(Id, '2..4');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Prev_S4()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        if C.Previous() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Last_S4()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        if C.Last() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure First_S4()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        if C.First() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure PrevPrev_S4()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        if C.Previous() then;
        if C.Previous() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Props_S4()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        Error('OBS %1', StrSubstNo('%1 %2 %3', C.IdCtl.Editable(), C.IdCtl.Visible(), C.IdCtl.Caption()));
    end;

    [Test]
    procedure SetFilterZeroRead_S4()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SetFilterOneRead_S4()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '1');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SetFilterIdRange_S4()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        C.Filter.SetFilter(Id, '2..4');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SetFilterIdThree_S4()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        C.Filter.SetFilter(Id, '3');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SetFilterIdView_S4()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.GoThree.Invoke();
        C.Filter.SetFilter(Id, '2..4');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Stay_SetValue()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        C.TxtCtl.SetValue('x');
        Error('OBS %1', C.TxtCtl.Value());
    end;

    [Test]
    procedure Stay_AssertEquals()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        C.TxtCtl.AssertEquals('y');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Stay_ActionEnabled()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        Error('OBS %1', C.Go.Enabled());
    end;

    [Test]
    procedure Stay_PageCaption()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        Error('OBS %1', C.Caption());
    end;

    [Test]
    procedure Stay_GoToRecord()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        R.Get(2);
        C.GoToRecord(R);
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Stay_SecondOther()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        C.SecOther.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Stay_SecondDelete()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        C.SecDelete.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Stay_SetFilterRead()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Stay_GetFilterFlag()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_SetFilterGetFilterId()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Id, '1..2');
        Error('OBS %1', C.Filter.GetFilter(Id));
    end;

    [Test]
    procedure Landed_GetFilterFlagNoSet()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_SetValue()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.TxtCtl.SetValue('x');
        Error('OBS %1', C.TxtCtl.Value());
    end;

    [Test]
    procedure All_GoToRecordIn()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        R.Get(4);
        C.GoToRecord(R);
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure All_GoToRecordOut()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        R.Get(3);
        if C.GoToRecord(R) then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure All_ActionEnabled()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.Go.Enabled());
    end;

    [Test]
    procedure All_PageCaption()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.Caption());
    end;

    [Test]
    procedure All_AsBoolean()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.FlagCtl.AsBoolean());
    end;

    [Test]
    procedure All_AsInteger()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.AsInteger());
    end;

    [Test]
    procedure IdAll_SecondSame()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoThree.Invoke();
        C.GoThree.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure IdAll_SecondRange()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoThree.Invoke();
        C.GoTwoToThree.Invoke();
        Error('OBS %1', StrSubstNo('%1 %2', C.IdCtl.Value(), C.Filter.GetFilter(Id)));
    end;

    [Test]
    procedure IdAll_Props()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoThree.Invoke();
        Error('OBS %1', StrSubstNo('%1 %2 %3 %4', C.IdCtl.Editable(), C.TxtCtl.Visible(), C.FlagCtl.Caption(), C.Editable()));
    end;

    [Test]
    procedure IdAll_GoToRecord()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoThree.Invoke();
        R.Get(1);
        if C.GoToRecord(R) then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure IdAll_Enabled()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoThree.Invoke();
        Error('OBS %1', C.GoTwoToThree.Enabled());
    end;

    [Test]
    procedure IdAll_Caption()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoThree.Invoke();
        Error('OBS %1', C.Caption());
    end;

    [Test]
    procedure IdAll_SetFilterGet()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoThree.Invoke();
        C.Filter.SetFilter(Id, '2..3');
        Error('OBS %1', StrSubstNo('%1 %2', C.IdCtl.Value(), C.Filter.GetFilter(Id)));
    end;

    [Test]
    procedure IdAll_AsInteger()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoThree.Invoke();
        Error('OBS %1', C.IdCtl.AsInteger());
    end;

    [Test]
    procedure Body_ModifyTxt_GoToKey_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ModifyTxt.Invoke();
        C.GoToKey(4);
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Body_ModifyTxt_Previous_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ModifyTxt.Invoke();
        if C.Previous() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Body_GetTwo_Previous_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GetTwo.Invoke();
        if C.Previous() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Body_GetTwo_Previous_S4()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.GetTwo.Invoke();
        if C.Previous() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Body_NextAct_AsInteger_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.NextAct.Invoke();
        Error('OBS %1', C.IdCtl.AsInteger());
    end;

    [Test]
    procedure Body_ModifyTxt_Next_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ModifyTxt.Invoke();
        if C.Next() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Body_ModifyTxt_GetFilter_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ModifyTxt.Invoke();
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Read_UpdateFalse_Value()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.UpdateAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Read_UpdateFalse_Next()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.UpdateAct.Invoke();
        if C.Next() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Read_UpdateFalse_Close()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.UpdateAct.Invoke();
        C.Close();
        C.OpenView();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Read_UpdateFalse_GetFilter()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.UpdateAct.Invoke();
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Stay_FindFirst_GoToKey()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.FindFirstAct.Invoke();
        C.GoToKey(4);
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Stay_GetTwo_Enabled()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GetTwo.Invoke();
        Error('OBS %1', C.Go.Enabled());
    end;

    [Test]
    procedure Stay_NextAct_GoToRecord()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.NextAct.Invoke();
        R.Get(4);
        C.GoToRecord(R);
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Body_ModifyTxt_AssertEqualsEqual()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ModifyTxt.Invoke();
        C.TxtCtl.AssertEquals('');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Body_ModifyTxt_AssertEqualsUnequal()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ModifyTxt.Invoke();
        C.TxtCtl.AssertEquals('zzz');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Read_UpdateFalse_ControlEditable()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.UpdateAct.Invoke();
        Error('OBS %1', StrSubstNo('%1 %2', C.IdCtl.Editable(), C.Editable()));
    end;

    [Test]
    procedure Read_UpdateFalse_PageCaption()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.UpdateAct.Invoke();
        Error('OBS %1', C.Caption());
    end;

    [Test]
    procedure Read_UpdateFalse_SetValue()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.UpdateAct.Invoke();
        C.TxtCtl.SetValue('q');
        Error('OBS %1', C.TxtCtl.Value());
    end;

    [Test]
    procedure IdAll_SecondFlagBody()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoThree.Invoke();
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure All_SecondOther()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.SecOther.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Body_ModifyTxt_First_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ModifyTxt.Invoke();
        if C.First() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Body_ModifyTxt_Enabled_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ModifyTxt.Invoke();
        Error('OBS %1', C.Go.Enabled());
    end;

    [Test]
    procedure Body_ModifyTxt_GoToRecord_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ModifyTxt.Invoke();
        R.Get(4);
        C.GoToRecord(R);
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Body_ModifyTxt_SetFilter_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ModifyTxt.Invoke();
        C.Filter.SetFilter(Flag, '1');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Body_ModifyTxt_Caption_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ModifyTxt.Invoke();
        Error('OBS %1', C.Caption());
    end;

    [Test]
    procedure Body_ModifyTxt_SecondInvoke_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ModifyTxt.Invoke();
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Body_ModifyTxt_ControlEditable_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ModifyTxt.Invoke();
        Error('OBS %1', C.IdCtl.Editable());
    end;

    [Test]
    procedure Read_UpdateFalse_GoToKey()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.UpdateAct.Invoke();
        C.GoToKey(4);
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Read_UpdateFalse_Previous()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.UpdateAct.Invoke();
        if C.Previous() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Read_UpdateFalse_AsInteger()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.UpdateAct.Invoke();
        Error('OBS %1', C.IdCtl.AsInteger());
    end;

    [Test]
    procedure Read_UpdateFalse_First()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.UpdateAct.Invoke();
        if C.First() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Read_UpdateFalse_Caption()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.UpdateAct.Invoke();
        Error('OBS %1', C.Caption());
    end;

    [Test]
    procedure Landed_SetFilterGetFilterFlag()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_SetFilterGetFilterFlagOne()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '1');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_SetFilterGetFilterFlagCleared()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_SetFilterGetFilterFlagNo()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, 'No');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_SetFilterGetFilterFlagOneThenZero()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '1');
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_SetFilterGetFilterFlagZeroTwice()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_SetFilterGetFilterFlagClearedThenZero()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '');
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_SetFilterGetFilterFlagZeroOnIdView()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoThree.Invoke();
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Chain_SecondInvokeGo()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        C.Go.Invoke();
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Chain_SecondInvokeGoThree()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        C.GoThree.Invoke();
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Chain_IdRange()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        C.Filter.SetFilter(Id, '2..4');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Chain_IdThree()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        C.Filter.SetFilter(Id, '3');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Chain_GoToKey()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        if C.GoToKey(1) then;
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Chain_GoToRecord()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        R.Get(1);
        C.GoToRecord(R);
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Chain_First()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        if C.First() then;
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Chain_Last()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        if C.Last() then;
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Chain_Previous()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        if C.Previous() then;
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Chain_ValueRead()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        if C.IdCtl.Value() = '' then;
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Chain_OneThenIdRange()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '1');
        C.Filter.SetFilter(Id, '2..4');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Reopen_NoSetFilter()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        C.Close();
        C.OpenView();
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure NotLanded_SetFilterZero()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure NotLanded_SetFilterOne()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Filter.SetFilter(Flag, '1');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_SetFilterGetFilterFlagOneOnIdView()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoThree.Invoke();
        C.Filter.SetFilter(Flag, '1');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Chain_FlagValue()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        if C.FlagCtl.Value() = 'x' then;
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Chain_TxtValue()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        if C.TxtCtl.Value() = 'x' then;
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Chain_AsInteger()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        if C.IdCtl.AsInteger() = 0 then;
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Chain_GetFilterId()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        if C.Filter.GetFilter(Id) = 'x' then;
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Chain_CellHelper()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        if C.IdCtl.Value() + C.FlagCtl.Value() + C.TxtCtl.Value() + C.Filter.GetFilter(Id) = 'x' then;
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Chain_RepeatedGetFilter()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1 %2', C.Filter.GetFilter(Flag), C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Chain_Ascending()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        C.Filter.Ascending(false);
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Chain_SetCurrentKey()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        C.Filter.SetCurrentKey(Id);
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Chain_SetValue()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        C.TxtCtl.SetValue('z');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_IdViewThenFlagActionThenSetFilterFlag()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoThree.Invoke();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_FlagViewThenOtherBooleanActionThenSetFilter()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.SetFlag2True.Invoke();
        C.Filter.SetFilter(Flag2, '0');
        Error('OBS %1', C.Filter.GetFilter(Flag2));
    end;

    [Test]
    procedure Landed_FlagViewThenSameActionAgainThenSetFilter()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Chain_ValueWriteAsserted()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        // BC is expected to raise on this write (a View-mode Card). The runner raises no error here, on main either, so the row fails the same
        // way on both and shows no read: unmeasured.
        asserterror C.TxtCtl.Value('x');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_NextThenSetFilterFlag()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.Next() then;
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_PreviousThenSetFilterFlag()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.Previous() then;
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_GoToKeyThenSetFilterFlag()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.GoToKey(1) then;
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_SetValueThenSetFilterFlag()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.TxtCtl.SetValue('x');
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_SetFilterIdThenSetFilterFlag()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Id, '1..4');
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_SetCurrentKeyThenSetFilterFlag()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetCurrentKey(Id);
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_AsIntegerThenSetFilterFlag()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.IdCtl.AsInteger() = 0 then;
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_ReadsOnlyThenSetFilterFlag()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.IdCtl.Value() = '' then;
        if C.Filter.GetFilter(Id) = 'x' then;
        if C.Filter.GetFilter(Flag) = 'x' then;
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;
}
