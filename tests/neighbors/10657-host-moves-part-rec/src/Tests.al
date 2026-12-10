// Each test opens and closes its host once first, as the probe's cell does, then checks the log of the second open and the
// row the part shows. The measured shapes check BC's log after the part's first OnFindRecord (its Which is al-runner issue
// 10481's, not this change's) and BC's row; every neighbor expects main's answer.
codeunit 79770 "NB HMP Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB HMP Log";
        Mode: Option FirstRow,SecondRow,FourRowsSecondRow,FourRowsFirstRow;

    local procedure Initialize(NewMode: Option FirstRow,SecondRow,FourRowsSecondRow,FourRowsFirstRow)
    var
        Row: Record "NB HMP Row";
    begin
        Row.DeleteAll();
        Log.Clear();
        Log.SetMode(NewMode);
    end;

    // The log and the row the part shows, around the Which of the part's first find, which this check leaves out.
    local procedure CheckAroundFirstFind(Got: Text; Before: Text; After: Text)
    begin
        if (CopyStr(Got, 1, StrLen(Before)) <> Before) or (CopyStr(Got, StrLen(Got) - StrLen(After) + 1) <> After) then
            Error('got %1', Got);
    end;

    // BC's log of the cell (corpus PR 2072 HostMovesPartToSecond_OpenView_PartFirstRow) and the row it shows.
    local procedure CheckMeasured(Got: Text)
    begin
        CheckAroundFirstFind(Got, 'P:R2=Yes;R:R1;F:', '=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;|R1');
    end;

    // Main refuses the shape before this line: the part's open read starts where the procedure left Rec, with rows above it.
    local procedure KeepsMainsRefusal(Got: Text)
    begin
        Error('main refuses this shape; got %1', Got);
    end;

    [Test]
    procedure HostGet_OpenView_Measured()
    var
        H: TestPage "NB HMP Host Get";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Got := Log.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        CheckMeasured(Got);
    end;

    // The same Get onto the last row of the view: not measured.
    [Test]
    procedure HostGetLastRow_OpenView()
    var
        H: TestPage "NB HMP Host Third";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Got := Log.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        KeepsMainsRefusal(Got);
    end;

    [Test]
    procedure HostGet_OpenEdit()
    var
        H: TestPage "NB HMP Host Get";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        H.OpenEdit();
        H.Close();
        Log.Clear();
        H.OpenEdit();
        Got := Log.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        KeepsMainsRefusal(Got);
    end;

    // R1 to R4, the part's OnOpenPage left Rec on R2, and the Get moves it to R3, between R2 and the last row: the row
    // OnOpenPage left is not the first row of the view.
    [Test]
    procedure HostGet_PartOpenedOnSecondRow()
    var
        H: TestPage "NB HMP Host Third";
        Got: Text;
    begin
        Initialize(Mode::FourRowsSecondRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Got := Log.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        KeepsMainsRefusal(Got);
    end;

    [Test]
    procedure HostNext_OpenView()
    var
        H: TestPage "NB HMP Host Next";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Got := Log.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        KeepsMainsRefusal(Got);
    end;

    [Test]
    procedure HostFindLast_OpenView()
    var
        H: TestPage "NB HMP Host FindLast";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Got := Log.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        KeepsMainsRefusal(Got);
    end;

    [Test]
    procedure HostGetMissing_OpenView()
    var
        H: TestPage "NB HMP Host Missing";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Got := Log.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        // Main's answer: the Get found nothing and Rec stayed where OnOpenPage left it.
        CheckAroundFirstFind(Got, 'P:R9=No;F:', '=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;|R1');
    end;

    [Test]
    procedure HostFilterThenGet_OpenView()
    var
        H: TestPage "NB HMP Host Filter";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Got := Log.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        KeepsMainsRefusal(Got);
    end;

    [Test]
    procedure HostGet_PartWithoutFindTriggers_OpenView()
    var
        H: TestPage "NB HMP Host Plain Part";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Got := Log.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        // Main's answer: a part without OnFindRecord reads from the first row of its view.
        if Got <> 'P:R2=Yes;R:R1;R:R2;R:R3;R:R1;|R1' then
            Error('got %1', Got);
    end;

    [Test]
    procedure HostGetTwice_OpenView()
    var
        H: TestPage "NB HMP Host Twice";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Got := Log.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        KeepsMainsRefusal(Got);
    end;

    [Test]
    procedure HostGet_DatabasePart_OpenView()
    var
        Row: Record "NB HMP Row";
        H: TestPage "NB HMP Host Db Part";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        Log.InsertRows(Row);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Got := Log.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        KeepsMainsRefusal(Got);
    end;

    [Test]
    procedure HostGet_DatabaseHostWithoutOnOpenPage_OpenView()
    var
        Row: Record "NB HMP Row";
        H: TestPage "NB HMP Db Host";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        Row."No." := 'H';
        Row.Insert();
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Got := Log.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        KeepsMainsRefusal(Got);
    end;

    // R1 to R4, the Get onto R2: a view of four rows is not measured.
    [Test]
    procedure HostGet_FourRows_SecondRow_OpenView()
    var
        H: TestPage "NB HMP Host Get";
        Got: Text;
    begin
        Initialize(Mode::FourRowsFirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Got := Log.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        KeepsMainsRefusal(Got);
    end;

    // R1 to R4, the Get onto R3: a view of four rows is not measured.
    [Test]
    procedure HostGet_FourRows_ThirdRow_OpenView()
    var
        H: TestPage "NB HMP Host Third";
        Got: Text;
    begin
        Initialize(Mode::FourRowsFirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Got := Log.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        KeepsMainsRefusal(Got);
    end;

    // The Get finds R1, the row OnOpenPage left: Rec did not move, and main reads from R1 (main's answer).
    [Test]
    procedure HostGetBackOntoOpenRow_OpenView()
    var
        H: TestPage "NB HMP Host First";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Got := Log.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        CheckAroundFirstFind(Got, 'P:R1=Yes;F:', '=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;|R1');
    end;
}
