// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-testing-pages
// Scope: in-scope
// Fixtures used: the pages and tables of PendingRowsAtPartCall.al and PendingRowsToolPages.al
// local object: the test codeunit of this file; the host pages and their parts are under test.
// Probe: what do calls answer while the error of a duplicate Insert waits for TestPage.Close(), how do held edits store when
//   their save fails, and do the rules of PendingRowsAfterError.al hold on Document, ListPlus and new host rows?
// Result: asserted; the values of one observe run on 28.5.
//   E_*: the waiting error, with asserterror around Close. C_*: held edits of parts. M_*: Document and ListPlus. S_*: a part
//   row failed. N_*: the insert of a new host row failed.
//   Not asserted: GoToRecord after a failed part row, which the client ends with an exception that asserterror does not catch.
// BC versions: 27-29

codeunit 62536 "PPH Waiting Error Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "PPH Log";
        Seen: Text;

    [Test]
    procedure E_Card_DUP_LinesValue()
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
        asserterror P.Close();
        Seen += ' err=' + GetLastErrorText() + '|' + GetLastErrorCode();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/DUP/0;]DUP| host=[] err=One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''|TestWrapped close=[] rows=');
    end;

    [Test]
    procedure E_Card_DUP_LinesVisible()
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
        asserterror P.Close();
        Seen += ' err=' + GetLastErrorText() + '|' + GetLastErrorCode();
        Snap('close');
        Expect('open=[] typed=[]Yes| call=[H.M:H1/DUP/0;]DUP| host=[] err=One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''|TestWrapped close=[] rows=');
    end;

    [Test]
    procedure E_Card_DUP_OthersValue()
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
        asserterror P.Close();
        Seen += ' err=' + GetLastErrorText() + '|' + GetLastErrorCode();
        Snap('close');
        Expect('open=[] typed=[]o1| call=[H.M:H1/DUP/0;]DUP| host=[] err=One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''|TestWrapped close=[] rows=');
    end;

    [Test]
    procedure E_Card_DUP_ExtrasValue()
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
        asserterror P.Close();
        Seen += ' err=' + GetLastErrorText() + '|' + GetLastErrorCode();
        Snap('close');
        Expect('open=[] typed=[]e1| call=[H.M:H1/DUP/0;]DUP| host=[] err=One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''|TestWrapped close=[] rows=');
    end;

    [Test]
    procedure E_List_DUP_OthersValue()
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
        asserterror P.Close();
        Seen += ' err=' + GetLastErrorText() + '|' + GetLastErrorCode();
        Snap('close');
        Expect('open=[] typed=[]o1| call=[H.M:H1/DUP/0;]DUP| host=[] err=One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''|TestWrapped close=[] rows=');
    end;

    [Test]
    procedure E_Card_NewDup_LinesValue()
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
        asserterror P.Close();
        Seen += ' err=' + GetLastErrorText() + '|' + GetLastErrorCode();
        Snap('close');
        Expect('open=[] typed=[]| call=[H.I:DUP//0;]DUP| host=[] err=One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''|TestWrapped close=[] rows=');
    end;

    [Test]
    procedure E_Card_SiblingDup_LinesValue()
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
        asserterror P.Close();
        Seen += ' err=' + GetLastErrorText() + '|' + GetLastErrorCode();
        Snap('close');
        Expect('open=[] typed=[]a| call=[O.M:O1/DUP;]DUP| other=[] err=One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''|TestWrapped close=[] rows=');
    end;

    [Test]
    procedure E_Card_DUP_Close()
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
        asserterror P.Close();
        Seen += ' err=' + GetLastErrorText() + '|' + GetLastErrorCode();
        Snap('close');
        Expect('open=[] typed=[] err=One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''|TestWrapped close=[H.M:H1/DUP/0;] rows=');
    end;

    [Test]
    procedure E_Card_DUP_LinesValue_HostRow()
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
        Seen += Format(HostOf('H1').Name) + '|';
        Snap('row');
        asserterror P.Close();
        Seen += ' err=' + GetLastErrorText() + '|' + GetLastErrorCode();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/DUP/0;]DUP| row=[] err=One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''|TestWrapped close=[] rows=');
    end;

    [Test]
    procedure E_Card_DUP_LinesValue_Qty_Others()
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
        P.QtyCtl.SetValue(5);
        Snap('typed2');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call2');
        Seen += Format(P.QtyCtl.Value()) + '|';
        asserterror P.Close();
        Seen += ' err=' + GetLastErrorText() + '|' + GetLastErrorCode();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/DUP/0;] typed2=[]o1| call2=[H.M:H1/DUP/5;]5| err=One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''|TestWrapped close=[] rows=');
    end;

    [Test]
    procedure E_Card_DUP_LinesValue_Next()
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
        Seen += Format(P.Next()) + '|';
        Snap('go');
        Seen += Format(P.NameCtl.Value()) + '|';
        asserterror P.Close();
        Seen += ' err=' + GetLastErrorText() + '|' + GetLastErrorCode();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/DUP/0;]Yes| go=[]S2| err=One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''|TestWrapped close=[] rows=');
    end;

    [Test]
    procedure E_Card_DUP_LinesValue_GoToRecord()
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
        Seen += Format(P.GoToRecord(HostOf('H2'))) + '|';
        Snap('go');
        Seen += Format(P.NameCtl.Value()) + '|';
        asserterror P.Close();
        Seen += ' err=' + GetLastErrorText() + '|' + GetLastErrorCode();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/DUP/0;]Yes| go=[]S2| err=One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''|TestWrapped close=[] rows=');
    end;

    [Test]
    procedure E_Card_DUP_LinesValue_OthersSetValue()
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
        P.Others.NoteCtl.SetValue('x');
        Snap('typed2');
        Seen += Format(P.NameCtl.Value()) + '|';
        asserterror P.Close();
        Seen += ' err=' + GetLastErrorText() + '|' + GetLastErrorCode();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/DUP/0;] typed2=[]DUP| err=One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''|TestWrapped close=[O.M:O1/x;] rows=');
    end;

    [Test]
    procedure E_Card_DUP_LinesValue_Action()
    begin
        asserterror Run_E_Card_DUP_LinesValue_Action();
        Raised('Page PPH Tools Card - H1 has to close.');
    end;

    local procedure Run_E_Card_DUP_LinesValue_Action()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('DUP');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.DoIt.Invoke();
        Snap('act');
        Seen += Format(P.NameCtl.Value()) + '|';
        asserterror P.Close();
        Seen += ' err=' + GetLastErrorText() + '|' + GetLastErrorCode();
        Snap('close');
        Expect('');
    end;

    [Test]
    procedure E_Card_DUP_LinesValue_Extras()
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
        Seen += Format(P.Extras.NoteCtl.Value()) + '|';
        Snap('call2');
        Seen += Format(P.NameCtl.Value()) + '|';
        asserterror P.Close();
        Seen += ' err=' + GetLastErrorText() + '|' + GetLastErrorCode();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/DUP/0;]e1| call2=[]DUP| err=One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''|TestWrapped close=[] rows=');
    end;

    [Test]
    procedure D_Card_DUP_LinesValue_ExtraRead()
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
        asserterror ReadExtra();
        Seen += Format(GetLastErrorText()) + '|';
        Snap('read');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/DUP/0;]The record in table PPH Extra already exists. Identification fields and values: Code=''E1''| read=[] close=[] rows=');
    end;

    [Test]
    procedure D_Card_DUP_LinesValue_ExtraRead_Close()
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
        asserterror ReadExtra();
        Seen += Format(GetLastErrorText()) + '|';
        Snap('read');
        Seen += Format(P.NameCtl.Value()) + '|';
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/DUP/0;]The record in table PPH Extra already exists. Identification fields and values: Code=''E1''| read=[]DUP| close=[] rows=');
    end;

    [Test]
    procedure E_Card_Held_FAIL()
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
        asserterror P.Close();
        Seen += ' err=' + GetLastErrorText() + '|' + GetLastErrorCode();
        Snap('close');
        Expect('open=[]a| call1=[H.M:H1/N1/0;] typed2=[] err=PPH modify failed|TestWrapped close=[H.M:H1/FAIL/0;] rows=');
    end;

    [Test]
    procedure E_Card_Held_FAIL_LinesSetValue()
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
        asserterror P.Close();
        Seen += ' err=' + GetLastErrorText() + '|' + GetLastErrorCode();
        Snap('close');
        Expect('open=[]a| call1=[H.M:H1/N1/0;] typed2=[] call2=[] err=PPH modify failed|TestWrapped close=[H.M:H1/FAIL/0;L.M:H1/10/x;] rows=');
    end;

    [Test]
    procedure E_Card_HeldSibling_FAIL()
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
        P.Others.NoteCtl.SetValue('FAIL');
        Snap('typed2');
        asserterror P.Close();
        Seen += ' err=' + GetLastErrorText() + '|' + GetLastErrorCode();
        Snap('close');
        Expect('open=[]a| call1=[O.M:O1/x;] typed2=[] err=PPH other failed|TestWrapped close=[O.M:O1/FAIL;] rows=');
    end;

    [Test]
    procedure E_Card_HeldSibling_FAIL_LinesSetValue()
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
        P.Others.NoteCtl.SetValue('FAIL');
        Snap('typed2');
        P.Lines.NoteCtl.SetValue('x');
        Snap('call2');
        asserterror P.Close();
        Seen += ' err=' + GetLastErrorText() + '|' + GetLastErrorCode();
        Snap('close');
        Expect('open=[]a| call1=[O.M:O1/x;] typed2=[] call2=[] err=PPH other failed|TestWrapped close=[L.M:H1/10/x;O.M:O1/FAIL;] rows=');
    end;

    [Test]
    procedure E_Card_HeldSibling_NameFAIL()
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
        P.NameCtl.SetValue('FAIL');
        Snap('host');
        asserterror P.Close();
        Seen += ' err=' + GetLastErrorText() + '|' + GetLastErrorCode();
        Snap('close');
        Expect('open=[]a| call1=[O.M:O1/x;] typed2=[] host=[] err=PPH modify failed|TestWrapped close=[H.M:H1/FAIL/0;O.M:O1/y;] rows=');
    end;

    [Test]
    procedure C_Card_HeldSibling_LinesSetValue_Name()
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
        P.NameCtl.SetValue('N1');
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[O.M:O1/x;] typed2=[] call2=[] host=[L.M:H1/10/x;] close=[H.M:H1/N1/0;O.M:O1/y;] rows=H1/N1/0,H2/S2/0,H1/10/x,H1/20/b,O1/y,O2/o2,E1/e1,');
    end;

    [Test]
    procedure C_Card_HeldSibling_Name_LinesSetValue()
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
        P.Lines.NoteCtl.SetValue('x');
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[O.M:O1/x;] typed2=[] host=[] call2=[H.M:H1/N1/0;] close=[L.M:H1/10/x;O.M:O1/y;] rows=H1/N1/0,H2/S2/0,H1/10/x,H1/20/b,O1/y,O2/o2,E1/e1,');
    end;

    [Test]
    procedure C_Document_HeldSibling_LinesSetValue_Name()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Document";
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
        P.NameCtl.SetValue('N1');
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[O.M:O1/x;] typed2=[] call2=[] host=[L.M:H1/10/x;] close=[H.M:H1/N1/0;O.M:O1/y;] rows=H1/N1/0,H2/S2/0,H1/10/x,H1/20/b,O1/y,O2/o2,E1/e1,');
    end;

    [Test]
    procedure C_Document_HeldSibling_Name_LinesSetValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Document";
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
        P.Lines.NoteCtl.SetValue('x');
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[O.M:O1/x;] typed2=[] host=[] call2=[H.M:H1/N1/0;] close=[L.M:H1/10/x;O.M:O1/y;] rows=H1/N1/0,H2/S2/0,H1/10/x,H1/20/b,O1/y,O2/o2,E1/e1,');
    end;

    [Test]
    procedure C_ListPlus_HeldSibling_LinesSetValue_Name()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH ListPlus";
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
        P.NameCtl.SetValue('N1');
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[O.M:O1/x;] typed2=[] call2=[] host=[L.M:H1/10/x;] close=[H.M:H1/N1/0;O.M:O1/y;] rows=H1/N1/0,H2/S2/0,H1/10/x,H1/20/b,O1/y,O2/o2,E1/e1,');
    end;

    [Test]
    procedure C_ListPlus_HeldSibling_Name_LinesSetValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH ListPlus";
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
        P.Lines.NoteCtl.SetValue('x');
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[O.M:O1/x;] typed2=[] host=[] call2=[H.M:H1/N1/0;] close=[L.M:H1/10/x;O.M:O1/y;] rows=H1/N1/0,H2/S2/0,H1/10/x,H1/20/b,O1/y,O2/o2,E1/e1,');
    end;

    [Test]
    procedure C_Document_HeldSibling_LinesSetValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Document";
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
    procedure C_Document_HeldSibling_Name()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Document";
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
    procedure C_Card_HeldSibling_Next()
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
        Seen += Format(P.Next()) + '|';
        Snap('go');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[O.M:O1/x;] typed2=[]Yes| go=[] close=[O.M:O1/y;] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/y,O2/o2,E1/e1,');
    end;

    [Test]
    procedure C_Card_HeldSibling_OthersNext()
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
        Seen += Format(P.Others.Next()) + '|';
        Snap('go');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[O.M:O1/x;] typed2=[]Yes| go=[O.M:O1/y;] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/y,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_ToolsDocument_GoToRecord()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Document";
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
    procedure M_ToolsDocument_Action()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Document";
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
    procedure M_ToolsDocument_PartReads()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Document";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.Lines.NoteCtl.Editable()) + '|';
        Seen += Format(P.Lines.NoteCtl.Enabled()) + '|';
        Snap('part');
        P.Lines.DoIt.Invoke();
        Snap('act');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]No|Yes| part=[] act=[DoIt;] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_ToolsDocument_PartNew()
    begin
        asserterror Run_M_ToolsDocument_PartNew();
        Raised('New method failed because Insert is not allowed. Page = PPH Lines, Id = 62500.');
    end;

    local procedure Run_M_ToolsDocument_PartNew()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Document";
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
        P.Close();
        Snap('close');
        Expect('');
    end;

    [Test]
    procedure M_ToolsListPlus_GoToRecord()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools ListPlus";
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
    procedure M_ToolsListPlus_Action()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools ListPlus";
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
    procedure M_ToolsListPlus_PartReads()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools ListPlus";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.Lines.NoteCtl.Editable()) + '|';
        Seen += Format(P.Lines.NoteCtl.Enabled()) + '|';
        Snap('part');
        P.Lines.DoIt.Invoke();
        Snap('act');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]No|Yes| part=[] act=[DoIt;] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_ToolsListPlus_PartNew()
    begin
        asserterror Run_M_ToolsListPlus_PartNew();
        Raised('New method failed because Insert is not allowed. Page = PPH Lines, Id = 62500.');
    end;

    local procedure Run_M_ToolsListPlus_PartNew()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools ListPlus";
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
        P.Close();
        Snap('close');
        Expect('');
    end;

    [Test]
    procedure S_Action()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.Others.NoteCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.DoIt.Invoke();
        Snap('act');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[O.M:O1/FAIL;] act=[]S1| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure S_PartReads()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.Others.NoteCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.Lines.NoteCtl.Editable()) + '|';
        Seen += Format(P.Others.NoteCtl.Editable()) + '|';
        Snap('part');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[O.M:O1/FAIL;]No|Yes| part=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure S_PartNew()
    begin
        asserterror Run_S_PartNew();
        Raised('New method failed because Insert is not allowed. Page = PPH Lines, Id = 62500.');
    end;

    local procedure Run_S_PartNew()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.Others.NoteCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Lines.New();
        P.Close();
        Snap('close');
        Expect('');
    end;

    [Test]
    procedure N_GoToRecord()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenNew();
        Snap('open');
        P.NoCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.GoToRecord(HostOf('H2'))) + '|';
        Snap('go');
        Seen += Format(P.NoCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]| call=[H.I:FAIL//0;]No| go=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure N_Action()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenNew();
        Snap('open');
        P.NoCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.DoIt.Invoke();
        Snap('act');
        Seen += Format(P.NoCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]| call=[H.I:FAIL//0;] act=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure N_PartReads()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenNew();
        Snap('open');
        P.NoCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.Lines.NoteCtl.Editable()) + '|';
        Seen += Format(P.Others.NoteCtl.Editable()) + '|';
        Snap('part');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]| call=[H.I:FAIL//0;]No|No| part=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure N_PartNew()
    begin
        asserterror Run_N_PartNew();
        Raised('New method failed because Insert is not allowed. Page = PPH Lines, Id = 62500.');
    end;

    local procedure Run_N_PartNew()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Tools Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenNew();
        Snap('open');
        P.NoCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Lines.New();
        P.Close();
        Snap('close');
        Expect('');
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

    local procedure ReadExtra()
    var
        Extra: Record "PPH Extra";
    begin
        Extra.FindFirst();
        Error('no error');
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
