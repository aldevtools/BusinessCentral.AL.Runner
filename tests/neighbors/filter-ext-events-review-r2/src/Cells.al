// What a control validation leaves behind for a '=' filter that follows it: one statement kind in the validation, then
// GoToKey(4) or First (Land), or a value read or nothing (Stay), then SetFilter.
// E_ = the extension's own control, written after the action Fill. P_ = the OnValidate of a control of the page, A_ = an
// OnAfterValidate that the extension adds to one, both written before the action Nop. O_ = a page with only its own event.
// One result: step, row shown before the filter, '>', the row after it, ':', a walk from First. '*' = IsHist is Yes, '!' = the
// SetValue raised an error. The Enum text is written after '/' only when it differs from the Boolean one.

codeunit 80151 "XA HXQ Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "XA HXQ Log";
        Shown: Text;

    [TryFunction]
    local procedure SetOne(var P: TestPage "XA HXQ Host"; OnEnum: Boolean)
    begin
        if OnEnum then
            P.Filter.SetFilter(DocType, '=Order')
        else
            P.Filter.SetFilter(IsHist, '=1');
    end;

    [TryFunction]
    local procedure SetOwn(var P: TestPage "XA HXQ Own Event"; OnEnum: Boolean)
    begin
        if OnEnum then
            P.Filter.SetFilter(DocType, '=Order')
        else
            P.Filter.SetFilter(IsHist, '=1');
    end;

    [TryFunction]
    local procedure Write(var P: TestPage "XA HXQ Host"; Site: Text; Body: Text)
    begin
        case Site of
            'E': P.ExtCtl.SetValue(Body);
            'B': P.BaseCtl.SetValue(Body);
            'A': P.PickCtl.SetValue(Body);
        end;
    end;

    local procedure Star(Hist: Text): Text
    begin
        if Hist = 'Yes' then
            exit('*');
    end;

    [TryFunction]
    local procedure Cell(Site: Text; Body: Text; Step: Text; OnEnum: Boolean)
    var
        P: TestPage "XA HXQ Host";
        Guard: Integer;
    begin
        P.OpenEdit();
        if Site = 'E' then begin
            P.Fill.Invoke();
            P.GoToKey(3);
        end;
        if not Write(P, Site, Body) then
            Shown += '!';
        if Site <> 'E' then
            P.Nop.Invoke();
        case Step of
            'K':
                if not P.GoToKey(4) then
                    Shown += 'n';
            'F':
                if not P.First() then
                    Shown += 'n';
        end;
        if Step <> 'D' then
            Shown += P.IdCtl.Value() + Star(P.HistCtl.Value());
        Log.Take();
        Shown += '>';
        if not SetOne(P, OnEnum) then
            Shown += '!' + GetLastErrorText() + '!';
        Shown += P.Filter.GetFilter(DocType) + P.Filter.GetFilter(IsHist) + Log.Take();
        Shown += P.IdCtl.Value() + Star(P.HistCtl.Value()) + ':';
        if P.First() then
            repeat
                Shown += P.IdCtl.Value() + Star(P.HistCtl.Value());
                Guard += 1;
            until (Guard > 9) or not P.Next();
        P.Close();
    end;

    [TryFunction]
    local procedure Own(Step: Text; OnEnum: Boolean)
    var
        P: TestPage "XA HXQ Own Event";
        Guard: Integer;
    begin
        P.OpenEdit();
        P.MoveCtl.SetValue('abc');
        P.Nop.Invoke();
        case Step of
            'K': P.GoToKey(4);
            'F': P.First();
        end;
        if Step <> 'D' then
            Shown += P.IdCtl.Value() + Star(P.HistCtl.Value());
        Shown += '>';
        if not SetOwn(P, OnEnum) then
            Shown += '!' + GetLastErrorText() + '!';
        Shown += P.Filter.GetFilter(DocType) + P.Filter.GetFilter(IsHist);
        Shown += P.IdCtl.Value() + Star(P.HistCtl.Value()) + ':';
        if P.First() then
            repeat
                Shown += P.IdCtl.Value() + Star(P.HistCtl.Value());
                Guard += 1;
            until (Guard > 9) or not P.Next();
        P.Close();
    end;

    local procedure Take(Site: Text; Body: Text; Step: Text; OnEnum: Boolean): Text
    var
        Good: Boolean;
    begin
        Shown := '';
        if Site = 'O' then
            Good := Own(Step, OnEnum)
        else
            Good := Cell(Site, Body, Step, OnEnum);
        if not Good then
            Shown += '#' + GetLastErrorText();
        exit(Shown);
    end;

    local procedure Both(Site: Text; Body: Text; Step: Text) Result: Text
    var
        OfEnum: Text;
    begin
        Result := Take(Site, Body, Step, false);
        OfEnum := Take(Site, Body, Step, true);
        if OfEnum <> Result then
            Result += '/' + OfEnum;
    end;

    local procedure Pair(Site: Text; Body: Text; Suffix: Text): Text
    begin
        if Suffix = 'Land' then
            exit('K' + Both(Site, Body, 'K') + '|F' + Both(Site, Body, 'F'));
        exit('V' + Both(Site, Body, 'V') + '|D' + Both(Site, Body, 'D'));
    end;

    local procedure Run(Group: Text; Body: Text; Suffix: Text)
    var
        Expected: Codeunit "XA HXQ Expected";
        Observed: Text;
    begin
        if Group = 'P' then
            Observed := Pair('B', Body, Suffix)
        else
            Observed := Pair(Group, Body, Suffix);
        if Observed <> Expected.Get(Group + '_' + Body + '_' + Suffix) then
            Error('OBS[%1]', Observed);
    end;

    [Test] procedure O_FindLast_Land() begin Run('O', 'FindLast', 'Land'); end;
    [Test] procedure O_FindLast_Stay() begin Run('O', 'FindLast', 'Stay'); end;
    [Test] procedure A_None_Land() begin Run('A', 'None', 'Land'); end;
    [Test] procedure A_None_Stay() begin Run('A', 'None', 'Stay'); end;
    [Test] procedure A_Delete_Land() begin Run('A', 'Delete', 'Land'); end;
    [Test] procedure A_Delete_Stay() begin Run('A', 'Delete', 'Stay'); end;
    [Test] procedure A_GetOther_Land() begin Run('A', 'GetOther', 'Land'); end;
    [Test] procedure A_GetOther_Stay() begin Run('A', 'GetOther', 'Stay'); end;
    [Test] procedure A_Next_Land() begin Run('A', 'Next', 'Land'); end;
    [Test] procedure A_Next_Stay() begin Run('A', 'Next', 'Stay'); end;
    [Test] procedure A_FindLast_Land() begin Run('A', 'FindLast', 'Land'); end;
    [Test] procedure A_FindLast_Stay() begin Run('A', 'FindLast', 'Stay'); end;
    [Test] procedure A_Reset_Land() begin Run('A', 'Reset', 'Land'); end;
    [Test] procedure A_Reset_Stay() begin Run('A', 'Reset', 'Stay'); end;
    [Test] procedure A_RangeIn_Land() begin Run('A', 'RangeIn', 'Land'); end;
    [Test] procedure A_RangeIn_Stay() begin Run('A', 'RangeIn', 'Stay'); end;
    [Test] procedure A_InsertLast_Land() begin Run('A', 'InsertLast', 'Land'); end;
    [Test] procedure A_InsertLast_Stay() begin Run('A', 'InsertLast', 'Stay'); end;
    [Test] procedure A_UpdateTrue_Land() begin Run('A', 'UpdateTrue', 'Land'); end;
    [Test] procedure A_UpdateTrue_Stay() begin Run('A', 'UpdateTrue', 'Stay'); end;
    [Test] procedure A_Save_Land() begin Run('A', 'Save', 'Land'); end;
    [Test] procedure A_Save_Stay() begin Run('A', 'Save', 'Stay'); end;
    [Test] procedure A_Error_Land() begin Run('A', 'Error', 'Land'); end;
    [Test] procedure A_Error_Stay() begin Run('A', 'Error', 'Stay'); end;
    [Test] procedure E_None_Land()begin Run('E', 'None', 'Land'); end;
    [Test] procedure E_None_Stay() begin Run('E', 'None', 'Stay'); end;
    [Test] procedure E_Delete_Land() begin Run('E', 'Delete', 'Land'); end;
    [Test] procedure E_Delete_Stay() begin Run('E', 'Delete', 'Stay'); end;
    [Test] procedure E_DeleteAll_Land() begin Run('E', 'DeleteAll', 'Land'); end;
    [Test] procedure E_DeleteAll_Stay() begin Run('E', 'DeleteAll', 'Stay'); end;
    [Test] procedure E_DeleteBack_Land() begin Run('E', 'DeleteBack', 'Land'); end;
    [Test] procedure E_DeleteBack_Stay() begin Run('E', 'DeleteBack', 'Stay'); end;
    [Test] procedure E_GetOther_Land() begin Run('E', 'GetOther', 'Land'); end;
    [Test] procedure E_GetOther_Stay() begin Run('E', 'GetOther', 'Stay'); end;
    [Test] procedure E_GetBack_Land() begin Run('E', 'GetBack', 'Land'); end;
    [Test] procedure E_GetBack_Stay() begin Run('E', 'GetBack', 'Stay'); end;
    [Test] procedure E_Next_Land() begin Run('E', 'Next', 'Land'); end;
    [Test] procedure E_Next_Stay() begin Run('E', 'Next', 'Stay'); end;
    [Test] procedure E_Prev_Land() begin Run('E', 'Prev', 'Land'); end;
    [Test] procedure E_Prev_Stay() begin Run('E', 'Prev', 'Stay'); end;
    [Test] procedure E_NextBack_Land() begin Run('E', 'NextBack', 'Land'); end;
    [Test] procedure E_NextBack_Stay() begin Run('E', 'NextBack', 'Stay'); end;
    [Test] procedure E_FindFirst_Land() begin Run('E', 'FindFirst', 'Land'); end;
    [Test] procedure E_FindFirst_Stay() begin Run('E', 'FindFirst', 'Stay'); end;
    [Test] procedure E_FindLast_Land() begin Run('E', 'FindLast', 'Land'); end;
    [Test] procedure E_FindLast_Stay() begin Run('E', 'FindLast', 'Stay'); end;
    [Test] procedure E_FindSame_Land() begin Run('E', 'FindSame', 'Land'); end;
    [Test] procedure E_FindSame_Stay() begin Run('E', 'FindSame', 'Stay'); end;
    [Test] procedure E_Reset_Land() begin Run('E', 'Reset', 'Land'); end;
    [Test] procedure E_Reset_Stay() begin Run('E', 'Reset', 'Stay'); end;
    [Test] procedure E_RangeReset_Land() begin Run('E', 'RangeReset', 'Land'); end;
    [Test] procedure E_RangeReset_Stay() begin Run('E', 'RangeReset', 'Stay'); end;
    [Test] procedure E_RangeIn_Land() begin Run('E', 'RangeIn', 'Land'); end;
    [Test] procedure E_RangeIn_Stay() begin Run('E', 'RangeIn', 'Stay'); end;
    [Test] procedure E_RangeOut_Land() begin Run('E', 'RangeOut', 'Land'); end;
    [Test] procedure E_RangeOut_Stay() begin Run('E', 'RangeOut', 'Stay'); end;
    [Test] procedure E_RangeHist_Land() begin Run('E', 'RangeHist', 'Land'); end;
    [Test] procedure E_RangeHist_Stay() begin Run('E', 'RangeHist', 'Stay'); end;
    [Test] procedure E_RangeDoc_Land() begin Run('E', 'RangeDoc', 'Land'); end;
    [Test] procedure E_RangeDoc_Stay() begin Run('E', 'RangeDoc', 'Stay'); end;
    [Test] procedure E_Group2_Land() begin Run('E', 'Group2', 'Land'); end;
    [Test] procedure E_Group2_Stay() begin Run('E', 'Group2', 'Stay'); end;
    [Test] procedure E_GroupLeft_Land() begin Run('E', 'GroupLeft', 'Land'); end;
    [Test] procedure E_GroupLeft_Stay() begin Run('E', 'GroupLeft', 'Stay'); end;
    [Test] procedure E_SetView_Land() begin Run('E', 'SetView', 'Land'); end;
    [Test] procedure E_SetView_Stay() begin Run('E', 'SetView', 'Stay'); end;
    [Test] procedure E_Descending_Land() begin Run('E', 'Descending', 'Land'); end;
    [Test] procedure E_Descending_Stay() begin Run('E', 'Descending', 'Stay'); end;
    [Test] procedure E_Key_Land() begin Run('E', 'Key', 'Land'); end;
    [Test] procedure E_Key_Stay() begin Run('E', 'Key', 'Stay'); end;
    [Test] procedure E_RecFilter_Land() begin Run('E', 'RecFilter', 'Land'); end;
    [Test] procedure E_RecFilter_Stay() begin Run('E', 'RecFilter', 'Stay'); end;
    [Test] procedure E_Mark_Land() begin Run('E', 'Mark', 'Land'); end;
    [Test] procedure E_Mark_Stay() begin Run('E', 'Mark', 'Stay'); end;
    [Test] procedure E_MarkedOnly_Land() begin Run('E', 'MarkedOnly', 'Land'); end;
    [Test] procedure E_MarkedOnly_Stay() begin Run('E', 'MarkedOnly', 'Stay'); end;
    [Test] procedure E_InsertLast_Land() begin Run('E', 'InsertLast', 'Land'); end;
    [Test] procedure E_InsertLast_Stay() begin Run('E', 'InsertLast', 'Stay'); end;
    [Test] procedure E_InsertFront_Land() begin Run('E', 'InsertFront', 'Land'); end;
    [Test] procedure E_InsertFront_Stay() begin Run('E', 'InsertFront', 'Stay'); end;
    [Test] procedure E_InsertBack_Land() begin Run('E', 'InsertBack', 'Land'); end;
    [Test] procedure E_InsertBack_Stay() begin Run('E', 'InsertBack', 'Stay'); end;
    [Test] procedure E_Modify_Land() begin Run('E', 'Modify', 'Land'); end;
    [Test] procedure E_Modify_Stay() begin Run('E', 'Modify', 'Stay'); end;
    [Test] procedure E_ModifyBack_Land() begin Run('E', 'ModifyBack', 'Land'); end;
    [Test] procedure E_ModifyBack_Stay() begin Run('E', 'ModifyBack', 'Stay'); end;
    [Test] procedure E_ModifyAll_Land() begin Run('E', 'ModifyAll', 'Land'); end;
    [Test] procedure E_ModifyAll_Stay() begin Run('E', 'ModifyAll', 'Stay'); end;
    [Test] procedure E_Rename_Land() begin Run('E', 'Rename', 'Land'); end;
    [Test] procedure E_Rename_Stay() begin Run('E', 'Rename', 'Stay'); end;
    [Test] procedure E_Assign_Land() begin Run('E', 'Assign', 'Land'); end;
    [Test] procedure E_Assign_Stay() begin Run('E', 'Assign', 'Stay'); end;
    [Test] procedure E_AssignKey_Land() begin Run('E', 'AssignKey', 'Land'); end;
    [Test] procedure E_AssignKey_Stay() begin Run('E', 'AssignKey', 'Stay'); end;
    [Test] procedure E_Init_Land() begin Run('E', 'Init', 'Land'); end;
    [Test] procedure E_Init_Stay() begin Run('E', 'Init', 'Stay'); end;
    [Test] procedure E_ClearRec_Land() begin Run('E', 'ClearRec', 'Land'); end;
    [Test] procedure E_ClearRec_Stay() begin Run('E', 'ClearRec', 'Stay'); end;
    [Test] procedure E_SetPosition_Land() begin Run('E', 'SetPosition', 'Land'); end;
    [Test] procedure E_SetPosition_Stay() begin Run('E', 'SetPosition', 'Stay'); end;
    [Test] procedure E_CopyOther_Land() begin Run('E', 'CopyOther', 'Land'); end;
    [Test] procedure E_CopyOther_Stay() begin Run('E', 'CopyOther', 'Stay'); end;
    [Test] procedure E_UpdateFalse_Land() begin Run('E', 'UpdateFalse', 'Land'); end;
    [Test] procedure E_UpdateFalse_Stay() begin Run('E', 'UpdateFalse', 'Stay'); end;
    [Test] procedure E_UpdateTrue_Land() begin Run('E', 'UpdateTrue', 'Land'); end;
    [Test] procedure E_UpdateTrue_Stay() begin Run('E', 'UpdateTrue', 'Stay'); end;
    [Test] procedure E_AssignUpdate_Land() begin Run('E', 'AssignUpdate', 'Land'); end;
    [Test] procedure E_AssignUpdate_Stay() begin Run('E', 'AssignUpdate', 'Stay'); end;
    [Test] procedure E_MoveUpdate_Land() begin Run('E', 'MoveUpdate', 'Land'); end;
    [Test] procedure E_MoveUpdate_Stay() begin Run('E', 'MoveUpdate', 'Stay'); end;
    [Test] procedure E_MoveUpdateTrue_Land() begin Run('E', 'MoveUpdateTrue', 'Land'); end;
    [Test] procedure E_MoveUpdateTrue_Stay() begin Run('E', 'MoveUpdateTrue', 'Stay'); end;
    [Test] procedure E_Save_Land() begin Run('E', 'Save', 'Land'); end;
    [Test] procedure E_Save_Stay() begin Run('E', 'Save', 'Stay'); end;
    [Test] procedure E_AssignSave_Land() begin Run('E', 'AssignSave', 'Land'); end;
    [Test] procedure E_AssignSave_Stay() begin Run('E', 'AssignSave', 'Stay'); end;
    [Test] procedure E_Activate_Land() begin Run('E', 'Activate', 'Land'); end;
    [Test] procedure E_Activate_Stay() begin Run('E', 'Activate', 'Stay'); end;
    [Test] procedure E_SelectionFilter_Land() begin Run('E', 'SelectionFilter', 'Land'); end;
    [Test] procedure E_SelectionFilter_Stay() begin Run('E', 'SelectionFilter', 'Stay'); end;
    [Test] procedure E_Editable_Land() begin Run('E', 'Editable', 'Land'); end;
    [Test] procedure E_Editable_Stay() begin Run('E', 'Editable', 'Stay'); end;
    [Test] procedure E_Commit_Land() begin Run('E', 'Commit', 'Land'); end;
    [Test] procedure E_Commit_Stay() begin Run('E', 'Commit', 'Stay'); end;
    [Test] procedure E_Close_Land() begin Run('E', 'Close', 'Land'); end;
    [Test] procedure E_Close_Stay() begin Run('E', 'Close', 'Stay'); end;
    [Test] procedure E_Error_Land() begin Run('E', 'Error', 'Land'); end;
    [Test] procedure E_Error_Stay() begin Run('E', 'Error', 'Stay'); end;
    [Test] procedure E_MoveError_Land() begin Run('E', 'MoveError', 'Land'); end;
    [Test] procedure E_MoveError_Stay() begin Run('E', 'MoveError', 'Stay'); end;
    [Test] procedure P_None_Land() begin Run('P', 'None', 'Land'); end;
    [Test] procedure P_None_Stay() begin Run('P', 'None', 'Stay'); end;
    [Test] procedure P_Delete_Land() begin Run('P', 'Delete', 'Land'); end;
    [Test] procedure P_Delete_Stay() begin Run('P', 'Delete', 'Stay'); end;
    [Test] procedure P_DeleteAll_Land() begin Run('P', 'DeleteAll', 'Land'); end;
    [Test] procedure P_DeleteAll_Stay() begin Run('P', 'DeleteAll', 'Stay'); end;
    [Test] procedure P_DeleteBack_Land() begin Run('P', 'DeleteBack', 'Land'); end;
    [Test] procedure P_DeleteBack_Stay() begin Run('P', 'DeleteBack', 'Stay'); end;
    [Test] procedure P_GetOther_Land() begin Run('P', 'GetOther', 'Land'); end;
    [Test] procedure P_GetOther_Stay() begin Run('P', 'GetOther', 'Stay'); end;
    [Test] procedure P_GetBack_Land() begin Run('P', 'GetBack', 'Land'); end;
    [Test] procedure P_GetBack_Stay() begin Run('P', 'GetBack', 'Stay'); end;
    [Test] procedure P_Next_Land() begin Run('P', 'Next', 'Land'); end;
    [Test] procedure P_Next_Stay() begin Run('P', 'Next', 'Stay'); end;
    [Test] procedure P_Prev_Land() begin Run('P', 'Prev', 'Land'); end;
    [Test] procedure P_Prev_Stay() begin Run('P', 'Prev', 'Stay'); end;
    [Test] procedure P_NextBack_Land() begin Run('P', 'NextBack', 'Land'); end;
    [Test] procedure P_NextBack_Stay() begin Run('P', 'NextBack', 'Stay'); end;
    [Test] procedure P_FindFirst_Land() begin Run('P', 'FindFirst', 'Land'); end;
    [Test] procedure P_FindFirst_Stay() begin Run('P', 'FindFirst', 'Stay'); end;
    [Test] procedure P_FindLast_Land() begin Run('P', 'FindLast', 'Land'); end;
    [Test] procedure P_FindLast_Stay() begin Run('P', 'FindLast', 'Stay'); end;
    [Test] procedure P_FindSame_Land() begin Run('P', 'FindSame', 'Land'); end;
    [Test] procedure P_FindSame_Stay() begin Run('P', 'FindSame', 'Stay'); end;
    [Test] procedure P_Reset_Land() begin Run('P', 'Reset', 'Land'); end;
    [Test] procedure P_Reset_Stay() begin Run('P', 'Reset', 'Stay'); end;
    [Test] procedure P_RangeReset_Land() begin Run('P', 'RangeReset', 'Land'); end;
    [Test] procedure P_RangeReset_Stay() begin Run('P', 'RangeReset', 'Stay'); end;
    [Test] procedure P_RangeIn_Land() begin Run('P', 'RangeIn', 'Land'); end;
    [Test] procedure P_RangeIn_Stay() begin Run('P', 'RangeIn', 'Stay'); end;
    [Test] procedure P_RangeOut_Land() begin Run('P', 'RangeOut', 'Land'); end;
    [Test] procedure P_RangeOut_Stay() begin Run('P', 'RangeOut', 'Stay'); end;
    [Test] procedure P_RangeHist_Land() begin Run('P', 'RangeHist', 'Land'); end;
    [Test] procedure P_RangeHist_Stay() begin Run('P', 'RangeHist', 'Stay'); end;
    [Test] procedure P_RangeDoc_Land() begin Run('P', 'RangeDoc', 'Land'); end;
    [Test] procedure P_RangeDoc_Stay() begin Run('P', 'RangeDoc', 'Stay'); end;
    [Test] procedure P_Group2_Land() begin Run('P', 'Group2', 'Land'); end;
    [Test] procedure P_Group2_Stay() begin Run('P', 'Group2', 'Stay'); end;
    [Test] procedure P_GroupLeft_Land() begin Run('P', 'GroupLeft', 'Land'); end;
    [Test] procedure P_GroupLeft_Stay() begin Run('P', 'GroupLeft', 'Stay'); end;
    [Test] procedure P_SetView_Land() begin Run('P', 'SetView', 'Land'); end;
    [Test] procedure P_SetView_Stay() begin Run('P', 'SetView', 'Stay'); end;
    [Test] procedure P_Descending_Land() begin Run('P', 'Descending', 'Land'); end;
    [Test] procedure P_Descending_Stay() begin Run('P', 'Descending', 'Stay'); end;
    [Test] procedure P_Key_Land() begin Run('P', 'Key', 'Land'); end;
    [Test] procedure P_Key_Stay() begin Run('P', 'Key', 'Stay'); end;
    [Test] procedure P_RecFilter_Land() begin Run('P', 'RecFilter', 'Land'); end;
    [Test] procedure P_RecFilter_Stay() begin Run('P', 'RecFilter', 'Stay'); end;
    [Test] procedure P_Mark_Land() begin Run('P', 'Mark', 'Land'); end;
    [Test] procedure P_Mark_Stay() begin Run('P', 'Mark', 'Stay'); end;
    [Test] procedure P_MarkedOnly_Land() begin Run('P', 'MarkedOnly', 'Land'); end;
    [Test] procedure P_MarkedOnly_Stay() begin Run('P', 'MarkedOnly', 'Stay'); end;
    [Test] procedure P_InsertLast_Land() begin Run('P', 'InsertLast', 'Land'); end;
    [Test] procedure P_InsertLast_Stay() begin Run('P', 'InsertLast', 'Stay'); end;
    [Test] procedure P_InsertFront_Land() begin Run('P', 'InsertFront', 'Land'); end;
    [Test] procedure P_InsertFront_Stay() begin Run('P', 'InsertFront', 'Stay'); end;
    [Test] procedure P_InsertBack_Land() begin Run('P', 'InsertBack', 'Land'); end;
    [Test] procedure P_InsertBack_Stay() begin Run('P', 'InsertBack', 'Stay'); end;
    [Test] procedure P_Modify_Land() begin Run('P', 'Modify', 'Land'); end;
    [Test] procedure P_Modify_Stay() begin Run('P', 'Modify', 'Stay'); end;
    [Test] procedure P_ModifyBack_Land() begin Run('P', 'ModifyBack', 'Land'); end;
    [Test] procedure P_ModifyBack_Stay() begin Run('P', 'ModifyBack', 'Stay'); end;
    [Test] procedure P_ModifyAll_Land() begin Run('P', 'ModifyAll', 'Land'); end;
    [Test] procedure P_ModifyAll_Stay() begin Run('P', 'ModifyAll', 'Stay'); end;
    [Test] procedure P_Rename_Land() begin Run('P', 'Rename', 'Land'); end;
    [Test] procedure P_Rename_Stay() begin Run('P', 'Rename', 'Stay'); end;
    [Test] procedure P_Assign_Land() begin Run('P', 'Assign', 'Land'); end;
    [Test] procedure P_Assign_Stay() begin Run('P', 'Assign', 'Stay'); end;
    [Test] procedure P_AssignKey_Land() begin Run('P', 'AssignKey', 'Land'); end;
    [Test] procedure P_AssignKey_Stay() begin Run('P', 'AssignKey', 'Stay'); end;
    [Test] procedure P_Init_Land() begin Run('P', 'Init', 'Land'); end;
    [Test] procedure P_Init_Stay() begin Run('P', 'Init', 'Stay'); end;
    [Test] procedure P_ClearRec_Land() begin Run('P', 'ClearRec', 'Land'); end;
    [Test] procedure P_ClearRec_Stay() begin Run('P', 'ClearRec', 'Stay'); end;
    [Test] procedure P_SetPosition_Land() begin Run('P', 'SetPosition', 'Land'); end;
    [Test] procedure P_SetPosition_Stay() begin Run('P', 'SetPosition', 'Stay'); end;
    [Test] procedure P_CopyOther_Land() begin Run('P', 'CopyOther', 'Land'); end;
    [Test] procedure P_CopyOther_Stay() begin Run('P', 'CopyOther', 'Stay'); end;
    [Test] procedure P_UpdateFalse_Land() begin Run('P', 'UpdateFalse', 'Land'); end;
    [Test] procedure P_UpdateFalse_Stay() begin Run('P', 'UpdateFalse', 'Stay'); end;
    [Test] procedure P_UpdateTrue_Land() begin Run('P', 'UpdateTrue', 'Land'); end;
    [Test] procedure P_UpdateTrue_Stay() begin Run('P', 'UpdateTrue', 'Stay'); end;
    [Test] procedure P_AssignUpdate_Land() begin Run('P', 'AssignUpdate', 'Land'); end;
    [Test] procedure P_AssignUpdate_Stay() begin Run('P', 'AssignUpdate', 'Stay'); end;
    [Test] procedure P_MoveUpdate_Land() begin Run('P', 'MoveUpdate', 'Land'); end;
    [Test] procedure P_MoveUpdate_Stay() begin Run('P', 'MoveUpdate', 'Stay'); end;
    [Test] procedure P_MoveUpdateTrue_Land() begin Run('P', 'MoveUpdateTrue', 'Land'); end;
    [Test] procedure P_MoveUpdateTrue_Stay() begin Run('P', 'MoveUpdateTrue', 'Stay'); end;
    [Test] procedure P_Save_Land() begin Run('P', 'Save', 'Land'); end;
    [Test] procedure P_Save_Stay() begin Run('P', 'Save', 'Stay'); end;
    [Test] procedure P_AssignSave_Land() begin Run('P', 'AssignSave', 'Land'); end;
    [Test] procedure P_AssignSave_Stay() begin Run('P', 'AssignSave', 'Stay'); end;
    [Test] procedure P_Activate_Land() begin Run('P', 'Activate', 'Land'); end;
    [Test] procedure P_Activate_Stay() begin Run('P', 'Activate', 'Stay'); end;
    [Test] procedure P_SelectionFilter_Land() begin Run('P', 'SelectionFilter', 'Land'); end;
    [Test] procedure P_SelectionFilter_Stay() begin Run('P', 'SelectionFilter', 'Stay'); end;
    [Test] procedure P_Editable_Land() begin Run('P', 'Editable', 'Land'); end;
    [Test] procedure P_Editable_Stay() begin Run('P', 'Editable', 'Stay'); end;
    [Test] procedure P_Commit_Land() begin Run('P', 'Commit', 'Land'); end;
    [Test] procedure P_Commit_Stay() begin Run('P', 'Commit', 'Stay'); end;
    [Test] procedure P_Close_Land() begin Run('P', 'Close', 'Land'); end;
    [Test] procedure P_Close_Stay() begin Run('P', 'Close', 'Stay'); end;
    [Test] procedure P_Error_Land() begin Run('P', 'Error', 'Land'); end;
    [Test] procedure P_Error_Stay() begin Run('P', 'Error', 'Stay'); end;
    [Test] procedure P_MoveError_Land() begin Run('P', 'MoveError', 'Land'); end;
    [Test] procedure P_MoveError_Stay() begin Run('P', 'MoveError', 'Stay'); end;
}
