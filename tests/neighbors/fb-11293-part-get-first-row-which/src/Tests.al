// The measured shapes check BC's log: corpus PR 2620 FirstOpen_HostMovesPartToFirst (the first test, one open) and corpus
// PR 2141 HostMovesPartToFirst_OpenView_PartFirstRow and _FourRows (each opens and closes its host once first, as the
// probe's cell does, then checks the whole log of the second open and the row the part shows). Every neighbor expects
// main's answer.
codeunit 79770 "NB HMP Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB HMP Log";
        OfcLog: Codeunit "NB HMP OFC Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;
        OfcMode: Option FirstRow,CopyNoShare,CopyNoShareSecond,FourRows;

    local procedure Initialize()
    var
        Row: Record "NB HMP Row";
    begin
        Row.DeleteAll();
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        OfcLog.Clear();
    end;

    local procedure CheckLog(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1', Got);
    end;

    // Opened once, before any other test opens this host (corpus PR 2620 FirstOpen_HostMovesPartToFirst): keep this test first.
    [Test]
    procedure OfcHostGetFirst_FirstOpen_Measured()
    var
        H: TestPage "NB HMP OFC Host First";
        Got: Text;
    begin
        Initialize();
        OfcLog.SetMode(OfcMode::FirstRow);
        H.OpenView();
        Got := OfcLog.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        CheckLog(Got, 'P:R1=Yes;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;|R1');
    end;

    [Test]
    procedure OfcHostGetFirst_OpenView_Measured()
    var
        H: TestPage "NB HMP OFC Host First";
        Got: Text;
    begin
        Initialize();
        OfcLog.SetMode(OfcMode::FirstRow);
        H.OpenView();
        H.Close();
        OfcLog.Clear();
        H.OpenView();
        Got := OfcLog.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        CheckLog(Got, 'P:R1=Yes;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;|R1');
    end;

    [Test]
    procedure OfcHostGetFirst_FourRows_OpenView_Measured()
    var
        H: TestPage "NB HMP OFC Host First";
        Got: Text;
    begin
        Initialize();
        OfcLog.SetMode(OfcMode::FourRows);
        H.OpenView();
        H.Close();
        OfcLog.Clear();
        H.OpenView();
        Got := OfcLog.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        CheckLog(Got, 'P:R1=Yes;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=1;R:R4;N:1=0;R:R1;N:-1=0;|R1');
    end;

    // The Get finds nothing, so Rec stays on R1 as after the measured Get: not measured.
    [Test]
    procedure OfcHostGetMissing_OpenView()
    var
        H: TestPage "NB HMP OFC Host Missing";
        Got: Text;
    begin
        Initialize();
        OfcLog.SetMode(OfcMode::FirstRow);
        H.OpenView();
        H.Close();
        OfcLog.Clear();
        H.OpenView();
        Got := OfcLog.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        CheckLog(Got, 'P:R9=No;F:=><=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;|R1');
    end;

    // The host opened for edit: not measured.
    [Test]
    procedure OfcHostGetFirst_OpenEdit()
    var
        H: TestPage "NB HMP OFC Host First";
        Got: Text;
    begin
        Initialize();
        OfcLog.SetMode(OfcMode::FirstRow);
        H.OpenEdit();
        H.Close();
        OfcLog.Clear();
        H.OpenEdit();
        Got := OfcLog.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        CheckLog(Got, 'P:R1=Yes;F:=><=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;|R1');
    end;

    // The log in mode CopyNoShare: not measured with a host move.
    [Test]
    procedure OfcHostGetFirst_CopyNoShare_OpenView()
    var
        H: TestPage "NB HMP OFC Host First";
        Got: Text;
    begin
        Initialize();
        OfcLog.SetMode(OfcMode::CopyNoShare);
        H.OpenView();
        H.Close();
        OfcLog.Clear();
        H.OpenView();
        Got := OfcLog.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        CheckLog(Got, 'P:R1=Yes;F:=><=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;|R1');
    end;

    // The same Get under corpus PR 2072's log, which no cell measured onto the first row.
    [Test]
    procedure HostGetFirst_OpenView()
    var
        H: TestPage "NB HMP Host First";
        Got: Text;
    begin
        Initialize();
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Got := Log.Dump() + '|' + H.Lines.NoCtl.Value();
        H.Close();
        CheckLog(Got, 'P:R1=Yes;F:=><=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;|R1');
    end;
}
