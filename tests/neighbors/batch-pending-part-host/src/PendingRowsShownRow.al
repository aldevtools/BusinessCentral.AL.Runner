// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-testing-pages
// Scope: in-scope
// Fixtures used: the pages and tables of PendingRowsAtPartCall.al and PendingRowsToolPages.al
// local object: the test codeunit of this file; the host pages and their parts are under test. The tables and pages "CLR *" are a smaller page with two parts.
// Probe: what do calls that name the shown row, the statement forms and an action with RunObject do after a swallowed error,
//   when is a waiting duplicate Insert raised on the other page types, and what does GoToRecord do after the row of a part failed?
// Result: asserted; the values of one observe run on 28.5.
//   M_*: after the swallowed error. E_*: the other page types. The second codeunit: GoToRecord after the row of a part failed
//   raises nothing when no other part was called.
// BC versions: 27-29

codeunit 62537 "PPH Shown Row Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "PPH Log";
        Seen: Text;

    [Test]
    procedure M_HostGoToKeySame()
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
        Seen += Format(P.GoToKey('H1')) + '|';
        Snap('go');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]Yes| go=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostFindFirstFieldSame()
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
        Seen += Format(P.FindFirstField(NameCtl, 'FAIL')) + '|';
        Snap('go');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]Yes| go=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostFindFirstFieldStored()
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
        Seen += Format(P.FindFirstField(NameCtl, 'S1')) + '|';
        Snap('go');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]No| go=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostFindFirstFieldKeySame()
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
        Seen += Format(P.FindFirstField(NoCtl, 'H1')) + '|';
        Snap('go');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]Yes| go=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostFindNextFieldSame()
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
        Seen += Format(P.FindNextField(NoCtl, 'H1')) + '|';
        Snap('go');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]No| go=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostFindPreviousFieldSame()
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
        Seen += Format(P.FindPreviousField(NoCtl, 'H1')) + '|';
        Snap('go');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]No| go=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostGoToRecordStatement()
    begin
        asserterror Run_M_HostGoToRecordStatement();
        Raised('The row does not exist on the TestPage.');
    end;

    local procedure Run_M_HostGoToRecordStatement()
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
        P.GoToRecord(HostOf('H2'));
        Snap('go');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('');
    end;

    [Test]
    procedure M_HostGoToKeyStatement()
    begin
        asserterror Run_M_HostGoToKeyStatement();
        Raised('The row does not exist on the TestPage.');
    end;

    local procedure Run_M_HostGoToKeyStatement()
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
        P.GoToKey('H2');
        Snap('go');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('');
    end;

    [Test]
    procedure M_HostFindFirstFieldStatement()
    begin
        asserterror Run_M_HostFindFirstFieldStatement();
        Raised('The row does not exist on the TestPage.');
    end;

    local procedure Run_M_HostFindFirstFieldStatement()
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
        P.FindFirstField(NameCtl, 'S2');
        Snap('go');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('');
    end;

    [Test]
    procedure M_HostSetFilterGetFilter()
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
        Seen += Format(P.Filter.GetFilter("No.")) + '|';
        Snap('go');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]H2| go=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostEdit()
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
        P.Edit().Invoke();
        Snap('act');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] act=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_HostActionRunObject()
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
        P.RunCu.Invoke();
        Snap('act');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;] act=[]FAIL| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure M_OtherErrorCounts()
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
        Seen += Format(P.QtyCtl.ValidationErrorCount()) + '|';
        Seen += Format(P.NoCtl.ValidationErrorCount()) + '|';
        Seen += Format(P.Lines.ValidationErrorCount()) + '|';
        Seen += Format(P.Lines.NoteCtl.ValidationErrorCount()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]0|0|0|0| host=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure E_Document_DUP_Close()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Document";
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
    procedure E_ListPlus_DUP_Close()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH ListPlus";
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
    procedure E_List_DUP_Close()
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
        asserterror P.Close();
        Seen += ' err=' + GetLastErrorText() + '|' + GetLastErrorCode();
        Snap('close');
        Expect('open=[] typed=[] err=One or more errors occurred while closing the page.\\The record in table PPH Extra already exists. Identification fields and values: Code=''E1''|TestWrapped close=[H.M:H1/DUP/0;] rows=');
    end;

    [Test]
    procedure E_Worksheet_DUP_Close()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Worksheet";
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
    procedure E_Document_DUP_LinesValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Document";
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
    procedure E_ListPlus_DUP_LinesValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH ListPlus";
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

codeunit 62542 "PPH Client Error Tests"
{
    Subtype = Test;

    [Test]
    procedure GoToRecord_AfterPartRowFailed_NoOtherPartCall()
    var
        Row: Record "CLR Row";
        P: TestPage "CLR Card";
    begin
        Setup();
        Row.FindLast();
        P.OpenEdit();
        P.PartB.NoteCtl.SetValue('FAIL');
        P.GoToRecord(Row);
    end;

    local procedure Setup()
    var
        Row: Record "CLR Row";
        Other: Record "CLR Other";
    begin
        Row.DeleteAll();
        Other.DeleteAll();
        Row.Code := 'A';
        Row.Insert();
        Row.Code := 'B';
        Row.Insert();
        Other.Insert();
    end;
}

table 62532 "CLR Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Note; Text[30]) { }
    }
    keys
    {
        key(PK; Code) { Clustered = true; }
    }

    trigger OnModify()
    var
        Other: Record "CLR Other";
    begin
        if Rec.Note = 'FAIL' then
            Error('modify failed');
        if Rec.Note = 'DUP' then
            Other.Insert();
    end;
}

table 62533 "CLR Other"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Note; Text[30]) { }
    }
    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

page 62540 "CLR Part"
{
    PageType = CardPart;
    SourceTable = "CLR Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(NoteCtl; Rec.Note) { ApplicationArea = All; }
        }
    }
}

page 62538 "CLR Card"
{
    PageType = Card;
    SourceTable = "CLR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            part(PartA; "CLR Part") { ApplicationArea = All; }
            part(PartB; "CLR Part") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(DoIt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }
}
