// Cells C01 to C35 of a standalone app on a local server of the 28 series (runner issue 12332), as asserting tests,
// then controls and shapes nobody measured (they keep main's answer).
codeunit 50150 "TR Tests"
{
    Subtype = Test;

    var
        SubTxt: Label 'Truncate is not supported when the OnBeforeDelete and/or OnAfterDelete event is subscribed. Please remove the events subscriptions or use DeleteAll.', Locked = true;
        MediaTxt: Label 'Truncate is not supported when the field has Media and/or MediaSet fields.', Locked = true;
        FlowTxt: Label 'Truncate does not support filters on FlowFields.', Locked = true;
        TryTxt: Label 'Truncate is not supported in try functions.', Locked = true;
        TempTxt: Label 'Temporary tables does not support truncation.', Locked = true;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got <%1> want <%2>', Got, Want);
    end;

    // The result of a used Truncate, the last error and the rows left.
    local procedure Used(Ok: Boolean; Rows: Integer; WantOk: Boolean; WantText: Text; WantRows: Integer)
    begin
        Check(Format(Ok, 0, 9) + '|' + GetLastErrorText() + '|' + Format(Rows), Format(WantOk, 0, 9) + '|' + WantText + '|' + Format(WantRows));
        if not WantOk then
            Check(GetLastErrorCode(), 'DB:Ok');
    end;

    local procedure Raised(WantText: Text)
    begin
        Check(GetLastErrorText() + '|' + GetLastErrorCode(), WantText + '|DB:Ok');
    end;

    [Test]
    procedure C01_ManualBefore_Unbound_Used()
    var
        R: Record "TR Before";
        Ok: Boolean;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        ClearLastError();
        Ok := R.Truncate();
        Used(Ok, R.Count(), false, SubTxt, 1);
    end;

    [Test]
    procedure C02_ManualBefore_Unbound_Stmt()
    var
        R: Record "TR Before";
    begin
        asserterror R.Truncate();
        Raised(SubTxt);
    end;

    [Test]
    procedure C03_ManualAfter_Unbound_Used()
    var
        R: Record "TR After";
        Ok: Boolean;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        ClearLastError();
        Ok := R.Truncate();
        Used(Ok, R.Count(), false, SubTxt, 1);
    end;

    [Test]
    procedure C04_ManualAfter_Unbound_Stmt()
    var
        R: Record "TR After";
    begin
        asserterror R.Truncate();
        Raised(SubTxt);
    end;

    [Test]
    procedure C05_ManualBefore_Bound_Used()
    var
        R: Record "TR Before";
        S: Codeunit "TR Sub Before";
        Ok: Boolean;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        BindSubscription(S);
        ClearLastError();
        Ok := R.Truncate();
        Used(Ok, R.Count(), false, SubTxt, 1);
    end;

    [Test]
    procedure C06_ManualAfter_Bound_Stmt()
    var
        R: Record "TR After";
        S: Codeunit "TR Sub After";
    begin
        BindSubscription(S);
        asserterror R.Truncate();
        Raised(SubTxt);
    end;

    [Test]
    procedure C07_StaticBefore_Used()
    var
        R: Record "TR Static";
        Ok: Boolean;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        ClearLastError();
        Ok := R.Truncate();
        Used(Ok, R.Count(), false, SubTxt, 1);
    end;

    [Test]
    procedure C08_ManualAfter_Temporary_Used()
    var
        R: Record "TR After" temporary;
        Ok: Boolean;
    begin
        R.Id := 1;
        R.Insert();
        ClearLastError();
        Ok := R.Truncate();
        Used(Ok, R.Count(), false, TempTxt, 1);
    end;

    [Test]
    procedure C09_ManualAfter_Temporary_Stmt()
    var
        R: Record "TR After" temporary;
    begin
        asserterror R.Truncate();
        Raised(TempTxt);
    end;

    [TryFunction]
    local procedure TryUsedAfter(var Ok: Boolean)
    var
        R: Record "TR After";
    begin
        Ok := R.Truncate();
    end;

    [Test]
    procedure C10_ManualAfter_TryFunction_Used()
    var
        R: Record "TR After";
        Ok, Outer : Boolean;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        Commit();
        ClearLastError();
        Ok := true;
        Outer := TryUsedAfter(Ok);
        Check(Format(Outer, 0, 9), 'true');
        Used(Ok, R.Count(), false, TryTxt, 1);
    end;

    [TryFunction]
    local procedure TryStmtAfter()
    var
        R: Record "TR After";
    begin
        R.Truncate();
    end;

    [Test]
    procedure C11_ManualAfter_TryFunction_Stmt()
    var
        R: Record "TR After";
        Outer: Boolean;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        Commit();
        ClearLastError();
        Outer := TryStmtAfter();
        Used(Outer, R.Count(), false, TryTxt, 1);
    end;

    [TryFunction]
    local procedure TryUsedPlain(var Ok: Boolean)
    var
        R: Record "TR Plain";
    begin
        Ok := R.Truncate();
    end;

    [Test]
    procedure C12_Plain_TryFunction_Used()
    var
        R: Record "TR Plain";
        Ok, Outer : Boolean;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        Commit();
        ClearLastError();
        Ok := true;
        Outer := TryUsedPlain(Ok);
        Check(Format(Outer, 0, 9), 'true');
        Used(Ok, R.Count(), false, TryTxt, 1);
    end;

    [Test]
    procedure C13_ManualAfter_RecordRef_Used()
    var
        R: Record "TR After";
        Ref: RecordRef;
        Ok: Boolean;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        Ref.Open(Database::"TR After");
        ClearLastError();
        Ok := Ref.Truncate();
        Used(Ok, R.Count(), false, SubTxt, 1);
    end;

    [Test]
    procedure C14_ManualAfter_RecordRef_Stmt()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"TR After");
        asserterror Ref.Truncate();
        Raised(SubTxt);
    end;

    [Test]
    procedure C15_MediaSet_Used()
    var
        R: Record "TR MediaSet";
        Ok: Boolean;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        ClearLastError();
        Ok := R.Truncate();
        Used(Ok, R.Count(), false, MediaTxt, 1);
    end;

    [Test]
    procedure C16_MediaSet_Stmt()
    var
        R: Record "TR MediaSet";
    begin
        asserterror R.Truncate();
        Raised(MediaTxt);
    end;

    [Test]
    procedure C17_Media_Used()
    var
        R: Record "TR Media";
        Ok: Boolean;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        ClearLastError();
        Ok := R.Truncate();
        Used(Ok, R.Count(), false, MediaTxt, 1);
    end;

    [Test]
    procedure C18_Media_Stmt()
    var
        R: Record "TR Media";
    begin
        asserterror R.Truncate();
        Raised(MediaTxt);
    end;

    [Test]
    procedure C19_FlowFilter_Used()
    var
        R: Record "TR Flow";
        Ok: Boolean;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        R.SetRange(Total, 5);
        ClearLastError();
        Ok := R.Truncate();
        R.Reset();
        Used(Ok, R.Count(), false, FlowTxt, 1);
    end;

    [Test]
    procedure C20_FlowFilter_Stmt()
    var
        R: Record "TR Flow";
    begin
        R.SetRange(Total, 5);
        asserterror R.Truncate();
        Raised(FlowTxt);
    end;

    [Test]
    procedure C21_FlowFilterGroup2_Used()
    var
        R: Record "TR Flow";
        Ok: Boolean;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        R.FilterGroup(2);
        R.SetRange(Total, 5);
        R.FilterGroup(0);
        ClearLastError();
        Ok := R.Truncate();
        R.FilterGroup(2);
        R.SetRange(Total);
        R.FilterGroup(0);
        Used(Ok, R.Count(), false, FlowTxt, 1);
    end;

    [Test]
    procedure C22_FlowFilterGroup2_Stmt()
    var
        R: Record "TR Flow";
    begin
        R.FilterGroup(2);
        R.SetRange(Total, 5);
        R.FilterGroup(0);
        asserterror R.Truncate();
        Raised(FlowTxt);
    end;

    [Test]
    procedure C23_MediaAndSubscriber_Used()
    var
        R: Record "TR MediaSub";
        Ok: Boolean;
    begin
        ClearLastError();
        Ok := R.Truncate();
        Used(Ok, 0, false, SubTxt, 0);
    end;

    [Test]
    procedure C24_FlowFilterAndSubscriber_Used()
    var
        R: Record "TR FlowSub";
        Ok: Boolean;
    begin
        R.SetRange(Total, 5);
        ClearLastError();
        Ok := R.Truncate();
        Used(Ok, 0, false, SubTxt, 0);
    end;

    [Test]
    procedure C25_MediaAndFlowFilter_Used()
    var
        R: Record "TR MediaFlow";
        Ok: Boolean;
    begin
        R.SetRange(Total, 5);
        ClearLastError();
        Ok := R.Truncate();
        Used(Ok, 0, false, MediaTxt, 0);
    end;

    [TryFunction]
    local procedure TryUsedMedia(var Ok: Boolean)
    var
        R: Record "TR Media";
    begin
        Ok := R.Truncate();
    end;

    [Test]
    procedure C26_Media_TryFunction_Used()
    var
        Ok, Outer : Boolean;
    begin
        ClearLastError();
        Ok := true;
        Outer := TryUsedMedia(Ok);
        Check(Format(Outer, 0, 9), 'true');
        Used(Ok, 0, false, TryTxt, 0);
    end;

    [Test]
    procedure C27_FlowNoFilter_Used()
    var
        R: Record "TR Flow";
        Ok: Boolean;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        ClearLastError();
        Ok := R.Truncate();
        Used(Ok, R.Count(), true, '', 0);
    end;

    [Test]
    procedure C28_ManualAfter_Empty_Used()
    var
        R: Record "TR After";
        Ok: Boolean;
    begin
        R.DeleteAll();
        ClearLastError();
        Ok := R.Truncate();
        Used(Ok, R.Count(), false, SubTxt, 0);
    end;

    [Test]
    procedure C29_Static_Stmt_C31_Code()
    var
        R: Record "TR Static";
    begin
        asserterror R.Truncate();
        Raised(SubTxt);
    end;

    [Test]
    procedure C30_MediaAndFlowFilter_Stmt()
    var
        R: Record "TR MediaFlow";
    begin
        R.SetRange(Total, 5);
        asserterror R.Truncate();
        Raised(MediaTxt);
    end;

    [Test]
    procedure C32_FlowFilter_StmtCode()
    var
        R: Record "TR Flow";
    begin
        R.SetRange(Total, 5);
        asserterror R.Truncate();
        Check(GetLastErrorCode(), 'DB:Ok');
    end;

    [Test]
    procedure C33_RunAfterRefused_NoEarlierWrite()
    var
        R: Record "TR After";
        Ok, Ran : Boolean;
    begin
        Commit();
        Ok := R.Truncate();
        Ran := Codeunit.Run(Codeunit::"TR Noop");
        Check(Format(Ok, 0, 9) + ',' + Format(Ran, 0, 9), 'false,true');
    end;

    [TryFunction]
    local procedure TryTemp(var Ok: Boolean)
    var
        R: Record "TR Plain" temporary;
    begin
        Ok := R.Truncate();
    end;

    [Test]
    procedure C34_TryFunction_Temporary_Used()
    var
        Ok, Outer : Boolean;
    begin
        ClearLastError();
        Ok := true;
        Outer := TryTemp(Ok);
        Check(Format(Outer, 0, 9), 'true');
        Used(Ok, 0, false, TempTxt, 0);
    end;

    [TryFunction]
    local procedure TryRef(var Ok: Boolean)
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"TR Plain");
        Ok := Ref.Truncate();
    end;

    [Test]
    procedure C35_RecordRef_TryFunction_Used()
    var
        Ok, Outer : Boolean;
    begin
        ClearLastError();
        Ok := true;
        Outer := TryRef(Ok);
        Check(Format(Outer, 0, 9), 'true');
        Used(Ok, 0, false, TryTxt, 0);
    end;

    // The other reasons of C33, taken the same: a refused used Truncate starts no write transaction.
    [Test]
    procedure C36_Media_RunAfterRefused()
    var
        R: Record "TR Media";
        Ok, Ran : Boolean;
    begin
        Commit();
        Ok := R.Truncate();
        Ran := Codeunit.Run(Codeunit::"TR Noop");
        Check(Format(Ok, 0, 9) + ',' + Format(Ran, 0, 9), 'false,true');
    end;

    [Test]
    procedure C37_FlowFilter_RunAfterRefused()
    var
        R: Record "TR Flow";
        Ok, Ran : Boolean;
    begin
        Commit();
        R.SetRange(Total, 5);
        Ok := R.Truncate();
        Ran := Codeunit.Run(Codeunit::"TR Noop");
        Check(Format(Ok, 0, 9) + ',' + Format(Ran, 0, 9), 'false,true');
    end;

    // A Truncate that runs starts the write transaction.
    [Test]
    procedure Control_Plain_RunAfter()
    var
        R: Record "TR Plain";
        Ok: Boolean;
    begin
        Commit();
        Ok := R.Truncate();
        asserterror RunNoop();
        Check(Format(Ok, 0, 9) + ',' + GetLastErrorCode(), 'true,DB:Ok');
    end;

    local procedure RunNoop()
    var
        Ran: Boolean;
    begin
        Ran := Codeunit.Run(Codeunit::"TR Noop");
    end;

    // Not measured: the write start of a refused Truncate of a virtual table keeps main's answer.
    [Test]
    procedure Unmeasured_Virtual_RunAfterRefused()
    var
        R: Record Integer;
        Ok: Boolean;
    begin
        Commit();
        Ok := R.Truncate();
        asserterror RunNoop();
        Check(Format(Ok, 0, 9) + ',' + GetLastErrorCode(), 'false,DB:Ok');
    end;

    // Controls: what runs on main runs the same.
    [Test]
    procedure Control_Plain_Used()
    var
        R: Record "TR Plain";
        Ok: Boolean;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        ClearLastError();
        Ok := R.Truncate();
        Used(Ok, R.Count(), true, '', 0);
    end;

    [Test]
    procedure Control_Plain_Stmt()
    var
        R: Record "TR Plain";
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        R.Truncate();
        Check(Format(R.Count()), '0');
    end;

    // The result of the TryFunction is not used: an ordinary call.
    [Test]
    procedure Control_UnusedTryFunction_Plain()
    var
        R: Record "TR Plain";
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        TryStmtPlain();
        Check(Format(R.Count()), '0');
    end;

    [TryFunction]
    local procedure TryStmtPlain()
    var
        R: Record "TR Plain";
    begin
        R.Truncate();
    end;

    // Not measured: a virtual table inside a used TryFunction.
    [TryFunction]
    local procedure TryVirtual(var Ok: Boolean)
    var
        R: Record Integer;
    begin
        Ok := R.Truncate();
    end;

    [Test]
    procedure Unmeasured_Virtual_TryFunction_Used()
    var
        Ok, Outer : Boolean;
    begin
        ClearLastError();
        Ok := true;
        Outer := TryVirtual(Ok);
        Check(Format(Outer, 0, 9) + ',' + Format(Ok, 0, 9) + ',' + GetLastErrorText(), 'true,false,The table does not support truncation.');
    end;

    // Which text wins when more than one reason holds: the cells of codeunit "LT TRF Pair Tests", corpus PR 3113.
    [Test]
    procedure P01_MediaStatic_Used()
    var
        R: Record "TR MediaStatic";
        Ok: Boolean;
    begin
        ClearLastError();
        Ok := R.Truncate();
        Used(Ok, 0, false, SubTxt, 0);
    end;

    [Test]
    procedure P02_MediaStatic_Stmt()
    var
        R: Record "TR MediaStatic";
    begin
        asserterror R.Truncate();
        Raised(SubTxt);
    end;

    [Test]
    procedure P03_SetStatic_Used()
    var
        R: Record "TR SetStatic";
        Ok: Boolean;
    begin
        ClearLastError();
        Ok := R.Truncate();
        Used(Ok, 0, false, SubTxt, 0);
    end;

    [Test]
    procedure P04_SetStatic_Stmt()
    var
        R: Record "TR SetStatic";
    begin
        asserterror R.Truncate();
        Raised(SubTxt);
    end;

    [Test]
    procedure P05_MediaManual_Stmt()
    var
        R: Record "TR MediaSub";
    begin
        asserterror R.Truncate();
        Raised(SubTxt);
    end;

    [Test]
    procedure P06_FlowStatic_Stmt()
    var
        R: Record "TR FlowSub";
    begin
        R.SetRange(Total, 5);
        asserterror R.Truncate();
        Raised(SubTxt);
    end;

    [Test]
    procedure P07_FlowManual_Used()
    var
        R: Record "TR FlowManual";
        Ok: Boolean;
    begin
        R.SetRange(Total, 5);
        ClearLastError();
        Ok := R.Truncate();
        Used(Ok, 0, false, SubTxt, 0);
    end;

    [Test]
    procedure P08_FlowManual_Stmt()
    var
        R: Record "TR FlowManual";
    begin
        R.SetRange(Total, 5);
        asserterror R.Truncate();
        Raised(SubTxt);
    end;

    [Test]
    procedure P09_MediaFlowStatic_Used()
    var
        R: Record "TR MFStatic";
        Ok: Boolean;
    begin
        R.SetRange(Total, 5);
        ClearLastError();
        Ok := R.Truncate();
        Used(Ok, 0, false, SubTxt, 0);
    end;

    [Test]
    procedure P10_MediaFlowStatic_Stmt()
    var
        R: Record "TR MFStatic";
    begin
        R.SetRange(Total, 5);
        asserterror R.Truncate();
        Raised(SubTxt);
    end;

    [TryFunction]
    local procedure TryStmtMedia()
    var
        R: Record "TR Media";
    begin
        R.Truncate();
    end;

    [Test]
    procedure P11_Try_Media_Stmt()
    begin
        ClearLastError();
        Check(Format(TryStmtMedia(), 0, 9), 'false');
        Raised(TryTxt);
    end;

    [TryFunction]
    local procedure TryUsedFlow(var Ok: Boolean)
    var
        R: Record "TR Flow";
    begin
        R.SetRange(Total, 5);
        Ok := R.Truncate();
    end;

    [Test]
    procedure P12_Try_Flow_Used()
    var
        Ok, Outer : Boolean;
    begin
        ClearLastError();
        Ok := true;
        Outer := TryUsedFlow(Ok);
        Check(Format(Outer, 0, 9), 'true');
        Used(Ok, 0, false, TryTxt, 0);
    end;

    [TryFunction]
    local procedure TryStmtFlow()
    var
        R: Record "TR Flow";
    begin
        R.SetRange(Total, 5);
        R.Truncate();
    end;

    [Test]
    procedure P13_Try_Flow_Stmt()
    begin
        ClearLastError();
        Check(Format(TryStmtFlow(), 0, 9), 'false');
        Raised(TryTxt);
    end;

    [TryFunction]
    local procedure TryUsedStatic(var Ok: Boolean)
    var
        R: Record "TR Static";
    begin
        Ok := R.Truncate();
    end;

    [Test]
    procedure P14_Try_Static_Used()
    var
        Ok, Outer : Boolean;
    begin
        ClearLastError();
        Ok := true;
        Outer := TryUsedStatic(Ok);
        Check(Format(Outer, 0, 9), 'true');
        Used(Ok, 0, false, TryTxt, 0);
    end;

    [TryFunction]
    local procedure TryStmtStatic()
    var
        R: Record "TR Static";
    begin
        R.Truncate();
    end;

    [Test]
    procedure P15_Try_Static_Stmt()
    begin
        ClearLastError();
        Check(Format(TryStmtStatic(), 0, 9), 'false');
        Raised(TryTxt);
    end;

    [TryFunction]
    local procedure TryUsedMediaStatic(var Ok: Boolean)
    var
        R: Record "TR MediaStatic";
    begin
        Ok := R.Truncate();
    end;

    [Test]
    procedure P16_Try_MediaStatic_Used()
    var
        Ok, Outer : Boolean;
    begin
        ClearLastError();
        Ok := true;
        Outer := TryUsedMediaStatic(Ok);
        Check(Format(Outer, 0, 9), 'true');
        Used(Ok, 0, false, TryTxt, 0);
    end;

    [TryFunction]
    local procedure TryStmtMediaStatic()
    var
        R: Record "TR MediaStatic";
    begin
        R.Truncate();
    end;

    [Test]
    procedure P17_Try_MediaStatic_Stmt()
    begin
        ClearLastError();
        Check(Format(TryStmtMediaStatic(), 0, 9), 'false');
        Raised(TryTxt);
    end;

    [Test]
    procedure P18_TryRefusal_RunAfter()
    var
        Ok, Outer, Ran : Boolean;
    begin
        Commit();
        Outer := TryUsedStatic(Ok);
        Ran := Codeunit.Run(Codeunit::"TR Noop");
        Check(Format(Outer, 0, 9) + ',' + Format(Ok, 0, 9) + ',' + Format(Ran, 0, 9), 'true,false,true');
    end;

    // Not measured: a FlowField filter with the OnDatabaseDelete event enabled. Kept last: the runner refuses it.
    [Test]
    procedure Unmeasured_FlowFilter_DatabaseDelete_Used()
    var
        R: Record "TR Global";
        Ok: Boolean;
    begin
        R.SetRange(Total, 5);
        Ok := R.Truncate();
        Check(Format(Ok, 0, 9), 'false');
    end;
}
