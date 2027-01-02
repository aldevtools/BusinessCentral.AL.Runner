codeunit 50130 "NB Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        W: Codeunit "NB Work";

    local procedure Done(Seen: Text)
    begin
        Error('OBS<%1>', Seen + W.Stored());
    end;

    // The page of the cells: Stp after the control trigger on row Row.
    local procedure Run(Mode: Text; Ctl: Text; Stp: Text; Row: Integer; Edit: Boolean)
    var
        P: TestPage "NB List";
        Seen: Text;
        I: Integer;
    begin
        W.Rows(Mode);
        if Edit then
            P.OpenEdit()
        else
            P.OpenView();
        P.First();
        for I := 2 to Row do
            P.Next();
        case Ctl of
            'DD':
                P.Status.DrillDown();
            'AE':
                P.Status.AssistEdit();
            'LU':
                P.Status.Lookup();
        end;
        Seen := P.No.Value() + ':' + P.Status.Value();
        case Stp of
            'FIRST':
                Seen += ' ' + Format(P.First());
            'NEXT':
                Seen += ' ' + Format(P.Next());
            'PREV':
                Seen += ' ' + Format(P.Previous());
            'CLOSE':
                P.Close();
        end;
        if Stp <> 'CLOSE' then
            Seen += ' ' + P.No.Value() + ':' + P.Status.Value();
        Done(Seen);
    end;

    [Test]
    procedure Served_Assign_Next() begin Run('ASSIGN', 'DD', 'NEXT', 1, false); end;

    [Test]
    procedure Served_NotEditableBlob_Action_Close()
    var P: TestPage "NB Blob Store";
    begin
        P.OpenView(); P.Store.Invoke(); P.Close(); Error('OBS<closed>');
    end;

    [Test]
    procedure NotEditableBlob_OnModifyRecord_Action()
    var P: TestPage "NB Blob Store OnModify";
    begin
        P.OpenView(); P.Store.Invoke(); Error('OBS<%1>', P.Status.Value());
    end;

    [Test]
    procedure Served_Held_Action()
    var P: TestPage "NB Held List";
    begin
        P.OpenView(); P.Status.DrillDown(); P.Act.Invoke(); Error('OBS<%1>', P.Status.Value());
    end;

    [Test]
    procedure Served_Held_SetFilter()
    var P: TestPage "NB Held List";
    begin
        P.OpenView(); P.Status.DrillDown(); P.Filter.SetFilter("No.", '1..2'); Error('OBS<%1 %2>', P.No.Value(), P.Status.Value());
    end;

    [Test]
    procedure Served_Held_SetValue()
    var P: TestPage "NB Held List";
    begin
        P.OpenView(); P.Status.DrillDown(); P.Status.SetValue('typed'); P.Close(); Error('OBS<closed>');
    end;

    [Test]
    procedure Served_Assign_Close() begin Run('ASSIGN', 'DD', 'CLOSE', 1, false); end;

    [Test]
    procedure Served_Modify_Close() begin Run('MODIFY', 'DD', 'CLOSE', 1, false); end;

    [Test]
    procedure Served_AssistEdit_Assign_Next() begin Run('ASSIGN', 'AE', 'NEXT', 1, false); end;

    [Test]
    procedure Served_Lookup_Assign_Next() begin Run('ASSIGN', 'LU', 'NEXT', 1, false); end;

    [Test]
    procedure Served_Assign_PreviousFromRow2() begin Run('ASSIGN', 'DD', 'PREV', 2, false); end;

    [Test]
    procedure OpenEdit_Assign_Next() begin Run('ASSIGN', 'DD', 'NEXT', 1, true); end;

    [Test]
    procedure SaveRecord_Next() begin Run('SAVE', 'DD', 'NEXT', 1, false); end;

    [Test]
    procedure OtherVariable_Next() begin Run('OTHER', 'DD', 'NEXT', 1, false); end;

    [Test]
    procedure RecordRef_Next() begin Run('RECREF', 'DD', 'NEXT', 1, false); end;

    [Test]
    procedure Delete_First() begin Run('DELETE', 'DD', 'FIRST', 1, false); end;

    [Test]
    procedure Rename_Next() begin Run('RENAME', 'DD', 'NEXT', 1, false); end;

    [Test]
    procedure LastRow_Assign_Next() begin Run('ASSIGN', 'DD', 'NEXT', 3, false); end;

    [Test]
    procedure FirstRow_Assign_Previous() begin Run('ASSIGN', 'DD', 'PREV', 1, false); end;

    [Test]
    procedure SetValue_Before_Next()
    var
        P: TestPage "NB List";
    begin
        W.Rows('ASSIGN');
        P.OpenView();
        P.First();
        asserterror P.Status.SetValue('s');
        P.Status.DrillDown();
        P.Next();
        Done(P.Status.Value());
    end;

    [Test]
    procedure Trapped_Assign_Next()
    var
        P: TestPage "NB List";
    begin
        W.Rows('ASSIGN');
        P.Trap();
        Page.Run(Page::"NB List");
        P.First();
        P.Status.DrillDown();
        P.Next();
        Done(P.Status.Value());
    end;

    [Test]
    procedure Part_Assign_Next()
    var
        P: TestPage "NB Host";
    begin
        W.Rows('ASSIGN');
        P.OpenView();
        P.Lines.First();
        P.Lines.Status.DrillDown();
        P.Lines.Next();
        Done(P.Lines.Status.Value());
    end;

    [Test]
    [HandlerFunctions('ModalList')]
    procedure Modal_Assign_Next()
    begin
        W.Rows('ASSIGN');
        Page.RunModal(Page::"NB List");
        Done('closed');
    end;

    [ModalPageHandler]
    procedure ModalList(var P: TestPage "NB List")
    begin
        P.First();
        P.Status.DrillDown();
        P.Next();
    end;

    [Test]
    procedure AfterGetCurrRecord_Assign_Next()
    var P: TestPage "NB CurrRec";
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.First(); P.Status.DrillDown(); P.Next(); Done(P.Status.Value());
    end;

    [Test]
    procedure OnFindRecord_Assign_Next()
    var P: TestPage "NB Find";
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.First(); P.Status.DrillDown(); P.Next(); Done(P.Status.Value());
    end;

    [Test]
    procedure OnNextRecord_Assign_Next()
    var P: TestPage "NB Step";
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.First(); P.Status.DrillDown(); P.Next(); Done(P.Status.Value());
    end;

    [Test]
    procedure OnQueryClosePage_Assign_Close()
    var P: TestPage "NB Query";
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.First(); P.Status.DrillDown(); P.Close(); Done('closed');
    end;

    [Test]
    procedure Subscriber_Modify_Assign_Next()
    var P: TestPage "NB Subscribed Modify";
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.First(); P.Status.DrillDown(); P.Next(); Done(P.Status.Value());
    end;

    [Test]
    procedure Subscriber_Close_Assign_Close()
    var P: TestPage "NB Subscribed Close";
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.First(); P.Status.DrillDown(); P.Close(); Done('closed');
    end;

    [Test]
    procedure Subscriber_Read_Assign_Next()
    var P: TestPage "NB Subscribed Read";
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.First(); P.Status.DrillDown(); P.Next(); Done(P.Status.Value());
    end;

    [Test]
    procedure CurrPageUpdate_Assign_Next()
    var P: TestPage "NB Update";
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.First(); P.Status.DrillDown(); P.Next(); Done(P.Status.Value());
    end;

    [Test]
    procedure PageOnModifyRecord_Assign_Next()
    var P: TestPage "NB OnModify";
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.First(); P.Status.DrillDown(); P.Next(); Done(P.Status.Value());
    end;

    [Test]
    procedure Served_Card_Assign_Next()
    var P: TestPage "NB Card";
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.First(); P.Status.DrillDown(); P.Next(); Done(P.No.Value() + ':' + P.Status.Value());
    end;

    [Test]
    procedure CardDenied_Assign_Next()
    var P: TestPage "NB Card Denied";
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.First(); P.Status.DrillDown(); P.Next(); Done(P.No.Value() + ':' + P.Status.Value());
    end;

    [Test]
    procedure NotEditableNoBlob_Assign_Next()
    var P: TestPage "NB Not Editable";
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.First(); P.Status.DrillDown(); P.Next(); Done(P.Status.Value());
    end;

    [Test]
    procedure Worksheet_Assign_Next()
    var P: TestPage "NB Worksheet";
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.First(); P.Status.DrillDown(); P.Next(); Done(P.Status.Value());
    end;

    [Test]
    procedure ReadOnly_Modify_First()
    var P: TestPage "NB Read Only";
    begin
        W.Rows('MODIFY'); P.OpenView(); P.First(); P.Status.DrillDown(); P.First(); Done(P.Status.Value());
    end;

    [Test]
    procedure Served_Denied_Modify_Close()
    var P: TestPage "NB Denied";
    begin
        W.Rows('MODIFY'); P.OpenView(); P.First(); P.Status.DrillDown(); asserterror P.Close(); Done(GetLastErrorText());
    end;

    [Test]
    procedure DeniedOnModify_Modify_Close()
    var P: TestPage "NB Denied OnModify";
    begin
        W.Rows('MODIFY'); P.OpenView(); P.First(); P.Status.DrillDown(); P.Close(); Done('closed');
    end;

    [Test]
    procedure Quiet_Modify_Close()
    var
        Q: Record "NB Quiet";
        P: TestPage "NB Quiet List";
    begin
        Q.DeleteAll();
        Q."No." := 1;
        Q.Insert();
        P.OpenView();
        P.First();
        P.Status.DrillDown();
        P.Close();
        Q.Get(1);
        Error('OBS<%1>', Q.Status);
    end;

    // Last on the last row of a Card asks how the page came to it (cells CS_Edge_Last_LL, CX_Edge_Last_K3, CX_Edge_Last_NN).
    local procedure CardLast(Route: Text)
    var
        P: TestPage "NB Card";
        Seen: Text;
    begin
        W.Rows('ASSIGN');
        P.OpenView();
        case Route of
            'LAST':
                P.Last();
            'NEXT':
                begin
                    P.Next();
                    P.Next();
                end;
            'KEY':
                P.GoToKey(3);
            'FILTER':
                P.Filter.SetFilter("No.", '3');
        end;
        P.Status.DrillDown();
        Seen := Format(P.Last());
        Seen += ' ' + Format(P.Next());
        Done(Seen + ' ' + P.No.Value() + ':' + P.Status.Value());
    end;

    [Test]
    procedure Served_CardLast_AfterLast() begin CardLast('LAST'); end;

    [Test]
    procedure Served_CardLast_AfterNext() begin CardLast('NEXT'); end;

    [Test]
    procedure Served_CardLast_AfterGoToKey() begin CardLast('KEY'); end;

    // A route no cell has: main's answer.
    [Test]
    procedure CardLast_AfterSetFilter() begin CardLast('FILTER'); end;

    // A step on a Card after it refused a move (cells CR_Ref_OKOpen, CR_Ref_New, CR_Ref_Key).
    local procedure CardRefused(Stp: Text)
    var
        P: TestPage "NB Card Denied";
        Seen: Text;
    begin
        W.Rows('ASSIGN');
        P.OpenView();
        P.Status.DrillDown();
        Seen := Format(P.Next());
        case Stp of
            'OK':
                P.OK().Invoke();
            'NEW':
                P.New();
            'KEY':
                P.Filter.SetCurrentKey("No.");
        end;
        Seen += ' ' + P.No.Value() + ':' + P.Status.Value();
        P.Close();
        Done(Seen);
    end;

    [Test]
    procedure Served_CardRefused_OK() begin CardRefused('OK'); end;

    [Test]
    procedure Served_CardRefused_New() begin CardRefused('NEW'); end;

    [Test]
    procedure Served_CardRefused_SetCurrentKey() begin CardRefused('KEY'); end;

    // Reads keep the changed row held (cells CS_Rd_GF, CS_Rd_VC, CS_Rd_GE, CS_Rd_FVC).
    [Test]
    procedure Served_CardReads_Close()
    var
        P: TestPage "NB Card";
        Seen: Text;
    begin
        W.Rows('ASSIGN');
        P.OpenView();
        P.Status.DrillDown();
        Seen := '[' + P.Filter.GetFilter("No.") + ']';
        Seen += Format(P.ValidationErrorCount()) + '[' + P.GetValidationError() + ']' + Format(P.Status.ValidationErrorCount());
        P.Close();
        Done(Seen);
    end;

    // Edit without a refused move keeps main's answer (BC crashes there too, cell CR_Ctl_Edit).
    [Test]
    procedure CardNoMove_Edit()
    var P: TestPage "NB Card Denied";
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.Edit().Invoke(); Done(P.No.Value());
    end;

    // Each step after a refused move on a Card (corpus PR 3198: cells GR, GK, FF2, FN3, EXP, FL, VIEW, ACT).
    local procedure CardAfter(Stp: Text)
    var
        P: TestPage "NB Card Denied";
        R: Record "NB Row";
        Seen: Text;
    begin
        W.Rows('ASSIGN');
        P.OpenView();
        P.Status.DrillDown();
        Seen := Format(P.Next()) + ' ';
        case Stp of
            'GOTORECORD':
                begin
                    R.Get(3);
                    Seen += Format(P.GoToRecord(R));
                end;
            'GOTOKEY':
                Seen += Format(P.GoToKey(3));
            'FINDFIRST':
                Seen += Format(P.FindFirstField(P.No, 2));
            'FINDNEXT':
                Seen += Format(P.FindNextField(P.No, 3));
            'FINDPREVIOUS':
                Seen += Format(P.FindPreviousField(P.No, 1));
            'FINDUNUSED':
                begin
                    P.FindNextField(P.No, 3);
                    P.FindPreviousField(P.No, 1);
                end;
            'EXPAND':
                P.Expand(true);
            'FILTER':
                P.Filter.SetFilter("No.", '3');
            'VIEW':
                P.View().Invoke();
            'ACTION':
                P.Act.Invoke();
            'ASCENDING':
                P.Filter.Ascending(false);
            'SECONDCHANGE':
                P.Status.DrillDown();
        end;
        Seen +=' ' + Format(P.Next()) + ' ' + P.No.Value() + ':' + P.Status.Value();
        P.Close();
        Done(Seen);
    end;

    [Test]
    procedure Served_CardRefused_GoToRecord() begin CardAfter('GOTORECORD'); end;

    [Test]
    procedure Served_CardRefused_GoToKey() begin CardAfter('GOTOKEY'); end;

    [Test]
    procedure Served_CardRefused_FindFirstField() begin CardAfter('FINDFIRST'); end;

    [Test]
    procedure Served_CardRefused_FindNextField() begin CardAfter('FINDNEXT'); end;

    [Test]
    procedure Served_CardRefused_FindPreviousField() begin CardAfter('FINDPREVIOUS'); end;

    [Test]
    procedure Served_CardRefused_UnusedFind() begin CardAfter('FINDUNUSED'); end;

    [Test]
    procedure Served_CardRefused_Expand() begin CardAfter('EXPAND'); end;

    [Test]
    procedure Served_CardRefused_SetFilter() begin CardAfter('FILTER'); end;

    [Test]
    procedure Served_CardRefused_View() begin CardAfter('VIEW'); end;

    // The frozen page over a database table (corpus PR 3224: Ascending, and a second drill-down with the same value).
    [Test]
    procedure Served_CardRefused_Database_Ascending() begin CardAfter('ASCENDING'); end;

    [Test]
    procedure Served_CardRefused_Database_SameChange() begin CardAfter('SECONDCHANGE'); end;

    // A second change on the frozen page: the drill-down runs, the page moves nowhere and Close runs no trigger.
    local procedure SecondChange(Mode: Text)
    var
        P: TestPage "NB Card Denied";
        L: Codeunit "NB Log";
        Seen: Text;
    begin
        W.Rows('ASSIGN');
        P.OpenView();
        P.Status.DrillDown();
        P.Next();
        L.Start(Mode);
        if Mode = 'SAVE' then
            P.No.DrillDown()
        else
            P.Status.DrillDown();
        Seen := Format(P.Next()) + ' ' + P.No.Value() + ':' + P.Status.Value();
        P.Close();
        Done(Seen);
    end;

    [Test]
    procedure Served_Frozen_SecondAssign() begin SecondChange('ASSIGN'); end;

    [Test]
    procedure Served_Frozen_SecondModify() begin SecondChange('MODIFY'); end;

    [Test]
    procedure Served_Frozen_SecondOtherVar() begin SecondChange('OTHER'); end;

    [Test]
    procedure Served_Frozen_SecondRecordRef() begin SecondChange('RECREF'); end;

    [Test]
    procedure Served_Frozen_SecondDelete_Database() begin SecondChange('DELETE'); end;

    [Test]
    procedure Served_Frozen_SecondRename() begin SecondChange('RENAME'); end;

    [Test]
    procedure Served_Frozen_SaveRecord() begin SecondChange('SAVE'); end;

    [Test]
    procedure Served_Frozen_AscendingUsed()
    var P: TestPage "NB Card Denied"; Seen: Text;
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.Status.DrillDown(); P.Next();
        Seen := Format(P.Filter.Ascending(true)) + Format(P.Filter.Ascending(false)) + ' ' + P.No.Value();
        P.Close(); Done(Seen);
    end;

    // OnModifyRecord of the page: admitted over temporary rows, not over a database table.
    [Test]
    procedure Served_TempOnModify_Refused_Next()
    var P: TestPage "NB Card Temp OnModify"; Seen: Text;
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.Status.DrillDown(); Seen := Format(P.Next()) + ' ' + P.No.Value(); P.Close(); Done(Seen);
    end;

    [Test]
    procedure DbOnModify_Next()
    var P: TestPage "NB Card Db OnModify"; Seen: Text;
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.Status.DrillDown(); Seen := Format(P.Next()) + ' ' + P.No.Value(); P.Close(); Done(Seen);
    end;

    [Test]
    procedure Served_CardRefused_Action() begin CardAfter('ACTION'); end;

    [Test]
    procedure Served_QueryClose_Refused_Next()
    var P: TestPage "NB Card Denied Query";
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.Status.DrillDown(); P.Next(); P.Close(); Done('closed');
    end;

    [Test]
    procedure Served_CurrRecord_Refused_Next()
    var P: TestPage "NB Card Denied CurrRec"; Seen: Text;
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.Status.DrillDown(); Seen := Format(P.Next()) + ' ' + P.No.Value(); P.Close(); Done(Seen);
    end;

    [Test]
    procedure Served_Part_Refused_Next()
    var P: TestPage "NB Card Denied Part"; Seen: Text;
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.Status.DrillDown(); Seen := Format(P.Next()) + ' ' + P.No.Value(); P.Close(); Done(Seen);
    end;

    // View of a list after a refused move: BC crashes, the held row ends (cells LR_VIEW, LRN_VIEW).
    [Test]
    procedure Served_ListRefused_View()
    var P: TestPage "NB Denied"; Seen: Text;
    begin
        W.Rows('MODIFY'); P.OpenView(); P.First(); P.Status.DrillDown(); Seen := Format(P.Next());
        P.View().Invoke(); Seen += ' ' + Format(P.Next()) + ' ' + P.No.Value(); P.Close(); Done(Seen);
    end;

    // main refuses the three tests below: they stay last, or every later test is flagged on main only.
    [Test]
    procedure Served_ReadOnly_Assign_Close()
    var P: TestPage "NB Read Only";
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.First(); P.Status.DrillDown(); ClearLastError(); P.Close(); Done(GetLastErrorCode());
    end;

    [Test]
    procedure Served_Blob_Nothing_Close()
    var P: TestPage "NB Blob List";
    begin
        P.OpenView(); P.First(); P.Status.DrillDown(); P.Close(); Error('OBS<closed>');
    end;

    [Test]
    procedure Served_Blob_Action_First()
    var P: TestPage "NB Blob List";
    begin
        P.OpenView(); P.First(); P.Store.Invoke(); Error('OBS<%1 %2>', P.First(), P.Status.Value());
    end;

    // After a refused move BC crashes at Edit (cells CR_Ref_Edit, CRE_Ref_Edit, BR_Ref_Edit).
    [Test]
    procedure Served_CardRefused_Edit()
    var P: TestPage "NB Card Denied";
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.Status.DrillDown(); P.Next(); P.Edit().Invoke(); Done(P.No.Value());
    end;

    // View of a list after a refused move with a change the drill-down did not store: refused, as on main. Last, as above.
    [Test]
    procedure ListRefused_Unstored_View()
    var P: TestPage "NB Denied";
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.First(); P.Status.DrillDown(); P.Next(); P.View().Invoke(); Done(P.No.Value());
    end;

    // A part its host filled, on a held row: First and Last read it as main does, which does not run that read.
    [Test]
    procedure FilledPart_Assign_First()
    var P: TestPage "NB Filled Host";
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.Status.DrillDown(); P.First(); P.Close(); Done('ran');
    end;

    [Test]
    procedure FilledPart_Store_First()
    var P: TestPage "NB Filled Host";
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.Store.DrillDown(); P.First(); P.Close(); Done('ran');
    end;

    [Test]
    procedure FilledPart_ReadAgain_First()
    var P: TestPage "NB Filled Host";
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.Status.DrillDown(); P.Lines.No.Value(); P.First(); P.Close(); Done('ran');
    end;

    [Test]
    procedure FilledPart_Assign_Last()
    var P: TestPage "NB Filled Host";
    begin
        W.Rows('ASSIGN'); P.OpenView(); P.Next(); P.Next(); P.Status.DrillDown(); P.Last(); P.Close(); Done('ran');
    end;
}
