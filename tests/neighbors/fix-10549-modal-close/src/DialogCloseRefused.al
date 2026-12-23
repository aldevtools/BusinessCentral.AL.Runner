// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/triggers-auto/page/devenv-onqueryclosepage-page-trigger
// Scope: in-scope
// Fixtures used: Probe Observer (69160)
//
// Probe: written against BC 27.5, 28.5 and 29.0. A [PageHandler] or [ModalPageHandler] returns while the page's OnQueryClosePage
// refuses the close (returns false), and the neighbors: OnQueryClosePage returning true, the handler calling OK, Cancel or Close
// itself, Run and RunModal, a StandardDialog and a Card page, and a second Run after the handler returned.
// Each test records the event order of the page (open, OnQueryClosePage with its CloseAction, OnClosePage), what the Run or
// RunModal call raised, the RunModal result, and that the test body continued. The asserted values are what BC produced.
// What BC did, the same on 27.5, 28.5 and 29.0:
// - The handler returns while OnQueryClosePage returns false: the page stays open. OnQueryClosePage ran once with
//   CloseAction Cancel, OnClosePage did not run, Run and RunModal returned without an error, the test went on, and RunModal
//   returned None. With OnQueryClosePage returning true the same handler leads to Cancel and OnClosePage (RunModal: Cancel).
// - A Card page reports CloseAction OK for the close after the handler returned, a StandardDialog reports Cancel.
// - Not repeated here: a Card page, RunModal, close refused, handler does nothing. "LT Modal Close Veto" (70867, LTQCVMProbe.Codeunit.al, Modal_HandlerDoesNothing_VetoAlways)
//   pins it, with the last error text of the refused close.
// - The handler calls OK: OnQueryClosePage runs with OK (refused), then once more with Cancel after the handler returned.
//   The handler calls Cancel: the refused close runs twice, both with Cancel. Nothing closes the page.
// - The handler calls Close: Run goes on without error; RunModal raises that it could not close a page that is already closed.
// - The variable that takes the RunModal result is set to LookupOK, a value no cell expects, before every RunModal call, so a value read after the call
//   is the value of that call and not a default or the value of the test before. A RunModal that returns after a refused close gives None. A RunModal
//   that raises "already closed" (handler calls Close) never assigns it: it still reads LookupOK, with the close refused and with it allowed.
// - A second Run on the same page variable opens a second page; a second RunModal raises InvalidFormHandle.
// Filed from al-runner issue 10549.
// BC versions: 27, 28, 29
// local object: the pages, their triggers and the log are the thing under test (standing rule 2).

codeunit 64656 "CRD Log"
{
    SingleInstance = true;

    var
        Trace: Text;

    procedure Reset()
    begin
        Trace := '';
    end;

    procedure Add(EventText: Text)
    begin
        if Trace <> '' then
            Trace += ',';
        Trace += EventText;
    end;

    procedure Get(): Text
    begin
        exit(Trace);
    end;
}

page 64656 "CRD Dialog"
{
    PageType = StandardDialog;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Details; Details)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(CloseAllowed);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    procedure SetCloseAllowed(NewCloseAllowed: Boolean)
    begin
        CloseAllowed := NewCloseAllowed;
    end;

    procedure SetDetails(NewDetails: Text)
    begin
        Details := NewDetails;
    end;

    var
        Log: Codeunit "CRD Log";
        CloseAllowed: Boolean;
        Details: Text;
}

page 64657 "CRD Card"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Details; Details)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(CloseAllowed);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    procedure SetCloseAllowed(NewCloseAllowed: Boolean)
    begin
        CloseAllowed := NewCloseAllowed;
    end;

    procedure SetDetails(NewDetails: Text)
    begin
        Details := NewDetails;
    end;

    var
        Log: Codeunit "CRD Log";
        CloseAllowed: Boolean;
        Details: Text;
}

codeunit 64700 "CRD Close Tests 64700"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('HNone')]
    procedure Dialog_Run_CloseVetoed_HandlerNone()
    var
        Dialog: Page "CRD Dialog";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(false);
        if not TryRun(Dialog) then
            Observer.ObserveError('run')
        else
            Observer.Observe('run', 'no error');
        Observer.Observe('events', Log.Get());
        Observer.Observe('next', 'reached');
        Observer.Expect('HNone:details', 'hello');
        Observer.Expect('HNone:end', 'returning');
        Observer.Expect('run', 'no error');
        Observer.Expect('events', 'open,handler,qc:Cancel');
        Observer.Expect('next', 'reached');
        Observer.Verify();
    end;

    [PageHandler]
    procedure HNone(var Dialog: TestPage "CRD Dialog")
    begin
        Log.Add('handler');
        Observer.Observe('HNone:details', Dialog.Details.Value());
        Observer.Observe('HNone:end', 'returning');
    end;

    [TryFunction]
    local procedure TryRun(var Dialog: Page "CRD Dialog")
    begin
        Dialog.Run();
    end;
}

codeunit 64701 "CRD Close Tests 64701"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('HOk')]
    procedure Dialog_Run_CloseVetoed_HandlerOk()
    var
        Dialog: Page "CRD Dialog";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(false);
        if not TryRun(Dialog) then
            Observer.ObserveError('run')
        else
            Observer.Observe('run', 'no error');
        Observer.Observe('events', Log.Get());
        Observer.Observe('next', 'reached');
        Observer.Expect('HOk:details', 'hello');
        Observer.Expect('HOk:end', 'returning');
        Observer.Expect('run', 'no error');
        Observer.Expect('events', 'open,handler,qc:OK,qc:Cancel');
        Observer.Expect('next', 'reached');
        Observer.Verify();
    end;

    [PageHandler]
    procedure HOk(var Dialog: TestPage "CRD Dialog")
    begin
        Log.Add('handler');
        Observer.Observe('HOk:details', Dialog.Details.Value());
        if not TryOk(Dialog) then
            Observer.ObserveError('handler:ok');
        Observer.Observe('HOk:end', 'returning');
    end;

    [TryFunction]
    local procedure TryRun(var Dialog: Page "CRD Dialog")
    begin
        Dialog.Run();
    end;

    [TryFunction]
    local procedure TryOk(var Dialog: TestPage "CRD Dialog")
    begin
        Dialog.OK().Invoke();
    end;
}

codeunit 64702 "CRD Close Tests 64702"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('HCancel')]
    procedure Dialog_Run_CloseVetoed_HandlerCancel()
    var
        Dialog: Page "CRD Dialog";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(false);
        if not TryRun(Dialog) then
            Observer.ObserveError('run')
        else
            Observer.Observe('run', 'no error');
        Observer.Observe('events', Log.Get());
        Observer.Observe('next', 'reached');
        Observer.Expect('HCancel:details', 'hello');
        Observer.Expect('HCancel:end', 'returning');
        Observer.Expect('run', 'no error');
        Observer.Expect('events', 'open,handler,qc:Cancel,qc:Cancel');
        Observer.Expect('next', 'reached');
        Observer.Verify();
    end;

    [PageHandler]
    procedure HCancel(var Dialog: TestPage "CRD Dialog")
    begin
        Log.Add('handler');
        Observer.Observe('HCancel:details', Dialog.Details.Value());
        if not TryCancel(Dialog) then
            Observer.ObserveError('handler:cancel');
        Observer.Observe('HCancel:end', 'returning');
    end;

    [TryFunction]
    local procedure TryRun(var Dialog: Page "CRD Dialog")
    begin
        Dialog.Run();
    end;

    [TryFunction]
    local procedure TryCancel(var Dialog: TestPage "CRD Dialog")
    begin
        Dialog.Cancel().Invoke();
    end;
}

codeunit 64703 "CRD Close Tests 64703"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('HClose')]
    procedure Dialog_Run_CloseVetoed_HandlerClose()
    var
        Dialog: Page "CRD Dialog";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(false);
        if not TryRun(Dialog) then
            Observer.ObserveError('run')
        else
            Observer.Observe('run', 'no error');
        Observer.Observe('events', Log.Get());
        Observer.Observe('next', 'reached');
        Observer.Expect('HClose:details', 'hello');
        Observer.Expect('HClose:end', 'returning');
        Observer.Expect('run', 'no error');
        Observer.Expect('events', 'open,handler,qc:Cancel');
        Observer.Expect('next', 'reached');
        Observer.Verify();
    end;

    [PageHandler]
    procedure HClose(var Dialog: TestPage "CRD Dialog")
    begin
        Log.Add('handler');
        Observer.Observe('HClose:details', Dialog.Details.Value());
        if not TryClose(Dialog) then
            Observer.ObserveError('handler:close');
        Observer.Observe('HClose:end', 'returning');
    end;

    [TryFunction]
    local procedure TryRun(var Dialog: Page "CRD Dialog")
    begin
        Dialog.Run();
    end;

    [TryFunction]
    local procedure TryClose(var Dialog: TestPage "CRD Dialog")
    begin
        Dialog.Close();
    end;
}

codeunit 64704 "CRD Close Tests 64704"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('HNone')]
    procedure Dialog_Run_CloseAllowed_HandlerNone()
    var
        Dialog: Page "CRD Dialog";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(true);
        if not TryRun(Dialog) then
            Observer.ObserveError('run')
        else
            Observer.Observe('run', 'no error');
        Observer.Observe('events', Log.Get());
        Observer.Observe('next', 'reached');
        Observer.Expect('HNone:details', 'hello');
        Observer.Expect('HNone:end', 'returning');
        Observer.Expect('run', 'no error');
        Observer.Expect('events', 'open,handler,qc:Cancel,close');
        Observer.Expect('next', 'reached');
        Observer.Verify();
    end;

    [PageHandler]
    procedure HNone(var Dialog: TestPage "CRD Dialog")
    begin
        Log.Add('handler');
        Observer.Observe('HNone:details', Dialog.Details.Value());
        Observer.Observe('HNone:end', 'returning');
    end;

    [TryFunction]
    local procedure TryRun(var Dialog: Page "CRD Dialog")
    begin
        Dialog.Run();
    end;
}

codeunit 64705 "CRD Close Tests 64705"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('HOk')]
    procedure Dialog_Run_CloseAllowed_HandlerOk()
    var
        Dialog: Page "CRD Dialog";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(true);
        if not TryRun(Dialog) then
            Observer.ObserveError('run')
        else
            Observer.Observe('run', 'no error');
        Observer.Observe('events', Log.Get());
        Observer.Observe('next', 'reached');
        Observer.Expect('HOk:details', 'hello');
        Observer.Expect('HOk:end', 'returning');
        Observer.Expect('run', 'no error');
        Observer.Expect('events', 'open,handler,qc:OK,close');
        Observer.Expect('next', 'reached');
        Observer.Verify();
    end;

    [PageHandler]
    procedure HOk(var Dialog: TestPage "CRD Dialog")
    begin
        Log.Add('handler');
        Observer.Observe('HOk:details', Dialog.Details.Value());
        if not TryOk(Dialog) then
            Observer.ObserveError('handler:ok');
        Observer.Observe('HOk:end', 'returning');
    end;

    [TryFunction]
    local procedure TryRun(var Dialog: Page "CRD Dialog")
    begin
        Dialog.Run();
    end;

    [TryFunction]
    local procedure TryOk(var Dialog: TestPage "CRD Dialog")
    begin
        Dialog.OK().Invoke();
    end;
}

codeunit 64706 "CRD Close Tests 64706"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('HCancel')]
    procedure Dialog_Run_CloseAllowed_HandlerCancel()
    var
        Dialog: Page "CRD Dialog";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(true);
        if not TryRun(Dialog) then
            Observer.ObserveError('run')
        else
            Observer.Observe('run', 'no error');
        Observer.Observe('events', Log.Get());
        Observer.Observe('next', 'reached');
        Observer.Expect('HCancel:details', 'hello');
        Observer.Expect('HCancel:end', 'returning');
        Observer.Expect('run', 'no error');
        Observer.Expect('events', 'open,handler,qc:Cancel,close');
        Observer.Expect('next', 'reached');
        Observer.Verify();
    end;

    [PageHandler]
    procedure HCancel(var Dialog: TestPage "CRD Dialog")
    begin
        Log.Add('handler');
        Observer.Observe('HCancel:details', Dialog.Details.Value());
        if not TryCancel(Dialog) then
            Observer.ObserveError('handler:cancel');
        Observer.Observe('HCancel:end', 'returning');
    end;

    [TryFunction]
    local procedure TryRun(var Dialog: Page "CRD Dialog")
    begin
        Dialog.Run();
    end;

    [TryFunction]
    local procedure TryCancel(var Dialog: TestPage "CRD Dialog")
    begin
        Dialog.Cancel().Invoke();
    end;
}

codeunit 64707 "CRD Close Tests 64707"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('HClose')]
    procedure Dialog_Run_CloseAllowed_HandlerClose()
    var
        Dialog: Page "CRD Dialog";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(true);
        if not TryRun(Dialog) then
            Observer.ObserveError('run')
        else
            Observer.Observe('run', 'no error');
        Observer.Observe('events', Log.Get());
        Observer.Observe('next', 'reached');
        Observer.Expect('HClose:details', 'hello');
        Observer.Expect('HClose:end', 'returning');
        Observer.Expect('run', 'no error');
        Observer.Expect('events', 'open,handler,qc:Cancel,close');
        Observer.Expect('next', 'reached');
        Observer.Verify();
    end;

    [PageHandler]
    procedure HClose(var Dialog: TestPage "CRD Dialog")
    begin
        Log.Add('handler');
        Observer.Observe('HClose:details', Dialog.Details.Value());
        if not TryClose(Dialog) then
            Observer.ObserveError('handler:close');
        Observer.Observe('HClose:end', 'returning');
    end;

    [TryFunction]
    local procedure TryRun(var Dialog: Page "CRD Dialog")
    begin
        Dialog.Run();
    end;

    [TryFunction]
    local procedure TryClose(var Dialog: TestPage "CRD Dialog")
    begin
        Dialog.Close();
    end;
}

codeunit 64708 "CRD Close Tests 64708"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('MNone')]
    procedure Dialog_RunModal_CloseVetoed_HandlerNone()
    var
        Dialog: Page "CRD Dialog";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(false);
        ModalResult := Action::LookupOK;
        if not TryRunModal(Dialog) then
            Observer.ObserveError('run')
        else
            Observer.Observe('run', 'no error');
        Observer.Observe('modalresult', Format(ModalResult));
        Observer.Observe('events', Log.Get());
        Observer.Observe('next', 'reached');
        Observer.Expect('MNone:details', 'hello');
        Observer.Expect('MNone:end', 'returning');
        Observer.Expect('run', 'no error');
        Observer.Expect('modalresult', 'None');
        Observer.Expect('events', 'open,handler,qc:Cancel');
        Observer.Expect('next', 'reached');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure MNone(var Dialog: TestPage "CRD Dialog")
    begin
        Log.Add('handler');
        Observer.Observe('MNone:details', Dialog.Details.Value());
        Observer.Observe('MNone:end', 'returning');
    end;

    [TryFunction]
    local procedure TryRunModal(var Dialog: Page "CRD Dialog")
    begin
        ModalResult := Action::LookupOK;
        ModalResult := Dialog.RunModal();
    end;
}

codeunit 64709 "CRD Close Tests 64709"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('MOk')]
    procedure Dialog_RunModal_CloseVetoed_HandlerOk()
    var
        Dialog: Page "CRD Dialog";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(false);
        ModalResult := Action::LookupOK;
        if not TryRunModal(Dialog) then
            Observer.ObserveError('run')
        else
            Observer.Observe('run', 'no error');
        Observer.Observe('modalresult', Format(ModalResult));
        Observer.Observe('events', Log.Get());
        Observer.Observe('next', 'reached');
        Observer.Expect('MOk:details', 'hello');
        Observer.Expect('MOk:end', 'returning');
        Observer.Expect('run', 'no error');
        Observer.Expect('modalresult', 'None');
        Observer.Expect('events', 'open,handler,qc:OK,qc:Cancel');
        Observer.Expect('next', 'reached');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure MOk(var Dialog: TestPage "CRD Dialog")
    begin
        Log.Add('handler');
        Observer.Observe('MOk:details', Dialog.Details.Value());
        if not TryOk(Dialog) then
            Observer.ObserveError('handler:ok');
        Observer.Observe('MOk:end', 'returning');
    end;

    [TryFunction]
    local procedure TryRunModal(var Dialog: Page "CRD Dialog")
    begin
        ModalResult := Action::LookupOK;
        ModalResult := Dialog.RunModal();
    end;

    [TryFunction]
    local procedure TryOk(var Dialog: TestPage "CRD Dialog")
    begin
        Dialog.OK().Invoke();
    end;
}

codeunit 64710 "CRD Close Tests 64710"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('MCancel')]
    procedure Dialog_RunModal_CloseVetoed_HandlerCancel()
    var
        Dialog: Page "CRD Dialog";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(false);
        ModalResult := Action::LookupOK;
        if not TryRunModal(Dialog) then
            Observer.ObserveError('run')
        else
            Observer.Observe('run', 'no error');
        Observer.Observe('modalresult', Format(ModalResult));
        Observer.Observe('events', Log.Get());
        Observer.Observe('next', 'reached');
        Observer.Expect('MCancel:details', 'hello');
        Observer.Expect('MCancel:end', 'returning');
        Observer.Expect('run', 'no error');
        Observer.Expect('modalresult', 'None');
        Observer.Expect('events', 'open,handler,qc:Cancel,qc:Cancel');
        Observer.Expect('next', 'reached');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure MCancel(var Dialog: TestPage "CRD Dialog")
    begin
        Log.Add('handler');
        Observer.Observe('MCancel:details', Dialog.Details.Value());
        if not TryCancel(Dialog) then
            Observer.ObserveError('handler:cancel');
        Observer.Observe('MCancel:end', 'returning');
    end;

    [TryFunction]
    local procedure TryRunModal(var Dialog: Page "CRD Dialog")
    begin
        ModalResult := Action::LookupOK;
        ModalResult := Dialog.RunModal();
    end;

    [TryFunction]
    local procedure TryCancel(var Dialog: TestPage "CRD Dialog")
    begin
        Dialog.Cancel().Invoke();
    end;
}

codeunit 64711 "CRD Close Tests 64711"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('MClose')]
    procedure Dialog_RunModal_CloseVetoed_HandlerClose()
    var
        Dialog: Page "CRD Dialog";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(false);
        ModalResult := Action::LookupOK;
        if not TryRunModal(Dialog) then
            Observer.ObserveError('run')
        else
            Observer.Observe('run', 'no error');
        Observer.Observe('modalresult', Format(ModalResult));
        Observer.Observe('events', Log.Get());
        Observer.Observe('next', 'reached');
        Observer.Expect('MClose:details', 'hello');
        Observer.Expect('MClose:end', 'returning');
        Observer.Expect('run|text', 'The RunModal procedure could not close the page 64656 as it has already been closed.');
        Observer.Expect('run|code', 'TestCodeUnit');
        Observer.Expect('modalresult', 'LookupOK');
        Observer.Expect('events', 'open,handler,qc:Cancel');
        Observer.Expect('next', 'reached');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure MClose(var Dialog: TestPage "CRD Dialog")
    begin
        Log.Add('handler');
        Observer.Observe('MClose:details', Dialog.Details.Value());
        if not TryClose(Dialog) then
            Observer.ObserveError('handler:close');
        Observer.Observe('MClose:end', 'returning');
    end;

    [TryFunction]
    local procedure TryRunModal(var Dialog: Page "CRD Dialog")
    begin
        ModalResult := Action::LookupOK;
        ModalResult := Dialog.RunModal();
    end;

    [TryFunction]
    local procedure TryClose(var Dialog: TestPage "CRD Dialog")
    begin
        Dialog.Close();
    end;
}

codeunit 64712 "CRD Close Tests 64712"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('MNone')]
    procedure Dialog_RunModal_CloseAllowed_HandlerNone()
    var
        Dialog: Page "CRD Dialog";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(true);
        ModalResult := Action::LookupOK;
        if not TryRunModal(Dialog) then
            Observer.ObserveError('run')
        else
            Observer.Observe('run', 'no error');
        Observer.Observe('modalresult', Format(ModalResult));
        Observer.Observe('events', Log.Get());
        Observer.Observe('next', 'reached');
        Observer.Expect('MNone:details', 'hello');
        Observer.Expect('MNone:end', 'returning');
        Observer.Expect('run', 'no error');
        Observer.Expect('modalresult', 'Cancel');
        Observer.Expect('events', 'open,handler,qc:Cancel,close');
        Observer.Expect('next', 'reached');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure MNone(var Dialog: TestPage "CRD Dialog")
    begin
        Log.Add('handler');
        Observer.Observe('MNone:details', Dialog.Details.Value());
        Observer.Observe('MNone:end', 'returning');
    end;

    [TryFunction]
    local procedure TryRunModal(var Dialog: Page "CRD Dialog")
    begin
        ModalResult := Action::LookupOK;
        ModalResult := Dialog.RunModal();
    end;
}

codeunit 64713 "CRD Close Tests 64713"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('MOk')]
    procedure Dialog_RunModal_CloseAllowed_HandlerOk()
    var
        Dialog: Page "CRD Dialog";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(true);
        ModalResult := Action::LookupOK;
        if not TryRunModal(Dialog) then
            Observer.ObserveError('run')
        else
            Observer.Observe('run', 'no error');
        Observer.Observe('modalresult', Format(ModalResult));
        Observer.Observe('events', Log.Get());
        Observer.Observe('next', 'reached');
        Observer.Expect('MOk:details', 'hello');
        Observer.Expect('MOk:end', 'returning');
        Observer.Expect('run', 'no error');
        Observer.Expect('modalresult', 'OK');
        Observer.Expect('events', 'open,handler,qc:OK,close');
        Observer.Expect('next', 'reached');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure MOk(var Dialog: TestPage "CRD Dialog")
    begin
        Log.Add('handler');
        Observer.Observe('MOk:details', Dialog.Details.Value());
        if not TryOk(Dialog) then
            Observer.ObserveError('handler:ok');
        Observer.Observe('MOk:end', 'returning');
    end;

    [TryFunction]
    local procedure TryRunModal(var Dialog: Page "CRD Dialog")
    begin
        ModalResult := Action::LookupOK;
        ModalResult := Dialog.RunModal();
    end;

    [TryFunction]
    local procedure TryOk(var Dialog: TestPage "CRD Dialog")
    begin
        Dialog.OK().Invoke();
    end;
}

codeunit 64714 "CRD Close Tests 64714"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('MCancel')]
    procedure Dialog_RunModal_CloseAllowed_HandlerCancel()
    var
        Dialog: Page "CRD Dialog";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(true);
        ModalResult := Action::LookupOK;
        if not TryRunModal(Dialog) then
            Observer.ObserveError('run')
        else
            Observer.Observe('run', 'no error');
        Observer.Observe('modalresult', Format(ModalResult));
        Observer.Observe('events', Log.Get());
        Observer.Observe('next', 'reached');
        Observer.Expect('MCancel:details', 'hello');
        Observer.Expect('MCancel:end', 'returning');
        Observer.Expect('run', 'no error');
        Observer.Expect('modalresult', 'Cancel');
        Observer.Expect('events', 'open,handler,qc:Cancel,close');
        Observer.Expect('next', 'reached');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure MCancel(var Dialog: TestPage "CRD Dialog")
    begin
        Log.Add('handler');
        Observer.Observe('MCancel:details', Dialog.Details.Value());
        if not TryCancel(Dialog) then
            Observer.ObserveError('handler:cancel');
        Observer.Observe('MCancel:end', 'returning');
    end;

    [TryFunction]
    local procedure TryRunModal(var Dialog: Page "CRD Dialog")
    begin
        ModalResult := Action::LookupOK;
        ModalResult := Dialog.RunModal();
    end;

    [TryFunction]
    local procedure TryCancel(var Dialog: TestPage "CRD Dialog")
    begin
        Dialog.Cancel().Invoke();
    end;
}

codeunit 64715 "CRD Close Tests 64715"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('MClose')]
    procedure Dialog_RunModal_CloseAllowed_HandlerClose()
    var
        Dialog: Page "CRD Dialog";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(true);
        ModalResult := Action::LookupOK;
        if not TryRunModal(Dialog) then
            Observer.ObserveError('run')
        else
            Observer.Observe('run', 'no error');
        Observer.Observe('modalresult', Format(ModalResult));
        Observer.Observe('events', Log.Get());
        Observer.Observe('next', 'reached');
        Observer.Expect('MClose:details', 'hello');
        Observer.Expect('MClose:end', 'returning');
        Observer.Expect('run|text', 'The RunModal procedure could not close the page 64656 as it has already been closed.');
        Observer.Expect('run|code', 'TestCodeUnit');
        Observer.Expect('modalresult', 'LookupOK');
        Observer.Expect('events', 'open,handler,qc:Cancel,close');
        Observer.Expect('next', 'reached');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure MClose(var Dialog: TestPage "CRD Dialog")
    begin
        Log.Add('handler');
        Observer.Observe('MClose:details', Dialog.Details.Value());
        if not TryClose(Dialog) then
            Observer.ObserveError('handler:close');
        Observer.Observe('MClose:end', 'returning');
    end;

    [TryFunction]
    local procedure TryRunModal(var Dialog: Page "CRD Dialog")
    begin
        ModalResult := Action::LookupOK;
        ModalResult := Dialog.RunModal();
    end;

    [TryFunction]
    local procedure TryClose(var Dialog: TestPage "CRD Dialog")
    begin
        Dialog.Close();
    end;
}

codeunit 64716 "CRD Close Tests 64716"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('HNone')]
    procedure Dialog_Run_CloseVetoed_HandlerNone_Plain()
    var
        Dialog: Page "CRD Dialog";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(false);
        Dialog.Run();
        Observer.Observe('run', 'returned');
        Observer.Observe('events', Log.Get());
        Observer.Observe('next', 'reached');
        Observer.Expect('HNone:details', 'hello');
        Observer.Expect('HNone:end', 'returning');
        Observer.Expect('run', 'returned');
        Observer.Expect('events', 'open,handler,qc:Cancel');
        Observer.Expect('next', 'reached');
        Observer.Verify();
    end;

    [PageHandler]
    procedure HNone(var Dialog: TestPage "CRD Dialog")
    begin
        Log.Add('handler');
        Observer.Observe('HNone:details', Dialog.Details.Value());
        Observer.Observe('HNone:end', 'returning');
    end;
}

codeunit 64717 "CRD Close Tests 64717"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('MNone')]
    procedure Dialog_RunModal_CloseVetoed_HandlerNone_Plain()
    var
        Dialog: Page "CRD Dialog";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(false);
        ModalResult := Action::LookupOK;
        ModalResult := Dialog.RunModal();
        Observer.Observe('run', 'returned');
        Observer.Observe('modalresult', Format(ModalResult));
        Observer.Observe('events', Log.Get());
        Observer.Observe('next', 'reached');
        Observer.Expect('MNone:details', 'hello');
        Observer.Expect('MNone:end', 'returning');
        Observer.Expect('run', 'returned');
        Observer.Expect('modalresult', 'None');
        Observer.Expect('events', 'open,handler,qc:Cancel');
        Observer.Expect('next', 'reached');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure MNone(var Dialog: TestPage "CRD Dialog")
    begin
        Log.Add('handler');
        Observer.Observe('MNone:details', Dialog.Details.Value());
        Observer.Observe('MNone:end', 'returning');
    end;
}

codeunit 64718 "CRD Close Tests 64718"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('HNoneC')]
    procedure Card_Run_CloseVetoed_HandlerNone()
    var
        Dialog: Page "CRD Card";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(false);
        if not TryRunCard(Dialog) then
            Observer.ObserveError('run')
        else
            Observer.Observe('run', 'no error');
        Observer.Observe('events', Log.Get());
        Observer.Observe('next', 'reached');
        Observer.Expect('HNoneC:details', 'hello');
        Observer.Expect('HNoneC:end', 'returning');
        Observer.Expect('run', 'no error');
        Observer.Expect('events', 'open,handler,qc:OK');
        Observer.Expect('next', 'reached');
        Observer.Verify();
    end;

    [PageHandler]
    procedure HNoneC(var Dialog: TestPage "CRD Card")
    begin
        Log.Add('handler');
        Observer.Observe('HNoneC:details', Dialog.Details.Value());
        Observer.Observe('HNoneC:end', 'returning');
    end;

    [TryFunction]
    local procedure TryRunCard(var Dialog: Page "CRD Card")
    begin
        Dialog.Run();
    end;
}

codeunit 64719 "CRD Close Tests 64719"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('HNoneC')]
    procedure Card_Run_CloseAllowed_HandlerNone()
    var
        Dialog: Page "CRD Card";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(true);
        if not TryRunCard(Dialog) then
            Observer.ObserveError('run')
        else
            Observer.Observe('run', 'no error');
        Observer.Observe('events', Log.Get());
        Observer.Observe('next', 'reached');
        Observer.Expect('HNoneC:details', 'hello');
        Observer.Expect('HNoneC:end', 'returning');
        Observer.Expect('run', 'no error');
        Observer.Expect('events', 'open,handler,qc:OK,close');
        Observer.Expect('next', 'reached');
        Observer.Verify();
    end;

    [PageHandler]
    procedure HNoneC(var Dialog: TestPage "CRD Card")
    begin
        Log.Add('handler');
        Observer.Observe('HNoneC:details', Dialog.Details.Value());
        Observer.Observe('HNoneC:end', 'returning');
    end;

    [TryFunction]
    local procedure TryRunCard(var Dialog: Page "CRD Card")
    begin
        Dialog.Run();
    end;
}

codeunit 64720 "CRD Close Tests 64720"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('MNoneC')]
    procedure Card_RunModal_CloseAllowed_HandlerNone()
    var
        Dialog: Page "CRD Card";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(true);
        ModalResult := Action::LookupOK;
        if not TryRunModalCard(Dialog) then
            Observer.ObserveError('run')
        else
            Observer.Observe('run', 'no error');
        Observer.Observe('modalresult', Format(ModalResult));
        Observer.Observe('events', Log.Get());
        Observer.Observe('next', 'reached');
        Observer.Expect('MNoneC:details', 'hello');
        Observer.Expect('MNoneC:end', 'returning');
        Observer.Expect('run', 'no error');
        Observer.Expect('modalresult', 'OK');
        Observer.Expect('events', 'open,handler,qc:OK,close');
        Observer.Expect('next', 'reached');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure MNoneC(var Dialog: TestPage "CRD Card")
    begin
        Log.Add('handler');
        Observer.Observe('MNoneC:details', Dialog.Details.Value());
        Observer.Observe('MNoneC:end', 'returning');
    end;

    [TryFunction]
    local procedure TryRunModalCard(var Dialog: Page "CRD Card")
    begin
        ModalResult := Action::LookupOK;
        ModalResult := Dialog.RunModal();
    end;
}

codeunit 64721 "CRD Close Tests 64721"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('HNone')]
    procedure Dialog_Run_Vetoed_SecondRunAfterHandlerReturned()
    var
        Dialog: Page "CRD Dialog";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(false);
        if not TryRun(Dialog) then
            Observer.ObserveError('run1');
        Observer.Observe('events1', Log.Get());
        if not TryRun(Dialog) then
            Observer.ObserveError('run2');
        Observer.Observe('events2', Log.Get());
        Observer.Expect('HNone:details', 'hello');
        Observer.Expect('HNone:end', 'returning');
        Observer.Expect('events1', 'open,handler,qc:Cancel');
        Observer.Expect('HNone:details', '');
        Observer.Expect('HNone:end', 'returning');
        Observer.Expect('events2', 'open,handler,qc:Cancel,open,handler,qc:Cancel');
        Observer.Verify();
    end;

    [PageHandler]
    procedure HNone(var Dialog: TestPage "CRD Dialog")
    begin
        Log.Add('handler');
        Observer.Observe('HNone:details', Dialog.Details.Value());
        Observer.Observe('HNone:end', 'returning');
    end;

    [TryFunction]
    local procedure TryRun(var Dialog: Page "CRD Dialog")
    begin
        Dialog.Run();
    end;
}

codeunit 64722 "CRD Close Tests 64722"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        ModalResult: Action;

    [Test]
    [HandlerFunctions('MNone')]
    procedure Dialog_RunModal_Vetoed_SecondRunAfterHandlerReturned()
    var
        Dialog: Page "CRD Dialog";
    begin
        Log.Reset();
        Dialog.SetDetails('hello');
        Dialog.SetCloseAllowed(false);
        ModalResult := Action::LookupOK;
        if not TryRunModal(Dialog) then
            Observer.ObserveError('run1');
        Observer.Observe('events1', Log.Get());
        ModalResult := Action::LookupOK;
        if not TryRunModal(Dialog) then
            Observer.ObserveError('run2');
        Observer.Observe('events2', Log.Get());
        Observer.Expect('MNone:details', 'hello');
        Observer.Expect('MNone:end', 'returning');
        Observer.Expect('events1', 'open,handler,qc:Cancel');
        Observer.Expect('run2|text', 'A page with the identical handle has previously been registered.');
        Observer.Expect('run2|code', 'InvalidFormHandle');
        Observer.Expect('events2', 'open,handler,qc:Cancel');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure MNone(var Dialog: TestPage "CRD Dialog")
    begin
        Log.Add('handler');
        Observer.Observe('MNone:details', Dialog.Details.Value());
        Observer.Observe('MNone:end', 'returning');
    end;

    [TryFunction]
    local procedure TryRunModal(var Dialog: Page "CRD Dialog")
    begin
        ModalResult := Action::LookupOK;
        ModalResult := Dialog.RunModal();
    end;
}
