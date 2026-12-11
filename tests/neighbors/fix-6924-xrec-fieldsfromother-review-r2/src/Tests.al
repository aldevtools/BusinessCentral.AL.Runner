// Neighbor tests of runner PR 10478 review round 2 (al-runner issue 6924): a table procedure called on Rec, the same unqualified from a
// local procedure of the extension, the OnValidate of a Validate and xRec.GetFilters() after SetRange, each run in ONE of the
// extension's OnBeforeInsert, OnAfterInsert, OnBeforeDelete and OnAfterDelete after a whole-record write (Rec := a normal record in the
// OnValidate of Kind). Each test asserts the log lines the probe cell of the same name measures (corpus PR 2047, codeunit "LT XWT Tests").

codeunit 52170 "NR2 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "XA NR2 Log";

    local procedure Initialize()
    var
        Row: Record "XA NR2 Line";
    begin
        Row.DeleteAll(false);
        Log.Reset();
        Log.SetMode('');
    end;

    local procedure Check(Expected: Text)
    begin
        if Log.All() <> Expected then
            Error('LOG: %1', Log.All());
    end;

    [Test]
    procedure TableProcFromExtTrigger_BeforeInsert_AssignNormal_Init()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('PROC@B.BI');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BI proc=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||' +
            'D2|| ; B.AI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2' +
            '||||D2|| x=2||||D2|| v=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');
    end;

    [Test]
    procedure TableProcFromExtTrigger_BeforeInsert_AssignNormal_NoReset()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('PROC@B.BI');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.BI proc=2|N||NO-N|D2|EXTR' +
            'A| ; B.I r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AI r=2|N||NO-N|D2|EXT' +
            'RA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.BD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v' +
            '=2|N||NO-N|D2|EXTRA| ; B.D r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AD ' +
            'r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; ');
    end;

    [Test]
    procedure TableProcFromExtTrigger_AfterInsert_AssignNormal_Init()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('PROC@B.AI');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.AI proc=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2' +
            '||||D2|| x=2||||D2|| v=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');
    end;

    [Test]
    procedure TableProcFromExtTrigger_AfterInsert_AssignNormal_NoReset()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('PROC@B.AI');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.I r=2|N||NO-N|D2|EXTRA| x' +
            '=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N|' +
            '|NO-N|D2|EXTRA| ; B.AI proc=2|N||NO-N|D2|EXTRA| ; B.BD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v' +
            '=2|N||NO-N|D2|EXTRA| ; B.D r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AD ' +
            'r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; ');
    end;

    [Test]
    procedure TableProcFromExtTrigger_BeforeDelete_AssignNormal_Init()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('PROC@B.BD');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BD proc=2||||D2|| ; B.D r=2' +
            '||||D2|| x=2||||D2|| v=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');
    end;

    [Test]
    procedure TableProcFromExtTrigger_BeforeDelete_AssignNormal_NoReset()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('PROC@B.BD');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.I r=2|N||NO-N|D2|EXTRA| x' +
            '=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N|' +
            '|NO-N|D2|EXTRA| ; B.BD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.BD proc' +
            '=2|N||NO-N|D2|EXTRA| ; B.D r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AD ' +
            'r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; ');
    end;

    [Test]
    procedure TableProcFromExtTrigger_AfterDelete_AssignNormal_Init()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('PROC@B.AD');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AD proc=2||||D2|| ; ');
    end;

    [Test]
    procedure TableProcFromExtTrigger_AfterDelete_AssignNormal_NoReset()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('PROC@B.AD');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.I r=2|N||NO-N|D2|EXTRA| x' +
            '=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N|' +
            '|NO-N|D2|EXTRA| ; B.BD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.D r=2|N' +
            '||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-' +
            'N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AD proc=2|N||NO-N|D2|EXTRA| ; ');
    end;

    [Test]
    procedure TableProcFromLocalProcOfExt_BeforeInsert_AssignNormal_Init()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('LPROC@B.BI');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BI lproc=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2|||' +
            '|D2|| ; B.AI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=' +
            '2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');
    end;

    [Test]
    procedure TableProcFromLocalProcOfExt_BeforeInsert_AssignNormal_NoReset()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('LPROC@B.BI');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.BI lproc=2|N||NO-N|D2|EXT' +
            'RA| ; B.I r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AI r=2|N||NO-N|D2|EX' +
            'TRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.BD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| ' +
            'v=2|N||NO-N|D2|EXTRA| ; B.D r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AD' +
            ' r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; ');
    end;

    [Test]
    procedure TableProcFromLocalProcOfExt_AfterInsert_AssignNormal_Init()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('LPROC@B.AI');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.AI lproc=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=' +
            '2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');
    end;

    [Test]
    procedure TableProcFromLocalProcOfExt_AfterInsert_AssignNormal_NoReset()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('LPROC@B.AI');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.I r=2|N||NO-N|D2|EXTRA| x' +
            '=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N|' +
            '|NO-N|D2|EXTRA| ; B.AI lproc=2|N||NO-N|D2|EXTRA| ; B.BD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| ' +
            'v=2|N||NO-N|D2|EXTRA| ; B.D r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AD' +
            ' r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; ');
    end;

    [Test]
    procedure TableProcFromLocalProcOfExt_BeforeDelete_AssignNormal_Init()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('LPROC@B.BD');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BD lproc=2||||D2|| ; B.D r=' +
            '2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');
    end;

    [Test]
    procedure TableProcFromLocalProcOfExt_BeforeDelete_AssignNormal_NoReset()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('LPROC@B.BD');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.I r=2|N||NO-N|D2|EXTRA| x' +
            '=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N|' +
            '|NO-N|D2|EXTRA| ; B.BD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.BD lpro' +
            'c=2|N||NO-N|D2|EXTRA| ; B.D r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AD' +
            ' r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; ');
    end;

    [Test]
    procedure TableProcFromLocalProcOfExt_AfterDelete_AssignNormal_Init()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('LPROC@B.AD');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AD lproc=2||||D2|| ; ');
    end;

    [Test]
    procedure TableProcFromLocalProcOfExt_AfterDelete_AssignNormal_NoReset()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('LPROC@B.AD');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.I r=2|N||NO-N|D2|EXTRA| x' +
            '=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N|' +
            '|NO-N|D2|EXTRA| ; B.BD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.D r=2|N' +
            '||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-' +
            'N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AD lproc=2|N||NO-N|D2|EXTRA| ; ');
    end;

    [Test]
    procedure ValidateInExtTrigger_BeforeInsert_AssignNormal_Init()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('VAL@B.BI');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; A.V r=2||||D2||A1 x=2||||D2|| ; B.I r=2||||D2||A1 x=2||||' +
            'D2|| v=2||||D2|| ; B.AI r=2||||D2||A1 x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2||A1 x=2||||D2||A1 v=2' +
            '||||D2||A1 ; B.D r=2||||D2||A1 x=2||||D2||A1 v=2||||D2||A1 ; B.AD r=2||||D2||A1 x=2||||D2||A1 v=2|||' +
            '|D2||A1 ; ');
    end;

    [Test]
    procedure ValidateInExtTrigger_BeforeInsert_AssignNormal_NoReset()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('VAL@B.BI');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; A.V r=2|N||NO-N|D2|EXTRA|A1' +
            ' x=2|N||NO-N|D2|EXTRA| ; B.I r=2|N||NO-N|D2|EXTRA|A1 x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B' +
            '.AI r=2|N||NO-N|D2|EXTRA|A1 x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.BD r=2|N||NO-N|D2|EXTRA|' +
            'A1 x=2|N||NO-N|D2|EXTRA|A1 v=2|N||NO-N|D2|EXTRA|A1 ; B.D r=2|N||NO-N|D2|EXTRA|A1 x=2|N||NO-N|D2|EXTR' +
            'A|A1 v=2|N||NO-N|D2|EXTRA|A1 ; B.AD r=2|N||NO-N|D2|EXTRA|A1 x=2|N||NO-N|D2|EXTRA|A1 v=2|N||NO-N|D2|E' +
            'XTRA|A1 ; ');
    end;

    [Test]
    procedure ValidateInExtTrigger_AfterInsert_AssignNormal_Init()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('VAL@B.AI');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; A.V r=2||||D2||A1 x=2||||D2|| ; B.BD r=2||||D2||A1 x=2||||D2||A1 v=2||||' +
            'D2||A1 ; B.D r=2||||D2||A1 x=2||||D2||A1 v=2||||D2||A1 ; B.AD r=2||||D2||A1 x=2||||D2||A1 v=2||||D2|' +
            '|A1 ; ');
    end;

    [Test]
    procedure ValidateInExtTrigger_AfterInsert_AssignNormal_NoReset()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('VAL@B.AI');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.I r=2|N||NO-N|D2|EXTRA| x' +
            '=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N|' +
            '|NO-N|D2|EXTRA| ; A.V r=2|N||NO-N|D2|EXTRA|A1 x=2|N||NO-N|D2|EXTRA| ; B.BD r=2|N||NO-N|D2|EXTRA|A1 x' +
            '=2|N||NO-N|D2|EXTRA|A1 v=2|N||NO-N|D2|EXTRA|A1 ; B.D r=2|N||NO-N|D2|EXTRA|A1 x=2|N||NO-N|D2|EXTRA|A1' +
            ' v=2|N||NO-N|D2|EXTRA|A1 ; B.AD r=2|N||NO-N|D2|EXTRA|A1 x=2|N||NO-N|D2|EXTRA|A1 v=2|N||NO-N|D2|EXTRA' +
            '|A1 ; ');
    end;

    [Test]
    procedure ValidateInExtTrigger_BeforeDelete_AssignNormal_Init()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('VAL@B.BD');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; A.V r=2||||D2||A1 x=2||||D2||' +
            ' ; B.D r=2||||D2||A1 x=2||||D2|| v=2||||D2|| ; B.AD r=2||||D2||A1 x=2||||D2|| v=2||||D2|| ; ');
    end;

    [Test]
    procedure ValidateInExtTrigger_BeforeDelete_AssignNormal_NoReset()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('VAL@B.BD');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.I r=2|N||NO-N|D2|EXTRA| x' +
            '=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N|' +
            '|NO-N|D2|EXTRA| ; B.BD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; A.V r=2|N' +
            '||NO-N|D2|EXTRA|A1 x=2|N||NO-N|D2|EXTRA| ; B.D r=2|N||NO-N|D2|EXTRA|A1 x=2|N||NO-N|D2|EXTRA| v=2|N||' +
            'NO-N|D2|EXTRA| ; B.AD r=2|N||NO-N|D2|EXTRA|A1 x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; ');
    end;

    [Test]
    procedure ValidateInExtTrigger_AfterDelete_AssignNormal_Init()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('VAL@B.AD');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; A.V r=2||||D2||A1 x=2||||D2|| ; ');
    end;

    [Test]
    procedure ValidateInExtTrigger_AfterDelete_AssignNormal_NoReset()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('VAL@B.AD');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.I r=2|N||NO-N|D2|EXTRA| x' +
            '=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N|' +
            '|NO-N|D2|EXTRA| ; B.BD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.D r=2|N' +
            '||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-' +
            'N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; A.V r=2|N||NO-N|D2|EXTRA|A1 x=2|N||NO-N|D2|EXTRA| ; ');
    end;

    [Test]
    procedure ViewFollowsRec_BeforeInsert_AssignNormal_Init()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('FILT@B.BI');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BI set rf=Description: F xf=Description: F ; B.BI unset' +
            ' rf= xf= ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BD' +
            ' r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AD r=2||||D2|| x=' +
            '2||||D2|| v=2||||D2|| ; ');
    end;

    [Test]
    procedure ViewFollowsRec_BeforeInsert_AssignNormal_NoReset()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('FILT@B.BI');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.BI set rf=Description: F ' +
            'xf=Description: F ; B.BI unset rf= xf= ; B.I r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N' +
            '|D2|EXTRA| ; B.AI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.BD r=2|N||NO' +
            '-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.D r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|' +
            'EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA' +
            '| ; ');
    end;

    [Test]
    procedure ViewFollowsRec_AfterInsert_AssignNormal_Init()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('FILT@B.AI');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.AI set rf=Description: F xf=Description: F ; B.AI unset rf= xf= ; B.BD' +
            ' r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AD r=2||||D2|| x=' +
            '2||||D2|| v=2||||D2|| ; ');
    end;

    [Test]
    procedure ViewFollowsRec_AfterInsert_AssignNormal_NoReset()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('FILT@B.AI');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.I r=2|N||NO-N|D2|EXTRA| x' +
            '=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N|' +
            '|NO-N|D2|EXTRA| ; B.AI set rf=Description: F xf=Description: F ; B.AI unset rf= xf= ; B.BD r=2|N||NO' +
            '-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.D r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|' +
            'EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA' +
            '| ; ');
    end;

    [Test]
    procedure ViewFollowsRec_BeforeDelete_AssignNormal_Init()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('FILT@B.BD');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BD set rf=Description: F xf' +
            '=Description: F ; B.BD unset rf= xf= ; B.D r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AD r=2||||D2|| x=' +
            '2||||D2|| v=2||||D2|| ; ');
    end;

    [Test]
    procedure ViewFollowsRec_BeforeDelete_AssignNormal_NoReset()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('FILT@B.BD');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.I r=2|N||NO-N|D2|EXTRA| x' +
            '=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N|' +
            '|NO-N|D2|EXTRA| ; B.BD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.BD set ' +
            'rf=Description: F xf=Description: F ; B.BD unset rf= xf= ; B.D r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|' +
            'EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA' +
            '| ; ');
    end;

    [Test]
    procedure ViewFollowsRec_AfterDelete_AssignNormal_Init()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('FILT@B.AD');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AD set rf=Description: F xf=Description: F' +
            ' ; B.AD unset rf= xf= ; ');
    end;

    [Test]
    procedure ViewFollowsRec_AfterDelete_AssignNormal_NoReset()
    var
        R: Record "XA NR2 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('FILT@B.AD');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.I r=2|N||NO-N|D2|EXTRA| x' +
            '=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N|' +
            '|NO-N|D2|EXTRA| ; B.BD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.D r=2|N' +
            '||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-' +
            'N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AD set rf=Description: F xf=Description: F ; B.AD unset rf= xf' +
            '= ; ');
    end;
}
