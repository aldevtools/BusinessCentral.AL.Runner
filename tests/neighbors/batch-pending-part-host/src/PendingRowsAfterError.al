// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-testing-pages
// Scope: in-scope
// Fixtures used: the pages and tables of PendingRowsAtPartCall.al and PendingRowsToolPages.al
// local object: the test codeunit of this file; the host pages and their parts are under test.
// Probe: what do later calls answer after a part call met a trigger error that it did not raise, and when does the error
//   of a duplicate Insert inside OnModify or OnInsert reach the test?
// Result: asserted; the values of one observe run on 28.5.
//   M_*: later calls on the host page and on the parts. D_*: a duplicate Insert. C_*: held edits and TestPage.Close().
// BC versions: 27-29

codeunit 62535 "PPH Later Call Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "PPH Log";
        Seen: Text;

    [Test]
    procedure M_HostControlReads()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Caption()) + '|';
        Seen += Format(P.NameCtl.Visible()) + '|';
        Seen += Format(P.NameCtl.Editable()) + '|';
        Seen += Format(P.NameCtl.Enabled()) + '|';
        Seen += Format(P.NameCtl.ShowMandatory()) + '|';
        Seen += Format(P.NameCtl.HideValue()) + '|';
        Seen += Format(P.QtyCtl.AsInteger()) + '|';
        P.QtyCtl.AssertEquals(0);
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]Name|Yes|Yes|Yes|No|No|0|FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostErrorCounts()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.ValidationErrorCount()) + '|';
        Seen += Format(P.ValidationErrorCount()) + '|';
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]0|1|FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostGetValidationError()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.GetValidationError()) + '|';
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]PPH modify failed|FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostPageReads()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.Caption()) + '|';
        Seen += Format(P.Editable()) + '|';
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]PPH Tools Card - H1|Yes|FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostGoToRecord()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.GoToRecord(HostOf('H2'))) + '|';
        Snap('go');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]No| go=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostGoToRecordSame()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.GoToRecord(HostOf('H1'))) + '|';
        Snap('go');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]Yes| go=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostGoToRecord_Qty_Others()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.GoToRecord(HostOf('H2'))) + '|';
        Snap('go');
        P.QtyCtl.SetValue(5);
        Snap('typed2');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]No| go=[] typed2=[]o1| call2=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostGoToKey()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.GoToKey('H2')) + '|';
        Snap('go');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]No| go=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostFindFirstField()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.FindFirstField(NameCtl, 'S2')) + '|';
        Snap('go');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]No| go=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostFindNextField()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.FindNextField(NameCtl, 'S2')) + '|';
        Snap('go');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]No| go=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostFindPreviousField()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.FindPreviousField(NameCtl, 'S2')) + '|';
        Snap('go');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]No| go=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostSetFilter()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Filter.SetFilter("No.", 'H2');
        Snap('go');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] go=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostFilterReads()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.Filter.GetFilter("No.")) + '|';
        Seen += Format(P.Filter.CurrentKey()) + '|';
        Seen += Format(P.Filter.Ascending()) + '|';
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]|No.|Yes|FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostSetCurrentKey()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Filter.SetCurrentKey("No.");
        Snap('go');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] go=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostActionReads()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.DoIt.Visible()) + '|';
        Seen += Format(P.DoIt.Enabled()) + '|';
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]Yes|Yes|FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostAction()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.DoIt.Invoke();
        Snap('act');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] act=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostActionSaveRecord()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.SaveIt.Invoke();
        Snap('act');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] act=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostActionUpdateSave()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.UpdIt.Invoke();
        Snap('act');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] act=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostActionUpdateNoSave()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.RefIt.Invoke();
        Snap('act');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] act=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostActionModify()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.ModIt.Invoke();
        Snap('act');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] act=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostDrillDown()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.TrgCtl.DrillDown();
        Snap('act');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] act=[Drill:FAIL;]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostLookup()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.TrgCtl.Lookup();
        Snap('act');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] act=[Lookup:FAIL;]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostAssistEdit()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.TrgCtl.AssistEdit();
        Snap('act');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] act=[Assist:FAIL;]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostActivate()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.QtyCtl.Activate();
        Snap('act');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] act=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostView()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.View().Invoke();
        Snap('act');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] act=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    [HandlerFunctions('H_M_ModalOK')]
    procedure M_ModalOK()
    var
        Host: Record "PPH Host";
    begin
        Setup();
        Host.FindFirst();
        Page.RunModal(Page::"PPH Tools Card", Host);
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] ok=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    [HandlerFunctions('H_M_ModalCancel')]
    procedure M_ModalCancel()
    begin
        asserterror Run_M_ModalCancel();
        Raised('The built-in action = Cancel is not found on the page.');
    end;

    local procedure Run_M_ModalCancel()
    var
        Host: Record "PPH Host";
    begin
        Setup();
        Host.FindFirst();
        Page.RunModal(Page::"PPH Tools Card", Host);
        Snap('close');
        Expect('');
    end;

    [Test]
    procedure M_PartControlReads()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.Lines.NoteCtl.Caption()) + '|';
        Seen += Format(P.Lines.NoteCtl.Visible()) + '|';
        Seen += Format(P.Lines.NoteCtl.Editable()) + '|';
        Seen += Format(P.Lines.NoteCtl.Enabled()) + '|';
        Seen += Format(P.Lines.NoteCtl.ShowMandatory()) + '|';
        Seen += Format(P.Lines.NoteCtl.HideValue()) + '|';
        Seen += Format(P.Lines.KeyCtl.AsInteger()) + '|';
        P.Lines.NoteCtl.AssertEquals('a');
        Snap('part');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]Note|Yes|No|Yes|No|No|10| part=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_PartPageReads()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.Others.Caption()) + '|';
        Seen += Format(P.Others.Enabled()) + '|';
        Seen += Format(P.Others.ValidationErrorCount()) + '|';
        Snap('part');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]PPH Others|Yes|0| part=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_PartNew()
    begin
        asserterror Run_M_PartNew();
        Raised('New method failed because Insert is not allowed. Page = PPH Lines, Id = 62500.');
    end;

    local procedure Run_M_PartNew()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Lines.New();
        Snap('new');
        P.Lines.NoteCtl.SetValue('x');
        Snap('typed2');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('read');
        P.Close();
        Snap('close');
        Expect('');
    end;

    [Test]
    procedure M_OtherPartNew()
    begin
        asserterror Run_M_OtherPartNew();
        Raised('New method failed because Insert is not allowed. Page = PPH Others, Id = 62501.');
    end;

    local procedure Run_M_OtherPartNew()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Others.New();
        Snap('new');
        P.Others.KeyCtl.SetValue('O3');
        Snap('typed2');
        P.Close();
        Snap('close');
        Expect('');
    end;

    [Test]
    procedure M_PartAction()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Lines.DoIt.Invoke();
        Snap('act');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] act=[DoIt;]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_OtherPartAction()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Others.DoIt.Invoke();
        Snap('act');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] act=[DoIt;]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_PartSetFilter()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Others.Filter.SetFilter(Code, 'O2');
        Snap('go');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('part');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] go=[]o2| part=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_PartFindFirstField()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.Others.FindFirstField(NoteCtl, 'o2')) + '|';
        Snap('go');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('part');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]Yes| go=[]o2| part=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_PartFindNextField()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.Others.FindNextField(NoteCtl, 'o2')) + '|';
        Snap('go');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('part');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]Yes| go=[]o2| part=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_PartActivate()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Others.NoteCtl.Activate();
        Snap('go');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('part');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] go=[]o1| part=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure D_Card_DUP_LinesValue()
    begin
        asserterror Run_D_Card_DUP_LinesValue();
        Raised('One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''');
    end;

    local procedure Run_D_Card_DUP_LinesValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('DUP');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('');
    end;

    [Test]
    procedure D_Card_DUP_LinesVisible()
    begin
        asserterror Run_D_Card_DUP_LinesVisible();
        Raised('One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''');
    end;

    local procedure Run_D_Card_DUP_LinesVisible()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('DUP');
        Snap('typed');
        Seen += Format(P.Lines.Visible()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('');
    end;

    [Test]
    procedure D_Card_DUP_LinesVisible_Close()
    begin
        asserterror Run_D_Card_DUP_LinesVisible_Close();
        Raised('One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''');
    end;

    local procedure Run_D_Card_DUP_LinesVisible_Close()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('DUP');
        Snap('typed');
        Seen += Format(P.Lines.Visible()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('');
    end;

    [Test]
    procedure D_Card_DUP_OthersValue()
    begin
        asserterror Run_D_Card_DUP_OthersValue();
        Raised('One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''');
    end;

    local procedure Run_D_Card_DUP_OthersValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('DUP');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('');
    end;

    [Test]
    procedure D_Card_DUP_ExtrasValue()
    begin
        asserterror Run_D_Card_DUP_ExtrasValue();
        Raised('One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''');
    end;

    local procedure Run_D_Card_DUP_ExtrasValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('DUP');
        Snap('typed');
        Seen += Format(P.Extras.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('');
    end;

    [Test]
    procedure D_List_DUP_OthersValue()
    begin
        asserterror Run_D_List_DUP_OthersValue();
        Raised('One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''');
    end;

    local procedure Run_D_List_DUP_OthersValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH List";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('DUP');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('');
    end;

    [Test]
    procedure D_Card_DUPREAD_LinesValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('DUPREAD');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/DUPREAD/0;]DUPREAD| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure D_Card_NewDup_LinesValue()
    begin
        asserterror Run_D_Card_NewDup_LinesValue();
        Raised('One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''');
    end;

    local procedure Run_D_Card_NewDup_LinesValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenNew();
        Snap('open');
        P.NoCtl.SetValue('DUP');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NoCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('');
    end;

    [Test]
    procedure D_Card_SiblingDup_LinesValue()
    begin
        asserterror Run_D_Card_SiblingDup_LinesValue();
        Raised('One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''');
    end;

    local procedure Run_D_Card_SiblingDup_LinesValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.Others.NoteCtl.SetValue('DUP');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('other');
        P.Close();
        Snap('close');
        Expect('');
    end;

    [Test]
    procedure D_Card_DUP_Close()
    begin
        asserterror Run_D_Card_DUP_Close();
        Raised('One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''');
    end;

    local procedure Run_D_Card_DUP_Close()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('DUP');
        Snap('typed');
        P.Close();
        Snap('close');
        Expect('');
    end;

    [Test]
    procedure C_Card_Held_FAIL()
    begin
        asserterror Run_C_Card_Held_FAIL();
        Raised('PPH modify failed');
    end;

    local procedure Run_C_Card_Held_FAIL()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call1');
        P.NameCtl.SetValue('FAIL');
        Snap('typed2');
        P.Close();
        Snap('close');
        Expect('');
    end;

    [Test]
    procedure C_Card_Held_FAIL_LinesSetValue()
    begin
        asserterror Run_C_Card_Held_FAIL_LinesSetValue();
        Raised('PPH modify failed');
    end;

    local procedure Run_C_Card_Held_FAIL_LinesSetValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call1');
        P.NameCtl.SetValue('FAIL');
        Snap('typed2');
        P.Lines.NoteCtl.SetValue('x');
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('');
    end;

    [Test]
    procedure C_Card_Held_LinesSetValue_Others()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call1');
        P.NameCtl.SetValue('N2');
        Snap('typed2');
        P.Lines.NoteCtl.SetValue('x');
        Snap('call2');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call3');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[H.M:H1/N1/0;] typed2=[] call2=[]o1| call3=[L.M:H1/10/x;] close=[H.M:H1/N2/0;] rows=H1/N2/0,H2/S2/0,H1/10/x,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure C_Card_HeldSibling_LinesSetValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.Others.NoteCtl.SetValue('x');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call1');
        P.Others.NoteCtl.SetValue('y');
        Snap('typed2');
        P.Lines.NoteCtl.SetValue('x');
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[O.M:O1/x;] typed2=[] call2=[] close=[L.M:H1/10/x;O.M:O1/y;] rows=H1/S1/0,H2/S2/0,H1/10/x,H1/20/b,O1/y,O2/o2,E1/e1,');
    end;

    [Test]
    procedure C_Card_HeldSibling_Name()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.Others.NoteCtl.SetValue('x');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call1');
        P.Others.NoteCtl.SetValue('y');
        Snap('typed2');
        P.NameCtl.SetValue('N1');
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[O.M:O1/x;] typed2=[] host=[] close=[H.M:H1/N1/0;O.M:O1/y;] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/y,O2/o2,E1/e1,');
    end;

    [Test]
    procedure C_Card_HeldNewHost_LinesSetValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenNew();
        Snap('open');
        P.NoCtl.SetValue('H9');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call1');
        P.NoCtl.SetValue('H8');
        Snap('typed2');
        P.Lines.NoteCtl.SetValue('x');
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[]| call1=[H.I:H9//0;] typed2=[] call2=[] close=[L.I:H9/0/x;] rows=H1/S1/0,H2/S2/0,H9//0,H1/10/a,H1/20/b,H9/0/x,O1/o1,O2/o2,E1/e1,');
    end;

    [ModalPageHandler]
    procedure H_M_ModalOK(var P: TestPage "PPH Tools Card")
    begin
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.OK().Invoke();
        Snap('ok');
    end;

    [ModalPageHandler]
    procedure H_M_ModalCancel(var P: TestPage "PPH Tools Card")
    begin
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Cancel().Invoke();
        Snap('ok');
    end;

    local procedure Setup()
    var
        Host: Record "PPH Host";
        Line: Record "PPH Line";
        Other: Record "PPH Other";
        Extra: Record "PPH Extra";
    begin
        Host.DeleteAll();
        Line.DeleteAll();
        Other.DeleteAll();
        Extra.DeleteAll();
        Commit();
        Host."No." := 'H1';
        Host.Name := 'S1';
        Host.Insert();
        Host."No." := 'H2';
        Host.Name := 'S2';
        Host.Insert();
        AddLine('H1', 10, 'a');
        AddLine('H1', 20, 'b');
        Other.Code := 'O1';
        Other.Note := 'o1';
        Other.Insert();
        Other.Code := 'O2';
        Other.Note := 'o2';
        Other.Insert();
        Extra.Code := 'E1';
        Extra.Note := 'e1';
        Extra.Insert();
        Seen := '';
        Log.Take();
    end;

    local procedure AddLine(Doc: Code[10]; No: Integer; Note: Text[30])
    var
        Line: Record "PPH Line";
    begin
        Line."Doc No." := Doc;
        Line."Line No." := No;
        Line.Note := Note;
        Line.Insert();
    end;

    local procedure HostOf(No: Code[10]): Record "PPH Host"
    var
        Host: Record "PPH Host";
    begin
        Host.Get(No);
        exit(Host);
    end;

    local procedure LineOf(No: Integer): Record "PPH Line"
    var
        Line: Record "PPH Line";
    begin
        Line.Get('H1', No);
        exit(Line);
    end;

    local procedure Snap(Tag: Text)
    begin
        Seen += ' ' + Tag + '=[' + Log.Take() + ']';
    end;

    local procedure Expect(Expected: Text)
    var
        Host: Record "PPH Host";
        Line: Record "PPH Line";
        Other: Record "PPH Other";
        Extra: Record "PPH Extra";
    begin
        Seen += ' rows=';
        if Host.FindSet() then
            repeat
                Seen += Host."No." + '/' + Host.Name + '/' + Format(Host.Qty) + ',';
            until Host.Next() = 0;
        if Line.FindSet() then
            repeat
                Seen += Line."Doc No." + '/' + Format(Line."Line No.") + '/' + Line.Note + ',';
            until Line.Next() = 0;
        if Other.FindSet() then
            repeat
                Seen += Other.Code + '/' + Other.Note + ',';
            until Other.Next() = 0;
        if Extra.FindSet() then
            repeat
                Seen += Extra.Code + '/' + Extra.Note + ',';
            until Extra.Next() = 0;
        if Seen.Trim() <> Expected then
            Error('%1', Seen);
    end;

    local procedure Raised(Expected: Text)
    begin
        if GetLastErrorText() <> Expected then
            Error('Raised: %1', GetLastErrorText());
    end;
}
