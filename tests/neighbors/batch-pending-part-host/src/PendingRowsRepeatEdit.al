// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-testing-pages
// Scope: in-scope
// Fixtures used: the pages and tables of PendingRowsAtPartCall.al and PendingRowsToolPages.al
// local object: the test codeunit of this file; the host pages and their parts are under test.
// Probe: what stores a host row that the test edits again after a part call stored its first edit, and what follows when
//   OnModify of the host or of a part without a link raises at that call?
// Result: asserted; the values of one observe run on 28.5.
//   F_*: the host or the part is edited twice with a part call after each edit. G_*: the trigger raises at the call.
// BC versions: 27-29

codeunit 62533 "PPH Repeat Edit Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "PPH Log";
        Seen: Text;

    [Test]
    procedure F_Card_Name_Name_Others()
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
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[H.M:H1/N1/0;] typed2=[]o1| call2=[] close=[H.M:H1/N2/0;] rows=H1/N2/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure F_Card_Name_Key_Others()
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
        Seen += Format(P.NoCtl.Value()) + '|';
        P.NameCtl.SetValue('N2');
        Snap('typed2');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[H.M:H1/N1/0;]H1| typed2=[]o1| call2=[] close=[H.M:H1/N2/0;] rows=H1/N2/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure F_Card_Name_Name_Lines_Others()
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
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call2');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('other');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[H.M:H1/N1/0;] typed2=[]a| call2=[]o1| other=[] close=[H.M:H1/N2/0;] rows=H1/N2/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure F_Card_Name_Name_OthersVisible()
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
        Seen += Format(P.Others.Visible()) + '|';
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[H.M:H1/N1/0;] typed2=[]Yes| call2=[] close=[H.M:H1/N2/0;] rows=H1/N2/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure F_Card_Name_Name_OthersFirst()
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
        Seen += Format(P.Others.First()) + '|';
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[H.M:H1/N1/0;] typed2=[]Yes| call2=[] close=[H.M:H1/N2/0;] rows=H1/N2/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure F_Card_Name_Name_ExtrasSetValue()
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
        P.Extras.NoteCtl.SetValue('x');
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[H.M:H1/N1/0;] typed2=[] call2=[] close=[H.M:H1/N2/0;E.M:E1/x;] rows=H1/N2/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/x,');
    end;

    [Test]
    procedure F_Document_Name_Name_Others()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Document";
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
    procedure F_Card_New_Name_Others()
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
        Snap('typed2');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[]| call1=[H.I:N//0;] typed2=[]o1| call2=[H.M:N/N1/0;] close=[] rows=H1/S1/0,H2/S2/0,N/N1/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure F_Card_Sibling_Name_Extras()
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
        P.NameCtl.SetValue('N1');
        Snap('typed2');
        Seen += Format(P.Extras.NoteCtl.Value()) + '|';
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[O.M:O1/x;] typed2=[]e1| call2=[H.M:H1/N1/0;] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/x,O2/o2,E1/e1,');
    end;

    [Test]
    procedure F_Card_Sibling_Sibling_Extras()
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
        Seen += Format(P.Extras.NoteCtl.Value()) + '|';
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[O.M:O1/x;] typed2=[]e1| call2=[] close=[O.M:O1/y;] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/y,O2/o2,E1/e1,');
    end;

    [Test]
    procedure G_Card_LinesVisible()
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
        Seen += Format(P.Lines.Visible()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]Yes| call=[H.M:H1/FAIL/0;]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure G_Card_OthersValue()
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
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]o1| call=[H.M:H1/FAIL/0;]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure G_Card_LinesFirst()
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
        Seen += Format(P.Lines.First()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]Yes| call=[H.M:H1/FAIL/0;] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure G_Card_Lines_Others()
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
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]o1| call2=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure G_Document_LinesValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Document";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure G_Card_OK_LinesValue()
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
        P.NameCtl.SetValue('OK');
        Snap('again');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call2');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] again=[]o1| call2=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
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
