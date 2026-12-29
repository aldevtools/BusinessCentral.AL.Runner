// E: of the extension's own control. One result: what the call said, '>', the filters and the row after the '=' filter, ':', a walk from First.
// '*' = IsHist is Yes, '!' = an error, 'n' = the call answered No. The Enum text is written after '/' when it differs.

codeunit 88645 "XA HXR E Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "XA HXR Log";
        Shown: Text;

    [TryFunction]
    local procedure Write(var P: TestPage "XA HXR Host"; Body: Text)
    begin
        P.ExtCtl.SetValue(Body);
    end;

    [TryFunction]
    local procedure Call(var P: TestPage "XA HXR Host"; Name: Text)
    var
        Line: Record "XA HXR Line";
        Good: Boolean;
    begin
        // A call of the page needs one action Invoke before it; an action is that Invoke itself.
        if Name in ['First', 'Last', 'Next', 'Prev', 'Key', 'Rec'] then
            P.Nop.Invoke();
        Good := true;
        case Name of
            'First': Good := P.First();
            'Last': Good := P.Last();
            'Next': Good := P.Next();
            'Prev': Good := P.Previous();
            'Key': Good := P.GoToKey(20);
            'Rec':
                begin
                    Line.Id := 20;
                    Good := P.GoToRecord(Line);
                end;
            'Empty': P.Nop.Invoke();
            'Show': P.ShowId.Invoke();
            'Modify': P.ModifyRec.Invoke();
            'Move': P.MoveRec.Invoke();
            'Update': P.UpdatePage.Invoke();
        end;
        if not Good then
            Shown += 'n';
    end;

    [TryFunction]
    local procedure SetOne(var P: TestPage "XA HXR Host"; OnEnum: Boolean)
    begin
        if OnEnum then
            P.Filter.SetFilter(DocType, '=Order')
        else
            P.Filter.SetFilter(IsHist, '=1');
    end;

    local procedure Star(Hist: Text): Text
    begin
        if Hist = 'Yes' then
            exit('*');
    end;

    [TryFunction]
    local procedure Cell(Body: Text; Name: Text; OnEnum: Boolean)
    var
        P: TestPage "XA HXR Host";
        Guard: Integer;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(30);
        if not Write(P, Body) then
            Shown += '!';
        if not Call(P, Name) then
            Shown += '!';
        Shown += Log.Take() + '>';
        if not SetOne(P, OnEnum) then
            Shown += '!' + GetLastErrorText() + '!';
        Shown += P.Filter.GetFilter(DocType) + P.Filter.GetFilter(IsHist) + Log.Take();
        Shown += P.IdCtl.Value() + Star(P.HistCtl.Value()) + ':';
        if P.First() then
            repeat
                Shown += P.IdCtl.Value() + Star(P.HistCtl.Value()) + ' ';
                Guard += 1;
            until (Guard > 9) or not P.Next();
        P.Close();
    end;

    local procedure Take(Body: Text; Name: Text; OnEnum: Boolean): Text
    begin
        Shown := '';
        Log.Take();
        if not Cell(Body, Name, OnEnum) then
            Shown += '#' + GetLastErrorText();
        exit(Shown);
    end;

    local procedure Run(Body: Text; Name: Text)
    var
        Expected: Codeunit "XA HXR Expected";
        Observed: Text;
        OfEnum: Text;
    begin
        Observed := Take(Body, Name, false);
        OfEnum := Take(Body, Name, true);
        if OfEnum <> Observed then
            Observed += '/' + OfEnum;
        if Observed <> Expected.Get('E_' + Body + '_' + Name) then
            Error('OBS[%1]', Observed);
    end;

    [Test] procedure E_NoneB_None() begin Run('NoneB', 'None'); end;
    [Test] procedure E_NoneB_First() begin Run('NoneB', 'First'); end;
    [Test] procedure E_NoneB_Key() begin Run('NoneB', 'Key'); end;
    [Test] procedure E_NoneB_Empty() begin Run('NoneB', 'Empty'); end;
    [Test] procedure E_NoneB_Show() begin Run('NoneB', 'Show'); end;
    [Test] procedure E_NoneB_Modify() begin Run('NoneB', 'Modify'); end;
    [Test] procedure E_NoneB_Move() begin Run('NoneB', 'Move'); end;
    [Test] procedure E_NoneB_Update() begin Run('NoneB', 'Update'); end;
    [Test] procedure E_NoneM_None() begin Run('NoneM', 'None'); end;
    [Test] procedure E_NoneM_First() begin Run('NoneM', 'First'); end;
    [Test] procedure E_NoneM_Key() begin Run('NoneM', 'Key'); end;
    [Test] procedure E_NoneM_Empty() begin Run('NoneM', 'Empty'); end;
    [Test] procedure E_NoneM_Show() begin Run('NoneM', 'Show'); end;
    [Test] procedure E_NoneM_Modify() begin Run('NoneM', 'Modify'); end;
    [Test] procedure E_NoneM_Move() begin Run('NoneM', 'Move'); end;
    [Test] procedure E_NoneM_Update() begin Run('NoneM', 'Update'); end;
    [Test] procedure E_InsFrontB_None() begin Run('InsFrontB', 'None'); end;
    [Test] procedure E_InsFrontB_First() begin Run('InsFrontB', 'First'); end;
    [Test] procedure E_InsFrontB_Key() begin Run('InsFrontB', 'Key'); end;
    [Test] procedure E_InsFrontB_Empty() begin Run('InsFrontB', 'Empty'); end;
    [Test] procedure E_InsFrontB_Show() begin Run('InsFrontB', 'Show'); end;
    [Test] procedure E_InsFrontB_Modify() begin Run('InsFrontB', 'Modify'); end;
    [Test] procedure E_InsFrontB_Move() begin Run('InsFrontB', 'Move'); end;
    [Test] procedure E_InsFrontB_Update() begin Run('InsFrontB', 'Update'); end;
    [Test] procedure E_InsFrontM_None() begin Run('InsFrontM', 'None'); end;
    [Test] procedure E_InsFrontM_First() begin Run('InsFrontM', 'First'); end;
    [Test] procedure E_InsFrontM_Key() begin Run('InsFrontM', 'Key'); end;
    [Test] procedure E_InsFrontM_Empty() begin Run('InsFrontM', 'Empty'); end;
    [Test] procedure E_InsFrontM_Show() begin Run('InsFrontM', 'Show'); end;
    [Test] procedure E_InsFrontM_Modify() begin Run('InsFrontM', 'Modify'); end;
    [Test] procedure E_InsFrontM_Move() begin Run('InsFrontM', 'Move'); end;
    [Test] procedure E_InsFrontM_Update() begin Run('InsFrontM', 'Update'); end;
    [Test] procedure E_InsBeforeB_None() begin Run('InsBeforeB', 'None'); end;
    [Test] procedure E_InsBeforeB_First() begin Run('InsBeforeB', 'First'); end;
    [Test] procedure E_InsBeforeB_Key() begin Run('InsBeforeB', 'Key'); end;
    [Test] procedure E_InsBeforeB_Empty() begin Run('InsBeforeB', 'Empty'); end;
    [Test] procedure E_InsBeforeB_Show() begin Run('InsBeforeB', 'Show'); end;
    [Test] procedure E_InsBeforeB_Modify() begin Run('InsBeforeB', 'Modify'); end;
    [Test] procedure E_InsBeforeB_Move() begin Run('InsBeforeB', 'Move'); end;
    [Test] procedure E_InsBeforeB_Update() begin Run('InsBeforeB', 'Update'); end;
    [Test] procedure E_DelFirstB_None() begin Run('DelFirstB', 'None'); end;
    [Test] procedure E_DelFirstB_First() begin Run('DelFirstB', 'First'); end;
    [Test] procedure E_DelFirstB_Key() begin Run('DelFirstB', 'Key'); end;
    [Test] procedure E_DelFirstB_Empty() begin Run('DelFirstB', 'Empty'); end;
    [Test] procedure E_DelFirstB_Show() begin Run('DelFirstB', 'Show'); end;
    [Test] procedure E_DelFirstB_Modify() begin Run('DelFirstB', 'Modify'); end;
    [Test] procedure E_DelFirstB_Move() begin Run('DelFirstB', 'Move'); end;
    [Test] procedure E_DelFirstB_Update() begin Run('DelFirstB', 'Update'); end;
    [Test] procedure E_DelLastB_None() begin Run('DelLastB', 'None'); end;
    [Test] procedure E_DelLastB_First() begin Run('DelLastB', 'First'); end;
    [Test] procedure E_DelLastB_Key() begin Run('DelLastB', 'Key'); end;
    [Test] procedure E_DelLastB_Empty() begin Run('DelLastB', 'Empty'); end;
    [Test] procedure E_DelLastB_Show() begin Run('DelLastB', 'Show'); end;
    [Test] procedure E_DelLastB_Modify() begin Run('DelLastB', 'Modify'); end;
    [Test] procedure E_DelLastB_Move() begin Run('DelLastB', 'Move'); end;
    [Test] procedure E_DelLastB_Update() begin Run('DelLastB', 'Update'); end;
    [Test] procedure E_DelOwnS_None() begin Run('DelOwnS', 'None'); end;
    [Test] procedure E_DelOwnS_First() begin Run('DelOwnS', 'First'); end;
    [Test] procedure E_DelOwnS_Key() begin Run('DelOwnS', 'Key'); end;
    [Test] procedure E_DelOwnS_Empty() begin Run('DelOwnS', 'Empty'); end;
    [Test] procedure E_DelOwnS_Show() begin Run('DelOwnS', 'Show'); end;
    [Test] procedure E_DelOwnS_Modify() begin Run('DelOwnS', 'Modify'); end;
    [Test] procedure E_DelOwnS_Move() begin Run('DelOwnS', 'Move'); end;
    [Test] procedure E_DelOwnS_Update() begin Run('DelOwnS', 'Update'); end;
    [Test] procedure E_ReplB_None() begin Run('ReplB', 'None'); end;
    [Test] procedure E_ReplB_First() begin Run('ReplB', 'First'); end;
    [Test] procedure E_ReplB_Key() begin Run('ReplB', 'Key'); end;
    [Test] procedure E_ReplB_Empty() begin Run('ReplB', 'Empty'); end;
    [Test] procedure E_ReplB_Show() begin Run('ReplB', 'Show'); end;
    [Test] procedure E_ReplB_Modify() begin Run('ReplB', 'Modify'); end;
    [Test] procedure E_ReplB_Move() begin Run('ReplB', 'Move'); end;
    [Test] procedure E_ReplB_Update() begin Run('ReplB', 'Update'); end;
}
