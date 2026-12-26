// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-testing-pages
// Scope: in-scope
// Fixtures used: the pages and tables of PendingRowsAtPartCall.al and PendingRowsToolPages.al
// local object: the test codeunit of this file; the host pages and their parts are under test.
// Probe: which later edit of an already stored row does the next first part call store, and does the kind of the error that
//   the trigger raises change what the call and the later reads answer?
// Result: asserted; the values of one observe run on 28.5.
//   H_*: a second edit of the host or of a part. K_*: the kinds of errors, a new host row whose insert raises, a part row
//   whose OnModify raises.
// BC versions: 27-29

codeunit 62534 "PPH Error Kind Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "PPH Log";
        Seen: Text;

    [Test]
    procedure H_Card_Name_Qty_Others()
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
        P.QtyCtl.SetValue(5);
        Snap('typed2');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[H.M:H1/N1/0;] typed2=[]o1| call2=[H.M:H1/N1/5;] close=[] rows=H1/N1/5,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure H_Card_Name_Qty_Name_Others()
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
        P.QtyCtl.SetValue(5);
        P.NameCtl.SetValue('N2');
        Snap('typed2');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[H.M:H1/N1/0;] typed2=[]o1| call2=[H.M:H1/N2/5;] close=[] rows=H1/N2/5,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure H_Card_Name_OthersSetValue_Name_Extras()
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
        P.Others.NoteCtl.SetValue('x');
        Snap('other');
        P.NameCtl.SetValue('N2');
        Snap('typed2');
        Seen += Format(P.Extras.NoteCtl.Value()) + '|';
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[H.M:H1/N1/0;] other=[] typed2=[O.M:O1/x;]e1| call2=[H.M:H1/N2/0;] close=[] rows=H1/N2/0,H2/S2/0,H1/10/a,H1/20/b,O1/x,O2/o2,E1/e1,');
    end;

    [Test]
    procedure H_Card_Name_Qty_ExtrasSetValue()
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
        P.QtyCtl.SetValue(5);
        Snap('typed2');
        P.Extras.NoteCtl.SetValue('x');
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[H.M:H1/N1/0;] typed2=[] call2=[H.M:H1/N1/5;] close=[E.M:E1/x;] rows=H1/N1/5,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/x,');
    end;

    [Test]
    procedure H_Card_Name_Name_LinesSetValue()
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
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[H.M:H1/N1/0;] typed2=[] call2=[] close=[H.M:H1/N2/0;L.M:H1/10/x;] rows=H1/N2/0,H2/S2/0,H1/10/x,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure H_Card_New_Name_Name_Extras()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenNew();
        Snap('open');
        P.NoCtl.SetValue('N');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call1');
        P.NameCtl.SetValue('N1');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call2');
        P.NameCtl.SetValue('N2');
        Snap('typed3');
        Seen += Format(P.Extras.NoteCtl.Value()) + '|';
        Snap('call3');
        P.Close();
        Snap('close');
        Expect('open=[]| call1=[H.I:N//0;]o1| call2=[H.M:N/N1/0;] typed3=[]e1| call3=[] close=[H.M:N/N2/0;] rows=H1/S1/0,H2/S2/0,N/N2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure H_Card_New_Name_Qty_Extras()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenNew();
        Snap('open');
        P.NoCtl.SetValue('N');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call1');
        P.NameCtl.SetValue('N1');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call2');
        P.QtyCtl.SetValue(5);
        Snap('typed3');
        Seen += Format(P.Extras.NoteCtl.Value()) + '|';
        Snap('call3');
        P.Close();
        Snap('close');
        Expect('open=[]| call1=[H.I:N//0;]o1| call2=[H.M:N/N1/0;] typed3=[]e1| call3=[H.M:N/N1/5;] close=[] rows=H1/S1/0,H2/S2/0,N/N1/5,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure H_Card_Name_Next_Name_Others()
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
        Seen += Format(P.Next()) + '|';
        Snap('next');
        P.NameCtl.SetValue('N2');
        Snap('typed2');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[H.M:H1/N1/0;]Yes| next=[] typed2=[]o1| call2=[] close=[H.M:H2/N2/0;] rows=H1/N1/0,H2/N2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure H_Card_Name_Read_Name_Others()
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
        Seen += Format(P.QtyCtl.Value()) + '|';
        P.NameCtl.SetValue('N2');
        Snap('typed2');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[H.M:H1/N1/0;]0| typed2=[]o1| call2=[] close=[H.M:H1/N2/0;] rows=H1/N2/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure H_List_Name_Name_Others()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH List";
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
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[H.M:H1/N1/0;] typed2=[]o1| call2=[] close=[H.M:H1/N2/0;] rows=H1/N2/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure H_TracedCard_Name_Name_Others()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Traced Card";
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
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[P.agr:H1/S1;P.agcr:H1/S1;]a| call1=[P.mod:H1/N1;H.M:H1/N1/0;] typed2=[]o1| call2=[] close=[P.mod:H1/N2;H.M:H1/N2/0;] rows=H1/N2/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure H_Card_Sibling_Key_Extras()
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
        Seen += Format(P.Others.Next()) + '|';
        P.Others.NoteCtl.SetValue('y');
        Snap('typed2');
        Seen += Format(P.Extras.NoteCtl.Value()) + '|';
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[O.M:O1/x;]Yes| typed2=[]e1| call2=[] close=[O.M:O2/y;] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/x,O2/y,E1/e1,');
    end;

    [Test]
    procedure K_Card_EMPTY()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('EMPTY');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Seen += Format(P.QtyCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/EMPTY/0;]EMPTY|0| host=[] close=[H.M:H1/EMPTY/0;] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure K_Card_DIV()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('DIV');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Seen += Format(P.QtyCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/DIV/0;]DIV|0| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure K_Card_FERR()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FERR');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Seen += Format(P.QtyCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FERR/0;]FERR|0| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure K_Card_GET()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('GET');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Seen += Format(P.QtyCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/GET/0;]GET|0| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure K_Card_EVAL()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('EVAL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Seen += Format(P.QtyCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/EVAL/0;]EVAL|0| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure K_Card_CHANGE()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('CHANGE');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Seen += Format(P.QtyCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/CHANGE/0;]CHANGE|0| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure K_Card_WRITE()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('WRITE');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Seen += Format(P.QtyCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/WRITE/0;]WRITE|0| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,W/,');
    end;

    [Test]
    procedure K_TracedCard_FAIL()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Traced Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[P.agr:H1/S1;P.agcr:H1/S1;] typed=[]a| call=[P.mod:H1/FAIL;H.M:H1/FAIL/0;]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure K_List_FAIL()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH List";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure K_Card_FAIL_Qty()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.QtyCtl.SetValue(5);
        Snap('again');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] again=[]o1| call2=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure K_Card_FAIL_Qty_Close()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.QtyCtl.SetValue(5);
        Snap('again');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] again=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure K_Card_FAIL_OthersSetValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Others.NoteCtl.SetValue('x');
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] call2=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure K_Card_FAIL_Next()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.Next()) + '|';
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('next');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]No|FAIL| next=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure K_Card_NewFails_LinesValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenNew();
        Snap('open');
        P.NoCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NoCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]| call=[H.I:FAIL//0;]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure K_Card_NewFails_OthersVisible()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenNew();
        Snap('open');
        P.NoCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Others.Visible()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]Yes| call=[H.I:FAIL//0;] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure K_Card_SiblingFails_ExtrasValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.Others.NoteCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Extras.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('other');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]e1| call=[O.M:O1/FAIL;]FAIL| other=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure K_Card_SiblingFails_LinesVisible()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.Others.NoteCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.Visible()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]Yes| call=[O.M:O1/FAIL;] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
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
}
