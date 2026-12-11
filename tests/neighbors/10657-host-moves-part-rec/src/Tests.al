// Each test opens and closes its host once first, as the probe's cell does, then checks the log of the second open and the
// row the part shows. The measured shapes check BC's log after the part's first OnFindRecord (its Which is al-runner issue
// 10481's, not this change's) and BC's row; every neighbor expects main's answer.
codeunit 79770 "NB HMP Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB HMP Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;
        OfcLog: Codeunit "NB HMP OFC Log";
        OfcMode: Option FirstRow,CopyNoShare,CopyNoShareSecond,FourRows;

    local procedure Initialize(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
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

    // Corpus PR 2141 HostMovesPartToThird_OpenView_PartFirstRow under other names: the Get onto R3 of three rows.
    [Test]
    procedure OfcHostGetThird_OpenView_Measured()
    var
        H: TestPage "NB HMP OFC Host Third";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        OfcLog.Clear();
        OfcLog.SetMode(OfcMode::FirstRow);
        H.OpenView();
        H.Close();
        OfcLog.Clear();
        H.OpenView();
        Got := OfcLog.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        CheckAroundFirstFind(Got, 'P:R3=Yes;R:R1;F:', '=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;|R1');
    end;

    // Corpus PR 2141 HostMovesPartToSecond_OpenView_PartFirstRow_FourRows: the Get onto R2 of four rows.
    [Test]
    procedure OfcHostGetSecond_FourRows_OpenView_Measured()
    var
        H: TestPage "NB HMP OFC Host Second";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        OfcLog.Clear();
        OfcLog.SetMode(OfcMode::FourRows);
        H.OpenView();
        H.Close();
        OfcLog.Clear();
        H.OpenView();
        Got := OfcLog.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        CheckAroundFirstFind(Got, 'P:R2=Yes;R:R1;F:', '=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=1;R:R4;N:1=0;R:R1;N:-1=0;|R1');
    end;

    // Corpus PR 2141 HostMovesPartToThird_OpenView_PartFirstRow_FourRows: the Get onto R3 of four rows.
    [Test]
    procedure OfcHostGetThird_FourRows_OpenView_Measured()
    var
        H: TestPage "NB HMP OFC Host Third";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        OfcLog.Clear();
        OfcLog.SetMode(OfcMode::FourRows);
        H.OpenView();
        H.Close();
        OfcLog.Clear();
        H.OpenView();
        Got := OfcLog.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        CheckAroundFirstFind(Got, 'P:R3=Yes;R:R1;F:', '=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=1;R:R4;N:1=0;R:R1;N:-1=0;|R1');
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

    // The log in mode SecondRow: the part's OnOpenPage left Rec on R2 (by Get), and the Get moves it to R3.
    [Test]
    procedure HostGet_PartOpenedOnSecondRow()
    var
        H: TestPage "NB HMP Host Third";
        Got: Text;
    begin
        Initialize(Mode::SecondRow);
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

    // R1 to R4 (the log's Fill inserts R4 too), the Get onto R2: not measured.
    [Test]
    procedure HostGet_FourRows_SecondRow_OpenView()
    var
        Log4: Codeunit "NB HMP Log4";
        H: TestPage "NB HMP Host4 Second";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        Log4.SetMode(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log4.Clear();
        H.OpenView();
        Got := Log4.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        KeepsMainsRefusal(Got);
    end;

    // R1 to R4, the Get onto R3: not measured.
    [Test]
    procedure HostGet_FourRows_ThirdRow_OpenView()
    var
        Log4: Codeunit "NB HMP Log4";
        H: TestPage "NB HMP Host4 Third";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        Log4.SetMode(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log4.Clear();
        H.OpenView();
        Got := Log4.Dump() + '|' + H.Lines.NoCtl.Value();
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

    // The log in mode GetFirst: the part's OnOpenPage left Rec on R1 by Get, not by FindFirst.
    [Test]
    procedure HostGet_LogModeGetFirst_OpenView()
    var
        H: TestPage "NB HMP Host Get";
        Got: Text;
    begin
        Initialize(Mode::GetFirst);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Got := Log.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        KeepsMainsRefusal(Got);
    end;

    // The part's OnAfterGetRecord also writes a field of Rec.
    [Test]
    procedure HostGet_PartAfterGetRecordWrites_OpenView()
    var
        H: TestPage "NB HMP Host AGR Writes";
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

    // The part's OnFindRecord answers false.
    [Test]
    procedure HostGet_PartFindRecordFalse_OpenView()
    var
        H: TestPage "NB HMP Host Find False";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Got := Log.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        // Main's answer: the part shows no row.
        CheckAroundFirstFind(Got, 'P:R2=Yes;F:', '=Yes;|');
    end;

    // The part's OnNextRecord answers 0.
    [Test]
    procedure HostGet_PartNextRecordStops_OpenView()
    var
        H: TestPage "NB HMP Host Next Stops";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Got := Log.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        // Main's answer: the read starts at R2, where the procedure left Rec.
        CheckAroundFirstFind(Got, 'P:R2=Yes;F:', '=Yes;R:R2;N:1=1;N:-1=-1;|R2');
    end;

    // The part's OnOpenPage also modifies the row it left Rec on.
    [Test]
    procedure HostGet_PartOpenPageModifies_OpenView()
    var
        H: TestPage "NB HMP Host Open Modify";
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

    // The part control has Visible = false.
    [Test]
    procedure HostGet_HiddenPart_OpenView()
    var
        H: TestPage "NB HMP Host Hidden";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Got := Log.Dump();
        H.Close();
        // Main's answer: the hidden part has read no row when the host's procedure runs, and the Get finds nothing.
        if Got <> 'P:R2=No;' then
            Error('got %1', Got);
    end;

    // The host has Editable = false.
    [Test]
    procedure HostGet_HostNotEditable_OpenView()
    var
        H: TestPage "NB HMP Host Not Editable";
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

    // The table has an OnModify trigger; the rest is the cell's, over that table and its own log.
    [Test]
    procedure HostGet_TableWithTrigger_OpenView()
    var
        TrigLog: Codeunit "NB HMP Trig Log";
        H: TestPage "NB HMP Host Trig";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        TrigLog.SetMode(Mode::FirstRow);
        H.OpenView();
        H.Close();
        TrigLog.Clear();
        H.OpenView();
        Got := TrigLog.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        KeepsMainsRefusal(Got);
    end;

    // The Get onto R4, the last of four rows: not measured.
    [Test]
    procedure OfcHostGetFourth_FourRows_OpenView()
    var
        H: TestPage "NB HMP OFC Host Fourth";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        OfcLog.Clear();
        OfcLog.SetMode(OfcMode::FourRows);
        H.OpenView();
        H.Close();
        OfcLog.Clear();
        H.OpenView();
        Got := OfcLog.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        KeepsMainsRefusal(Got);
    end;

    // The log in mode CopyNoShare (Rec on R1 by a non-sharing Copy): not measured with a host move.
    [Test]
    procedure OfcHostGetSecond_CopyNoShare_OpenView()
    var
        H: TestPage "NB HMP OFC Host Second";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        OfcLog.Clear();
        OfcLog.SetMode(OfcMode::CopyNoShare);
        H.OpenView();
        H.Close();
        OfcLog.Clear();
        H.OpenView();
        Got := OfcLog.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        KeepsMainsRefusal(Got);
    end;

    // The log's Find takes the record by value (the cell's: var).
    [Test]
    procedure HostGet_LogFindByValue_OpenView()
    var
        ValLog: Codeunit "NB HMP Log Find Val";
        H: TestPage "NB HMP Host Find Val";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        ValLog.Clear();
        ValLog.SetMode(Mode::FirstRow);
        H.OpenView();
        H.Close();
        ValLog.Clear();
        H.OpenView();
        Got := ValLog.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        // Main's answer: the find runs on a copy, and the part's Rec stays where the procedure left it.
        CheckAroundFirstFind(Got, 'P:R2=Yes;F:', '=No;|');
    end;

    // The log's Next takes the record by value (the cell's: var).
    [Test]
    procedure HostGet_LogNextByValue_OpenView()
    var
        ValLog: Codeunit "NB HMP Log Next Val";
        H: TestPage "NB HMP Host Next Val";
        Got: Text;
    begin
        Initialize(Mode::FirstRow);
        ValLog.Clear();
        ValLog.SetMode(Mode::FirstRow);
        H.OpenView();
        H.Close();
        ValLog.Clear();
        H.OpenView();
        Got := ValLog.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        // Main's answer: the read starts at R2, and the steps run on a copy.
        CheckAroundFirstFind(Got, 'P:R2=Yes;F:', '=Yes;R:R2;N:1=0;N:-1=0;|R2');
    end;
}
