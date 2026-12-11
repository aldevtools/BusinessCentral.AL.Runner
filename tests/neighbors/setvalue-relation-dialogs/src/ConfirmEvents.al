// OpenNew of a ConfirmationDialog without a source table: its event log, a field read, an action and the close, as the cells of
// corpus PR 2041 ("LT PNS Events" NoSourceConfirmDialog_OpenNew_EventLog and _OpenView_EventLog, copied here with the objects
// renamed). Main refuses the OpenNew; the head serves what BC 27.5, 28.5 and 29.0 gave.
codeunit 50210 "NB SVD Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        ModeText: Text;
        FailAt: Text;

    procedure Reset()
    begin
        Clear(Lines);
    end;

    procedure Add(Line: Text)
    begin
        Lines.Add(Line);
    end;

    procedure Dump(): Text
    var
        Line: Text;
        Result: Text;
    begin
        foreach Line in Lines do
            Result += Line + ';';
        exit(Result);
    end;

    procedure SetMode(NewMode: Text)
    begin
        ModeText := NewMode;
    end;

    procedure Mode(): Text
    begin
        exit(ModeText);
    end;

    procedure SetFailAt(Where: Text)
    begin
        FailAt := Where;
    end;

    procedure MaybeFail(Where: Text)
    begin
        if FailAt = Where then
            Error('PNS boom at %1', Where);
    end;

    procedure ClearAll()
    begin
        Clear(Lines);
        ModeText := '';
        FailAt := '';
    end;
}

page 50211 "NB SVD Confirm Log"
{
    PageType = ConfirmationDialog;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(TxtF; Txt)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Log.Add('ConfirmDialog.field.OnValidate');
                end;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(UpdateTrue) { ApplicationArea = All; trigger OnAction() begin Log.Add('ConfirmDialog.action.UpdateTrue'); CurrPage.Update(true); Log.Add('ConfirmDialog.action.UpdateTrue done'); end; }
            action(UpdateFalse) { ApplicationArea = All; trigger OnAction() begin Log.Add('ConfirmDialog.action.UpdateFalse'); CurrPage.Update(false); Log.Add('ConfirmDialog.action.UpdateFalse done'); end; }
            action(CloseSelf) { ApplicationArea = All; trigger OnAction() begin Log.Add('ConfirmDialog.action.CloseSelf'); CurrPage.Close(); Log.Add('ConfirmDialog.action.CloseSelf done'); end; }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('ConfirmDialog.page.OnOpenPage');
    end;

    trigger OnClosePage()
    begin
        Log.Add('ConfirmDialog.page.OnClosePage');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('ConfirmDialog.page.OnQueryClosePage');
        exit(true);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('ConfirmDialog.page.OnAfterGetCurrRecord');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('ConfirmDialog.page.OnAfterGetRecord');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('ConfirmDialog.page.OnNewRecord');
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('ConfirmDialog.page.OnInsertRecord');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('ConfirmDialog.page.OnModifyRecord');
        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    begin
        Log.Add('ConfirmDialog.page.OnDeleteRecord');
        exit(true);
    end;

    var
        Txt: Text;
        Log: Codeunit "NB SVD Log";
}

codeunit 50212 "NB SVD Confirm Log Subs"
{
    [EventSubscriber(ObjectType::Page, Page::"NB SVD Confirm Log", 'OnOpenPageEvent', '', false, false)]
    local procedure OnOpenPageEvent()
    begin
        Log.Add('ConfirmDialog.OnOpenPageEvent');
        Log.MaybeFail('ConfirmDialog.OnOpenPageEvent');
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB SVD Confirm Log", 'OnClosePageEvent', '', false, false)]
    local procedure OnClosePageEvent()
    begin
        Log.Add('ConfirmDialog.OnClosePageEvent');
        Log.MaybeFail('ConfirmDialog.OnClosePageEvent');
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB SVD Confirm Log", 'OnQueryClosePageEvent', '', false, false)]
    local procedure OnQueryClosePageEvent()
    begin
        Log.Add('ConfirmDialog.OnQueryClosePageEvent');
        Log.MaybeFail('ConfirmDialog.OnQueryClosePageEvent');
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB SVD Confirm Log", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure OnAfterGetRecordEvent()
    begin
        Log.Add('ConfirmDialog.OnAfterGetRecordEvent');
        Log.MaybeFail('ConfirmDialog.OnAfterGetRecordEvent');
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB SVD Confirm Log", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure OnAfterGetCurrRecordEvent()
    begin
        Log.Add('ConfirmDialog.OnAfterGetCurrRecordEvent');
        Log.MaybeFail('ConfirmDialog.OnAfterGetCurrRecordEvent');
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB SVD Confirm Log", 'OnNewRecordEvent', '', false, false)]
    local procedure OnNewRecordEvent()
    begin
        Log.Add('ConfirmDialog.OnNewRecordEvent');
        Log.MaybeFail('ConfirmDialog.OnNewRecordEvent');
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB SVD Confirm Log", 'OnInsertRecordEvent', '', false, false)]
    local procedure OnInsertRecordEvent()
    begin
        Log.Add('ConfirmDialog.OnInsertRecordEvent');
        Log.MaybeFail('ConfirmDialog.OnInsertRecordEvent');
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB SVD Confirm Log", 'OnModifyRecordEvent', '', false, false)]
    local procedure OnModifyRecordEvent()
    begin
        Log.Add('ConfirmDialog.OnModifyRecordEvent');
        Log.MaybeFail('ConfirmDialog.OnModifyRecordEvent');
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB SVD Confirm Log", 'OnDeleteRecordEvent', '', false, false)]
    local procedure OnDeleteRecordEvent()
    begin
        Log.Add('ConfirmDialog.OnDeleteRecordEvent');
        Log.MaybeFail('ConfirmDialog.OnDeleteRecordEvent');
    end;

    var
        Log: Codeunit "NB SVD Log";
}

codeunit 50213 "NB SVD Confirm Events"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB SVD Log";

    [Test]
    procedure Confirm_OpenView_EventLog()
    var
        Observer: Codeunit "Probe Observer";
        Pg: TestPage "NB SVD Confirm Log";
        Opened: Boolean;
        Read: Boolean;
        Acted: Boolean;
        Closed: Boolean;
        Txt: Text;
    begin
        Log.ClearAll();
        Opened := TryOpenViewConfirmDialog(Pg);
        Observer.Observe('open ok', Format(Opened));
        if not Opened then
            Observer.ObserveError('open error');
        Observer.Observe('log after open', Log.Dump());
        if Opened then begin
            Log.Reset();
            Read := TryReadConfirmDialog(Pg, Txt);
            Observer.Observe('read ok', Format(Read));
            if not Read then
                Observer.ObserveError('read error')
            else
                Observer.Observe('read value', Txt);
            Observer.Observe('log after read', Log.Dump());
            Log.Reset();
            Acted := TryActUpdateTrueConfirmDialog(Pg);
            Observer.Observe('action ok', Format(Acted));
            if not Acted then
                Observer.ObserveError('action error');
            Observer.Observe('log after action', Log.Dump());
            Log.Reset();
            Closed := TryCloseConfirmDialog(Pg);
            Observer.Observe('close ok', Format(Closed));
            if not Closed then
                Observer.ObserveError('close error');
            Observer.Observe('log after close', Log.Dump());
        end;
        Observer.Expect('open ok', 'Yes');
        Observer.Expect('log after open', 'ConfirmDialog.page.OnOpenPage;ConfirmDialog.OnOpenPageEvent;ConfirmDialog.page.OnAfterGetCurrRecord;ConfirmDialog.OnAfterGetCurrRecordEvent;');
        Observer.Expect('read ok', 'Yes');
        Observer.Expect('read value', '');
        Observer.Expect('log after read', '');
        Observer.Expect('action ok', 'No');
        Observer.Expect('action error|text', 'The action with ID = n is not found on the page.');
        Observer.Expect('action error|code', 'TestActionNotFound');
        Observer.Expect('log after action', '');
        Observer.Expect('close ok', 'Yes');
        Observer.Expect('log after close', 'ConfirmDialog.page.OnQueryClosePage;ConfirmDialog.OnQueryClosePageEvent;ConfirmDialog.page.OnClosePage;ConfirmDialog.OnClosePageEvent;');
        Observer.Verify();
    end;

    [Test]
    procedure Confirm_OpenNew_EventLog()
    var
        Observer: Codeunit "Probe Observer";
        Pg: TestPage "NB SVD Confirm Log";
        Opened: Boolean;
        Read: Boolean;
        Acted: Boolean;
        Closed: Boolean;
        Txt: Text;
    begin
        Log.ClearAll();
        Opened := TryOpenNewConfirmDialog(Pg);
        Observer.Observe('open ok', Format(Opened));
        if not Opened then
            Observer.ObserveError('open error');
        Observer.Observe('log after open', Log.Dump());
        if Opened then begin
            Log.Reset();
            Read := TryReadConfirmDialog(Pg, Txt);
            Observer.Observe('read ok', Format(Read));
            if not Read then
                Observer.ObserveError('read error')
            else
                Observer.Observe('read value', Txt);
            Observer.Observe('log after read', Log.Dump());
            Log.Reset();
            Acted := TryActUpdateTrueConfirmDialog(Pg);
            Observer.Observe('action ok', Format(Acted));
            if not Acted then
                Observer.ObserveError('action error');
            Observer.Observe('log after action', Log.Dump());
            Log.Reset();
            Closed := TryCloseConfirmDialog(Pg);
            Observer.Observe('close ok', Format(Closed));
            if not Closed then
                Observer.ObserveError('close error');
            Observer.Observe('log after close', Log.Dump());
        end;
        Observer.Expect('open ok', 'Yes');
        Observer.Expect('log after open', 'ConfirmDialog.page.OnOpenPage;ConfirmDialog.OnOpenPageEvent;ConfirmDialog.page.OnAfterGetCurrRecord;ConfirmDialog.OnAfterGetCurrRecordEvent;');
        Observer.Expect('read ok', 'Yes');
        Observer.Expect('read value', '');
        Observer.Expect('log after read', '');
        Observer.Expect('action ok', 'No');
        Observer.Expect('action error|text', 'The action with ID = n is not found on the page.');
        Observer.Expect('action error|code', 'TestActionNotFound');
        Observer.Expect('log after action', '');
        Observer.Expect('close ok', 'Yes');
        Observer.Expect('log after close', 'ConfirmDialog.page.OnQueryClosePage;ConfirmDialog.OnQueryClosePageEvent;ConfirmDialog.page.OnClosePage;ConfirmDialog.OnClosePageEvent;');
        Observer.Verify();
    end;


    // The action of the page is not found on a dialog without a source table, as on OpenView (corpus PR 2041, the same cells);
    // a second action after the first and a field read after the failed action keep the page open.
    [Test]
    procedure Confirm_OpenNew_ActionInvoke()
    var
        Observer: Codeunit "Probe Observer";
        Pg: TestPage "NB SVD Confirm Log";
        Acted: Boolean;
        Read: Boolean;
        Txt: Text;
    begin
        Log.ClearAll();
        Pg.OpenNew();
        Log.Reset();
        Acted := TryActUpdateTrueConfirmDialog(Pg);
        Observer.Observe('action ok', Format(Acted));
        Observer.ObserveError('action error');
        Read := TryReadConfirmDialog(Pg, Txt);
        Observer.Observe('read after action ok', Format(Read));
        Observer.Observe('log', Log.Dump());
        Pg.Close();
        Observer.Expect('action ok', 'No');
        Observer.Expect('action error|text', 'The action with ID = n is not found on the page.');
        Observer.Expect('action error|code', 'TestActionNotFound');
        Observer.Expect('read after action ok', 'Yes');
        Observer.Expect('log', '');
        Observer.Verify();
    end;

    // The other ways to open the page keep main's answer (refused: a subscriber of a platform page event on this page type).
    [Test]
    procedure Confirm_OpenEdit_EventLog()
    var
        Pg: TestPage "NB SVD Confirm Log";
    begin
        Log.ClearAll();
        Pg.OpenEdit();
        if Log.Dump() <> 'ConfirmDialog.page.OnOpenPage;ConfirmDialog.OnOpenPageEvent;ConfirmDialog.page.OnAfterGetRecord;ConfirmDialog.page.OnAfterGetCurrRecord;ConfirmDialog.OnAfterGetCurrRecordEvent;' then
            Error('log [%1]', Log.Dump());
        Pg.Close();
    end;

    [Test]
    [HandlerFunctions('HandleConfirmLog')]
    procedure Confirm_RunModal_EventLog()
    var
        Dlg: Page "NB SVD Confirm Log";
    begin
        Log.ClearAll();
        Dlg.RunModal();
        if Log.Dump() <> 'ConfirmDialog.page.OnOpenPage;ConfirmDialog.OnOpenPageEvent;ConfirmDialog.page.OnAfterGetCurrRecord;ConfirmDialog.OnAfterGetCurrRecordEvent;handler;' then
            Error('log [%1]', Log.Dump());
    end;

    [ModalPageHandler]
    procedure HandleConfirmLog(var P: TestPage "NB SVD Confirm Log")
    begin
        Log.Add('handler');
        P.Yes().Invoke();
    end;

    [TryFunction]
    local procedure TryOpenViewConfirmDialog(var P: TestPage "NB SVD Confirm Log")
    begin
        P.OpenView();
    end;

    [TryFunction]
    local procedure TryOpenNewConfirmDialog(var P: TestPage "NB SVD Confirm Log")
    begin
        P.OpenNew();
    end;

    [TryFunction]
    local procedure TryReadConfirmDialog(var P: TestPage "NB SVD Confirm Log"; var Result: Text)
    begin
        Result := P.TxtF.Value;
    end;

    [TryFunction]
    local procedure TryActUpdateTrueConfirmDialog(var P: TestPage "NB SVD Confirm Log")
    begin
        P.UpdateTrue.Invoke();
    end;

    [TryFunction]
    local procedure TryCloseConfirmDialog(var P: TestPage "NB SVD Confirm Log")
    begin
        P.Close();
    end;
}
