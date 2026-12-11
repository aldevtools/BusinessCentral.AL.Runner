// Neighbor tests of runner PR 10478 fix round 1 (al-runner issue 6924): the readers of xRec after a whole-record write that the
// probe "LT XWR Tests" measures, and the shapes next to them. A test with a Check line asserts the values of that probe; the
// others only run the statements.

codeunit 52170 "NR1 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "XA NR1 Log";

    local procedure Initialize()
    var
        Row: Record "XA NR1 Line";
        RowM: Record "XA NR1 Line M";
    begin
        Row.DeleteAll(false);
        RowM.DeleteAll(false);
        Log.Reset();
        Log.SetMode('');
    end;

    local procedure Check(Expected: Text)
    begin
        if Log.All() <> Expected then
            Error('LOG: %1', Log.All());
    end;

    local procedure InsertDeleteByValue(R: Record "XA NR1 Line"; ResetFirst: Boolean)
    begin
        if ResetFirst then
            R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
    end;

    [Test]
    procedure ExtOnBeforeAfterTriggers_AssignTemp_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'T');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure ExtOnBeforeAfterTriggers_AssignTemp_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'T');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Check('B.BI r=2|T||NO-T|D2|EXTRA| x=2|T||NO-T|D2|EXTRA| v=2|T||NO-T|D2|EXTRA| ; B.I r=2|T||NO-T|D2|EXTRA| x' +
            '=2|T||NO-T|D2|EXTRA| v=2|T||NO-T|D2|EXTRA| ; B.AI r=2|T||NO-T|D2|EXTRA| x=2|T||NO-T|D2|EXTRA| v=2|T|' +
            '|NO-T|D2|EXTRA| ; B.BD r=2|T||NO-T|D2|EXTRA| x=2|T||NO-T|D2|EXTRA| v=2|T||NO-T|D2|EXTRA| ; B.D r=2|T' +
            '||NO-T|D2|EXTRA| x=2|T||NO-T|D2|EXTRA| v=2|T||NO-T|D2|EXTRA| ; B.AD r=2|T||NO-T|D2|EXTRA| x=2|T||NO-' +
            'T|D2|EXTRA| v=2|T||NO-T|D2|EXTRA| ; ');

    end;

    [Test]
    procedure ExtOnBeforeAfterTriggers_AssignNormal_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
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
        R.Insert(true);
        R.Delete(true);
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure ExtOnBeforeAfterTriggers_AssignNormal_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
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
        R.Insert(true);
        R.Delete(true);
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.I r=2|N||NO-N|D2|EXTRA| x' +
            '=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N|' +
            '|NO-N|D2|EXTRA| ; B.BD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.D r=2|N' +
            '||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-' +
            'N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; ');

    end;

    [Test]
    procedure ExtOnBeforeAfterTriggers_AssignDirect_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        Other.Get(1);
        Other.Kind := 'D';
        Other."No." := 'NO-D';
        Other.Extra := 'EXTRA';
        R := Other;
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure ExtOnBeforeAfterTriggers_AssignDirect_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        Other.Get(1);
        Other.Kind := 'D';
        Other."No." := 'NO-D';
        Other.Extra := 'EXTRA';
        R := Other;
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Check('B.BI r=2|D||NO-D|D2|EXTRA| x=2|D||NO-D|D2|EXTRA| v=2|D||NO-D|D2|EXTRA| ; B.I r=2|D||NO-D|D2|EXTRA| x' +
            '=2|D||NO-D|D2|EXTRA| v=2|D||NO-D|D2|EXTRA| ; B.AI r=2|D||NO-D|D2|EXTRA| x=2|D||NO-D|D2|EXTRA| v=2|D|' +
            '|NO-D|D2|EXTRA| ; B.BD r=2|D||NO-D|D2|EXTRA| x=2|D||NO-D|D2|EXTRA| v=2|D||NO-D|D2|EXTRA| ; B.D r=2|D' +
            '||NO-D|D2|EXTRA| x=2|D||NO-D|D2|EXTRA| v=2|D||NO-D|D2|EXTRA| ; B.AD r=2|D||NO-D|D2|EXTRA| x=2|D||NO-' +
            'D|D2|EXTRA| v=2|D||NO-D|D2|EXTRA| ; ');

    end;

    [Test]
    procedure ExtOnBeforeAfterTriggers_AssignVariant_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'V');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure ExtOnBeforeAfterTriggers_AssignVariant_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'V');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Check('B.BI r=2|V||NO-V|D2|EXTRA| x=2|V||NO-V|D2|EXTRA| v=2|V||NO-V|D2|EXTRA| ; B.I r=2|V||NO-V|D2|EXTRA| x' +
            '=2|V||NO-V|D2|EXTRA| v=2|V||NO-V|D2|EXTRA| ; B.AI r=2|V||NO-V|D2|EXTRA| x=2|V||NO-V|D2|EXTRA| v=2|V|' +
            '|NO-V|D2|EXTRA| ; B.BD r=2|V||NO-V|D2|EXTRA| x=2|V||NO-V|D2|EXTRA| v=2|V||NO-V|D2|EXTRA| ; B.D r=2|V' +
            '||NO-V|D2|EXTRA| x=2|V||NO-V|D2|EXTRA| v=2|V||NO-V|D2|EXTRA| ; B.AD r=2|V||NO-V|D2|EXTRA| x=2|V||NO-' +
            'V|D2|EXTRA| v=2|V||NO-V|D2|EXTRA| ; ');

    end;

    [Test]
    procedure ExtOnBeforeAfterTriggers_SetTableSub_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'S');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure ExtOnBeforeAfterTriggers_SetTableSub_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'S');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Check('B.BI r=2|S||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.I r=2|S||NO-S|D2|EXTRA| x' +
            '=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.AI r=2|S||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S|' +
            '|NO-S|D2|EXTRA| ; B.BD r=2|S||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.D r=2|S' +
            '||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.AD r=2|S||NO-S|D2|EXTRA| x=2|S||NO-' +
            'S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; ');

    end;

    [Test]
    procedure ExtOnBeforeAfterTriggers_TransferInto_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'F');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure ExtOnBeforeAfterTriggers_TransferInto_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'F');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Check('B.BI r=2|F||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.I r=2|F||NO-F|D2|EXTRA| x' +
            '=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.AI r=2|F||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F|' +
            '|NO-F|D2|EXTRA| ; B.BD r=2|F||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.D r=2|F' +
            '||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.AD r=2|F||NO-F|D2|EXTRA| x=2|F||NO-' +
            'F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; ');

    end;

    [Test]
    procedure ExtOnBeforeAfterTriggers_PlainValidate_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Plain, 'P');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure ExtOnBeforeAfterTriggers_PlainValidate_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Plain, 'P');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Check('B.BI r=2||P|NO-P|D2|EXTRA| x=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; B.I r=2||P|NO-P|D2|EXTRA| x' +
            '=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; B.AI r=2||P|NO-P|D2|EXTRA| x=2||P|NO-P|D2|EXTRA| v=2||P' +
            '|NO-P|D2|EXTRA| ; B.BD r=2||P|NO-P|D2|EXTRA| x=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; B.D r=2||' +
            'P|NO-P|D2|EXTRA| x=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; B.AD r=2||P|NO-P|D2|EXTRA| x=2||P|NO-' +
            'P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; ');

    end;

    [Test]
    procedure TableProcFromExtTrigger_AssignNormal_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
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
        Log.SetMode('PROC');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I proc=2||||D' +
            '2|| ; B.AI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2|' +
            '|||D2|| x=2||||D2|| v=2||||D2|| ; B.D proc=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure TableProcFromExtTrigger_AssignNormal_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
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
        Log.SetMode('PROC');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.I r=2|N||NO-N|D2|EXTRA| x' +
            '=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.I proc=2|N||NO-N|D2|EXTRA| ; B.AI r=2|N||NO-N|D2|EXTR' +
            'A| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.BD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=' +
            '2|N||NO-N|D2|EXTRA| ; B.D r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.D pr' +
            'oc=2|N||NO-N|D2|EXTRA| ; B.AD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; ');

    end;

    [Test]
    procedure TableProcFromExtTrigger_TransferInto_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'F');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('PROC');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I proc=2||||D' +
            '2|| ; B.AI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2|' +
            '|||D2|| x=2||||D2|| v=2||||D2|| ; B.D proc=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure TableProcFromExtTrigger_TransferInto_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'F');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('PROC');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|F||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.I r=2|F||NO-F|D2|EXTRA| x' +
            '=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.I proc=2|F||NO-F|D2|EXTRA| ; B.AI r=2|F||NO-F|D2|EXTR' +
            'A| x=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.BD r=2|F||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=' +
            '2|F||NO-F|D2|EXTRA| ; B.D r=2|F||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.D pr' +
            'oc=2|F||NO-F|D2|EXTRA| ; B.AD r=2|F||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; ');

    end;

    [Test]
    procedure TableProcFromExtTrigger_SetTableSub_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'S');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('PROC');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I proc=2||||D' +
            '2|| ; B.AI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2|' +
            '|||D2|| x=2||||D2|| v=2||||D2|| ; B.D proc=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure TableProcFromExtTrigger_SetTableSub_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'S');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('PROC');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|S||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.I r=2|S||NO-S|D2|EXTRA| x' +
            '=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.I proc=2|S||NO-S|D2|EXTRA| ; B.AI r=2|S||NO-S|D2|EXTR' +
            'A| x=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.BD r=2|S||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=' +
            '2|S||NO-S|D2|EXTRA| ; B.D r=2|S||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.D pr' +
            'oc=2|S||NO-S|D2|EXTRA| ; B.AD r=2|S||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; ');

    end;

    [Test]
    procedure TableProcFromExtTrigger_PlainValidate_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Plain, 'P');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('PROC');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I proc=2||||D' +
            '2|| ; B.AI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2|' +
            '|||D2|| x=2||||D2|| v=2||||D2|| ; B.D proc=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure TableProcFromExtTrigger_PlainValidate_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Plain, 'P');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('PROC');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||P|NO-P|D2|EXTRA| x=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; B.I r=2||P|NO-P|D2|EXTRA| x' +
            '=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; B.I proc=2||P|NO-P|D2|EXTRA| ; B.AI r=2||P|NO-P|D2|EXTR' +
            'A| x=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; B.BD r=2||P|NO-P|D2|EXTRA| x=2||P|NO-P|D2|EXTRA| v=' +
            '2||P|NO-P|D2|EXTRA| ; B.D r=2||P|NO-P|D2|EXTRA| x=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; B.D pr' +
            'oc=2||P|NO-P|D2|EXTRA| ; B.AD r=2||P|NO-P|D2|EXTRA| x=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; ');

    end;

    [Test]
    procedure TableProcFromLocalProcOfExt_AssignNormal_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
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
        Log.SetMode('LPROC');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I lproc=2||||' +
            'D2|| ; B.AI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2' +
            '||||D2|| x=2||||D2|| v=2||||D2|| ; B.D lproc=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure TableProcFromLocalProcOfExt_AssignNormal_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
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
        Log.SetMode('LPROC');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.I r=2|N||NO-N|D2|EXTRA| x' +
            '=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.I lproc=2|N||NO-N|D2|EXTRA| ; B.AI r=2|N||NO-N|D2|EXT' +
            'RA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.BD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v' +
            '=2|N||NO-N|D2|EXTRA| ; B.D r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.D l' +
            'proc=2|N||NO-N|D2|EXTRA| ; B.AD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; ');

    end;

    [Test]
    procedure TableProcFromLocalProcOfExt_TransferInto_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'F');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('LPROC');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I lproc=2||||' +
            'D2|| ; B.AI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2' +
            '||||D2|| x=2||||D2|| v=2||||D2|| ; B.D lproc=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure TableProcFromLocalProcOfExt_TransferInto_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'F');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('LPROC');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|F||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.I r=2|F||NO-F|D2|EXTRA| x' +
            '=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.I lproc=2|F||NO-F|D2|EXTRA| ; B.AI r=2|F||NO-F|D2|EXT' +
            'RA| x=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.BD r=2|F||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v' +
            '=2|F||NO-F|D2|EXTRA| ; B.D r=2|F||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.D l' +
            'proc=2|F||NO-F|D2|EXTRA| ; B.AD r=2|F||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; ');

    end;

    [Test]
    procedure TableProcFromLocalProcOfExt_SetTableSub_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'S');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('LPROC');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I lproc=2||||' +
            'D2|| ; B.AI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2' +
            '||||D2|| x=2||||D2|| v=2||||D2|| ; B.D lproc=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure TableProcFromLocalProcOfExt_SetTableSub_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'S');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('LPROC');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|S||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.I r=2|S||NO-S|D2|EXTRA| x' +
            '=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.I lproc=2|S||NO-S|D2|EXTRA| ; B.AI r=2|S||NO-S|D2|EXT' +
            'RA| x=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.BD r=2|S||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v' +
            '=2|S||NO-S|D2|EXTRA| ; B.D r=2|S||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.D l' +
            'proc=2|S||NO-S|D2|EXTRA| ; B.AD r=2|S||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; ');

    end;

    [Test]
    procedure ValidateInExtTrigger_AssignNormal_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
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
        Log.SetMode('VAL');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; A.V r=2||||D2||' +
            'A1 x=2||||D2|| ; B.AI r=2||||D2||A1 x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2||A1 x=2||||D2||A1 v=2||' +
            '||D2||A1 ; B.D r=2||||D2||A1 x=2||||D2||A1 v=2||||D2||A1 ; A.V r=2||||D2||A1 x=2||||D2||A1 ; B.AD r=' +
            '2||||D2||A1 x=2||||D2||A1 v=2||||D2||A1 ; ');

    end;

    [Test]
    procedure ValidateInExtTrigger_AssignNormal_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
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
        Log.SetMode('VAL');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.I r=2|N||NO-N|D2|EXTRA| x' +
            '=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; A.V r=2|N||NO-N|D2|EXTRA|A1 x=2|N||NO-N|D2|EXTRA| ; B.A' +
            'I r=2|N||NO-N|D2|EXTRA|A1 x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.BD r=2|N||NO-N|D2|EXTRA|A1' +
            ' x=2|N||NO-N|D2|EXTRA|A1 v=2|N||NO-N|D2|EXTRA|A1 ; B.D r=2|N||NO-N|D2|EXTRA|A1 x=2|N||NO-N|D2|EXTRA|' +
            'A1 v=2|N||NO-N|D2|EXTRA|A1 ; A.V r=2|N||NO-N|D2|EXTRA|A1 x=2|N||NO-N|D2|EXTRA|A1 ; B.AD r=2|N||NO-N|' +
            'D2|EXTRA|A1 x=2|N||NO-N|D2|EXTRA|A1 v=2|N||NO-N|D2|EXTRA|A1 ; ');

    end;

    [Test]
    procedure ValidateInExtTrigger_TransferInto_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'F');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('VAL');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; A.V r=2||||D2||' +
            'A1 x=2||||D2|| ; B.AI r=2||||D2||A1 x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2||A1 x=2||||D2||A1 v=2||' +
            '||D2||A1 ; B.D r=2||||D2||A1 x=2||||D2||A1 v=2||||D2||A1 ; A.V r=2||||D2||A1 x=2||||D2||A1 ; B.AD r=' +
            '2||||D2||A1 x=2||||D2||A1 v=2||||D2||A1 ; ');

    end;

    [Test]
    procedure ValidateInExtTrigger_TransferInto_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'F');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('VAL');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|F||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.I r=2|F||NO-F|D2|EXTRA| x' +
            '=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; A.V r=2|F||NO-F|D2|EXTRA|A1 x=2|F||NO-F|D2|EXTRA| ; B.A' +
            'I r=2|F||NO-F|D2|EXTRA|A1 x=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.BD r=2|F||NO-F|D2|EXTRA|A1' +
            ' x=2|F||NO-F|D2|EXTRA|A1 v=2|F||NO-F|D2|EXTRA|A1 ; B.D r=2|F||NO-F|D2|EXTRA|A1 x=2|F||NO-F|D2|EXTRA|' +
            'A1 v=2|F||NO-F|D2|EXTRA|A1 ; A.V r=2|F||NO-F|D2|EXTRA|A1 x=2|F||NO-F|D2|EXTRA|A1 ; B.AD r=2|F||NO-F|' +
            'D2|EXTRA|A1 x=2|F||NO-F|D2|EXTRA|A1 v=2|F||NO-F|D2|EXTRA|A1 ; ');

    end;

    [Test]
    procedure ValidateInExtTrigger_SetTableSub_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'S');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('VAL');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; A.V r=2||||D2||' +
            'A1 x=2||||D2|| ; B.AI r=2||||D2||A1 x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2||A1 x=2||||D2||A1 v=2||' +
            '||D2||A1 ; B.D r=2||||D2||A1 x=2||||D2||A1 v=2||||D2||A1 ; A.V r=2||||D2||A1 x=2||||D2||A1 ; B.AD r=' +
            '2||||D2||A1 x=2||||D2||A1 v=2||||D2||A1 ; ');

    end;

    [Test]
    procedure ValidateInExtTrigger_SetTableSub_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'S');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('VAL');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2|S||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.I r=2|S||NO-S|D2|EXTRA| x' +
            '=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; A.V r=2|S||NO-S|D2|EXTRA|A1 x=2|S||NO-S|D2|EXTRA| ; B.A' +
            'I r=2|S||NO-S|D2|EXTRA|A1 x=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.BD r=2|S||NO-S|D2|EXTRA|A1' +
            ' x=2|S||NO-S|D2|EXTRA|A1 v=2|S||NO-S|D2|EXTRA|A1 ; B.D r=2|S||NO-S|D2|EXTRA|A1 x=2|S||NO-S|D2|EXTRA|' +
            'A1 v=2|S||NO-S|D2|EXTRA|A1 ; A.V r=2|S||NO-S|D2|EXTRA|A1 x=2|S||NO-S|D2|EXTRA|A1 ; B.AD r=2|S||NO-S|' +
            'D2|EXTRA|A1 x=2|S||NO-S|D2|EXTRA|A1 v=2|S||NO-S|D2|EXTRA|A1 ; ');

    end;

    [Test]
    procedure ValidateInExtTrigger_PlainValidate_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Plain, 'P');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('VAL');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; A.V r=2||||D2||' +
            'A1 x=2||||D2|| ; B.AI r=2||||D2||A1 x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2||A1 x=2||||D2||A1 v=2||' +
            '||D2||A1 ; B.D r=2||||D2||A1 x=2||||D2||A1 v=2||||D2||A1 ; A.V r=2||||D2||A1 x=2||||D2||A1 ; B.AD r=' +
            '2||||D2||A1 x=2||||D2||A1 v=2||||D2||A1 ; ');

    end;

    [Test]
    procedure ValidateInExtTrigger_PlainValidate_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Plain, 'P');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('VAL');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||P|NO-P|D2|EXTRA| x=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; B.I r=2||P|NO-P|D2|EXTRA| x' +
            '=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; A.V r=2||P|NO-P|D2|EXTRA|A1 x=2||P|NO-P|D2|EXTRA| ; B.A' +
            'I r=2||P|NO-P|D2|EXTRA|A1 x=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; B.BD r=2||P|NO-P|D2|EXTRA|A1' +
            ' x=2||P|NO-P|D2|EXTRA|A1 v=2||P|NO-P|D2|EXTRA|A1 ; B.D r=2||P|NO-P|D2|EXTRA|A1 x=2||P|NO-P|D2|EXTRA|' +
            'A1 v=2||P|NO-P|D2|EXTRA|A1 ; A.V r=2||P|NO-P|D2|EXTRA|A1 x=2||P|NO-P|D2|EXTRA|A1 ; B.AD r=2||P|NO-P|' +
            'D2|EXTRA|A1 x=2||P|NO-P|D2|EXTRA|A1 v=2||P|NO-P|D2|EXTRA|A1 ; ');

    end;

    [Test]
    procedure ViewFollowsRec_AssignTemp_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'T');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('FILT');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I set rf=Desc' +
            'ription: F xf=Description: F ; B.I unset rf= xf= ; B.AI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BD r' +
            '=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D set rf=Descriptio' +
            'n: F xf=Description: F ; B.D unset rf= xf= ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure ViewFollowsRec_AssignNormal_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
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
        Log.SetMode('FILT');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I set rf=Desc' +
            'ription: F xf=Description: F ; B.I unset rf= xf= ; B.AI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BD r' +
            '=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D set rf=Descriptio' +
            'n: F xf=Description: F ; B.D unset rf= xf= ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure ViewFollowsRec_AssignDirect_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        Other.Get(1);
        Other.Kind := 'D';
        Other."No." := 'NO-D';
        Other.Extra := 'EXTRA';
        R := Other;
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('FILT');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I set rf=Desc' +
            'ription: F xf=Description: F ; B.I unset rf= xf= ; B.AI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BD r' +
            '=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D set rf=Descriptio' +
            'n: F xf=Description: F ; B.D unset rf= xf= ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure ViewFollowsRec_AssignVariant_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'V');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('FILT');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I set rf=Desc' +
            'ription: F xf=Description: F ; B.I unset rf= xf= ; B.AI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BD r' +
            '=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D set rf=Descriptio' +
            'n: F xf=Description: F ; B.D unset rf= xf= ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure ViewFollowsRec_SetTableSub_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'S');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('FILT');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I set rf=Desc' +
            'ription: F xf=Description: F ; B.I unset rf= xf= ; B.AI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BD r' +
            '=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D set rf=Descriptio' +
            'n: F xf=Description: F ; B.D unset rf= xf= ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure ViewFollowsRec_TransferInto_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'F');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('FILT');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I set rf=Desc' +
            'ription: F xf=Description: F ; B.I unset rf= xf= ; B.AI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BD r' +
            '=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D set rf=Descriptio' +
            'n: F xf=Description: F ; B.D unset rf= xf= ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure ViewFollowsRec_PlainValidate_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Plain, 'P');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        Log.SetMode('FILT');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I set rf=Desc' +
            'ription: F xf=Description: F ; B.I unset rf= xf= ; B.AI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.BD r' +
            '=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D set rf=Descriptio' +
            'n: F xf=Description: F ; B.D unset rf= xf= ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure WriterMoved_AssignInSubscriber_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'SA');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure WriterMoved_TransferInCalledProcedure_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'PF');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure WriterMoved_SetTableInOnValidate_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'OS');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure ModifyInExtTrigger_AssignNormal()
    var
        R: Record "XA NR1 Line M";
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
        Log.SetMode('MOD');
        R.Insert(true);
        R.Delete(true);
        Log.SetMode('');
        if Log.All() = '' then
            Error('no trigger ran');

    end;

    [Test]
    procedure ByValueCopyLocal_AssignNormal_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        InsertDeleteByValue(R, true);
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure ByValueCopyCodeunit_AssignNormal_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
        Target: Codeunit "NR1 Copy Target";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        Target.InsertDeleteByValue(R, true);
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure AssignedCopy_AssignNormal_Init()
    var
        R: Record "XA NR1 Line";
        R2: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R2 := R;
        R2.Init();
        R2."Entry No." := 2;
        R2.Description := 'D2';
        Log.Reset();
        R2.Insert(true);
        R2.Delete(true);
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure ByValueCopyLocal_AssignNormal_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        InsertDeleteByValue(R, false);
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.I r=2|N||NO-N|D2|EXTRA| x' +
            '=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N|' +
            '|NO-N|D2|EXTRA| ; B.BD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.D r=2|N' +
            '||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-' +
            'N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; ');

    end;

    [Test]
    procedure ByValueCopyCodeunit_AssignNormal_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
        Target: Codeunit "NR1 Copy Target";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        Target.InsertDeleteByValue(R, false);
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.I r=2|N||NO-N|D2|EXTRA| x' +
            '=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N|' +
            '|NO-N|D2|EXTRA| ; B.BD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.D r=2|N' +
            '||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-' +
            'N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; ');

    end;

    [Test]
    procedure AssignedCopy_AssignNormal_NoReset()
    var
        R: Record "XA NR1 Line";
        R2: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R2 := R;
        R2."Entry No." := 2;
        R2.Description := 'D2';
        Log.Reset();
        R2.Insert(true);
        R2.Delete(true);
        Check('B.BI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.I r=2|N||NO-N|D2|EXTRA| x' +
            '=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AI r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N|' +
            '|NO-N|D2|EXTRA| ; B.BD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.D r=2|N' +
            '||NO-N|D2|EXTRA| x=2|N||NO-N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; B.AD r=2|N||NO-N|D2|EXTRA| x=2|N||NO-' +
            'N|D2|EXTRA| v=2|N||NO-N|D2|EXTRA| ; ');

    end;

    [Test]
    procedure ByValueCopyLocal_TransferInto_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'F');
        InsertDeleteByValue(R, true);
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure ByValueCopyCodeunit_TransferInto_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
        Target: Codeunit "NR1 Copy Target";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'F');
        Target.InsertDeleteByValue(R, true);
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure AssignedCopy_TransferInto_Init()
    var
        R: Record "XA NR1 Line";
        R2: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'F');
        R2 := R;
        R2.Init();
        R2."Entry No." := 2;
        R2.Description := 'D2';
        Log.Reset();
        R2.Insert(true);
        R2.Delete(true);
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure ByValueCopyLocal_TransferInto_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'F');
        InsertDeleteByValue(R, false);
        Check('B.BI r=2|F||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.I r=2|F||NO-F|D2|EXTRA| x' +
            '=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.AI r=2|F||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F|' +
            '|NO-F|D2|EXTRA| ; B.BD r=2|F||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.D r=2|F' +
            '||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.AD r=2|F||NO-F|D2|EXTRA| x=2|F||NO-' +
            'F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; ');

    end;

    [Test]
    procedure ByValueCopyCodeunit_TransferInto_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
        Target: Codeunit "NR1 Copy Target";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'F');
        Target.InsertDeleteByValue(R, false);
        Check('B.BI r=2|F||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.I r=2|F||NO-F|D2|EXTRA| x' +
            '=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.AI r=2|F||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F|' +
            '|NO-F|D2|EXTRA| ; B.BD r=2|F||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.D r=2|F' +
            '||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.AD r=2|F||NO-F|D2|EXTRA| x=2|F||NO-' +
            'F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; ');

    end;

    [Test]
    procedure AssignedCopy_TransferInto_NoReset()
    var
        R: Record "XA NR1 Line";
        R2: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'F');
        R2 := R;
        R2."Entry No." := 2;
        R2.Description := 'D2';
        Log.Reset();
        R2.Insert(true);
        R2.Delete(true);
        Check('B.BI r=2|F||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.I r=2|F||NO-F|D2|EXTRA| x' +
            '=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.AI r=2|F||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F|' +
            '|NO-F|D2|EXTRA| ; B.BD r=2|F||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.D r=2|F' +
            '||NO-F|D2|EXTRA| x=2|F||NO-F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; B.AD r=2|F||NO-F|D2|EXTRA| x=2|F||NO-' +
            'F|D2|EXTRA| v=2|F||NO-F|D2|EXTRA| ; ');

    end;

    [Test]
    procedure ByValueCopyLocal_SetTableSub_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'S');
        InsertDeleteByValue(R, true);
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure ByValueCopyCodeunit_SetTableSub_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
        Target: Codeunit "NR1 Copy Target";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'S');
        Target.InsertDeleteByValue(R, true);
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure AssignedCopy_SetTableSub_Init()
    var
        R: Record "XA NR1 Line";
        R2: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'S');
        R2 := R;
        R2.Init();
        R2."Entry No." := 2;
        R2.Description := 'D2';
        Log.Reset();
        R2.Insert(true);
        R2.Delete(true);
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure ByValueCopyLocal_SetTableSub_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'S');
        InsertDeleteByValue(R, false);
        Check('B.BI r=2|S||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.I r=2|S||NO-S|D2|EXTRA| x' +
            '=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.AI r=2|S||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S|' +
            '|NO-S|D2|EXTRA| ; B.BD r=2|S||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.D r=2|S' +
            '||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.AD r=2|S||NO-S|D2|EXTRA| x=2|S||NO-' +
            'S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; ');

    end;

    [Test]
    procedure ByValueCopyCodeunit_SetTableSub_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
        Target: Codeunit "NR1 Copy Target";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'S');
        Target.InsertDeleteByValue(R, false);
        Check('B.BI r=2|S||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.I r=2|S||NO-S|D2|EXTRA| x' +
            '=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.AI r=2|S||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S|' +
            '|NO-S|D2|EXTRA| ; B.BD r=2|S||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.D r=2|S' +
            '||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.AD r=2|S||NO-S|D2|EXTRA| x=2|S||NO-' +
            'S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; ');

    end;

    [Test]
    procedure AssignedCopy_SetTableSub_NoReset()
    var
        R: Record "XA NR1 Line";
        R2: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'S');
        R2 := R;
        R2."Entry No." := 2;
        R2.Description := 'D2';
        Log.Reset();
        R2.Insert(true);
        R2.Delete(true);
        Check('B.BI r=2|S||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.I r=2|S||NO-S|D2|EXTRA| x' +
            '=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.AI r=2|S||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S|' +
            '|NO-S|D2|EXTRA| ; B.BD r=2|S||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.D r=2|S' +
            '||NO-S|D2|EXTRA| x=2|S||NO-S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; B.AD r=2|S||NO-S|D2|EXTRA| x=2|S||NO-' +
            'S|D2|EXTRA| v=2|S||NO-S|D2|EXTRA| ; ');

    end;

    [Test]
    procedure ByValueCopyLocal_PlainValidate_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Plain, 'P');
        InsertDeleteByValue(R, true);
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure ByValueCopyCodeunit_PlainValidate_Init()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
        Target: Codeunit "NR1 Copy Target";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Plain, 'P');
        Target.InsertDeleteByValue(R, true);
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure AssignedCopy_PlainValidate_Init()
    var
        R: Record "XA NR1 Line";
        R2: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Plain, 'P');
        R2 := R;
        R2.Init();
        R2."Entry No." := 2;
        R2.Description := 'D2';
        Log.Reset();
        R2.Insert(true);
        R2.Delete(true);
        Check('B.BI r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.I r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.AI r=2||||D2|' +
            '| x=2||||D2|| v=2||||D2|| ; B.BD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; B.D r=2||||D2|| x=2||||D2|| v' +
            '=2||||D2|| ; B.AD r=2||||D2|| x=2||||D2|| v=2||||D2|| ; ');

    end;

    [Test]
    procedure ByValueCopyLocal_PlainValidate_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Plain, 'P');
        InsertDeleteByValue(R, false);
        Check('B.BI r=2||P|NO-P|D2|EXTRA| x=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; B.I r=2||P|NO-P|D2|EXTRA| x' +
            '=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; B.AI r=2||P|NO-P|D2|EXTRA| x=2||P|NO-P|D2|EXTRA| v=2||P' +
            '|NO-P|D2|EXTRA| ; B.BD r=2||P|NO-P|D2|EXTRA| x=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; B.D r=2||' +
            'P|NO-P|D2|EXTRA| x=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; B.AD r=2||P|NO-P|D2|EXTRA| x=2||P|NO-' +
            'P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; ');

    end;

    [Test]
    procedure ByValueCopyCodeunit_PlainValidate_NoReset()
    var
        R: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
        Target: Codeunit "NR1 Copy Target";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Plain, 'P');
        Target.InsertDeleteByValue(R, false);
        Check('B.BI r=2||P|NO-P|D2|EXTRA| x=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; B.I r=2||P|NO-P|D2|EXTRA| x' +
            '=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; B.AI r=2||P|NO-P|D2|EXTRA| x=2||P|NO-P|D2|EXTRA| v=2||P' +
            '|NO-P|D2|EXTRA| ; B.BD r=2||P|NO-P|D2|EXTRA| x=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; B.D r=2||' +
            'P|NO-P|D2|EXTRA| x=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; B.AD r=2||P|NO-P|D2|EXTRA| x=2||P|NO-' +
            'P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; ');

    end;

    [Test]
    procedure AssignedCopy_PlainValidate_NoReset()
    var
        R: Record "XA NR1 Line";
        R2: Record "XA NR1 Line";
        Other: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Plain, 'P');
        R2 := R;
        R2."Entry No." := 2;
        R2.Description := 'D2';
        Log.Reset();
        R2.Insert(true);
        R2.Delete(true);
        Check('B.BI r=2||P|NO-P|D2|EXTRA| x=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; B.I r=2||P|NO-P|D2|EXTRA| x' +
            '=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; B.AI r=2||P|NO-P|D2|EXTRA| x=2||P|NO-P|D2|EXTRA| v=2||P' +
            '|NO-P|D2|EXTRA| ; B.BD r=2||P|NO-P|D2|EXTRA| x=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; B.D r=2||' +
            'P|NO-P|D2|EXTRA| x=2||P|NO-P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; B.AD r=2||P|NO-P|D2|EXTRA| x=2||P|NO-' +
            'P|D2|EXTRA| v=2||P|NO-P|D2|EXTRA| ; ');

    end;

    [Test]
    procedure AssignedCopy_TargetFieldWritten()
    var
        R: Record "XA NR1 Line";
        R2: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R2.Extra := 'X';
        R2 := R;
        R2.Init();
        R2."Entry No." := 2;
        R2.Description := 'D2';
        Log.Reset();
        R2.Insert(true);
        R2.Delete(true);
        if Log.All() = '' then
            Error('no trigger ran');

    end;

    [Test]
    procedure AssignedCopy_TargetReadARow()
    var
        R: Record "XA NR1 Line";
        R2: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R2.Get(1);
        R2 := R;
        R2.Init();
        R2."Entry No." := 2;
        R2.Description := 'D2';
        Log.Reset();
        R2.Insert(true);
        R2.Delete(true);
        if Log.All() = '' then
            Error('no trigger ran');

    end;

    [Test]
    procedure AssignedCopy_TargetHasFilter()
    var
        R: Record "XA NR1 Line";
        R2: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R2.SetRange("Entry No.", 1, 5);
        R2 := R;
        R2.Init();
        R2."Entry No." := 2;
        R2.Description := 'D2';
        Log.Reset();
        R2.Insert(true);
        R2.Delete(true);
        if Log.All() = '' then
            Error('no trigger ran');

    end;

    [Test]
    procedure AssignedCopy_TargetAfterInit()
    var
        R: Record "XA NR1 Line";
        R2: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R2.Init();
        R2 := R;
        R2.Init();
        R2."Entry No." := 2;
        R2.Description := 'D2';
        Log.Reset();
        R2.Insert(true);
        R2.Delete(true);
        if Log.All() = '' then
            Error('no trigger ran');

    end;

    [Test]
    procedure AssignedCopy_TargetInsertedARow()
    var
        R: Record "XA NR1 Line";
        R2: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R2."Entry No." := 7;
        R2.Insert(true);
        R2 := R;
        R2.Init();
        R2."Entry No." := 2;
        R2.Description := 'D2';
        Log.Reset();
        R2.Insert(true);
        R2.Delete(true);
        if Log.All() = '' then
            Error('no trigger ran');

    end;

    [Test]
    procedure AssignedCopy_TargetTemporary()
    var
        R: Record "XA NR1 Line";
        R2: Record "XA NR1 Line" temporary;
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R2 := R;
        R2.Init();
        R2."Entry No." := 2;
        R2.Description := 'D2';
        Log.Reset();
        R2.Insert(true);
        R2.Delete(true);
        if Log.All() = '' then
            Error('no trigger ran');

    end;

    [Test]
    procedure AssignedCopy_SourceReadNotInserted()
    var
        R: Record "XA NR1 Line";
        R2: Record "XA NR1 Line";
        Row: Record "XA NR1 Line";
    begin
        Initialize();
        Row."Entry No." := 1;
        Row.Description := 'D1';
        Row.Insert(true);
        R.Get(1);
        R2 := R;
        R2.Init();
        R2."Entry No." := 2;
        R2.Description := 'D2';
        Log.Reset();
        R2.Insert(true);
        R2.Delete(true);
        if Log.All() = '' then
            Error('no trigger ran');

    end;

    [Test]
    procedure AssignedCopy_SourceNeverInserted()
    var
        R: Record "XA NR1 Line";
        R2: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R2 := R;
        R2.Init();
        R2."Entry No." := 2;
        R2.Description := 'D2';
        Log.Reset();
        R2.Insert(true);
        R2.Delete(true);
        if Log.All() = '' then
            Error('no trigger ran');

    end;

    [Test]
    procedure AssignedCopy_SourceTemporary()
    var
        R: Record "XA NR1 Line" temporary;
        R2: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R2 := R;
        R2.Init();
        R2."Entry No." := 2;
        R2.Description := 'D2';
        Log.Reset();
        R2.Insert(true);
        R2.Delete(true);
        if Log.All() = '' then
            Error('no trigger ran');

    end;

    [Test]
    procedure AssignedCopy_SourceWithUnmeasuredWrite()
    var
        R: Record "XA NR1 Line";
        R2: Record "XA NR1 Line";
        RecRef: RecordRef;
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        RecRef.GetTable(R);
        RecRef.SetTable(R);
        R2 := R;
        R2.Init();
        R2."Entry No." := 2;
        R2.Description := 'D2';
        Log.Reset();
        R2.Insert(true);
        R2.Delete(true);
        if Log.All() = '' then
            Error('no trigger ran');

    end;

    [Test]
    procedure AssignedCopy_ThroughVariant()
    var
        R: Record "XA NR1 Line";
        R2: Record "XA NR1 Line";
        V: Variant;
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        V := R;
        R2 := V;
        R2.Init();
        R2."Entry No." := 2;
        R2.Description := 'D2';
        Log.Reset();
        R2.Insert(true);
        R2.Delete(true);
        if Log.All() = '' then
            Error('no trigger ran');

    end;

    [Test]
    procedure AssignedCopy_OfACopy()
    var
        R: Record "XA NR1 Line";
        R2: Record "XA NR1 Line";
        R3: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R3 := R;
        R2 := R3;
        R2.Init();
        R2."Entry No." := 2;
        R2.Description := 'D2';
        Log.Reset();
        R2.Insert(true);
        R2.Delete(true);
        if Log.All() = '' then
            Error('no trigger ran');

    end;

    [Test]
    procedure AssignedCopy_ThenInsertWithoutTriggers()
    var
        R: Record "XA NR1 Line";
        R2: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R2 := R;
        R2."Entry No." := 2;
        R2.Insert(false);
        R2.Delete(false);

    end;

    [Test]
    procedure AssignedCopy_ThenModify()
    var
        R: Record "XA NR1 Line M";
        R2: Record "XA NR1 Line M";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R2 := R;
        R2.Description := 'M';
        R2.Modify(true);

    end;

    [Test]
    procedure AssignedCopy_ThenDeleteOfRowOne()
    var
        R: Record "XA NR1 Line";
        R2: Record "XA NR1 Line";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R2 := R;
        Log.Reset();
        R2.Delete(true);
        if Log.All() = '' then
            Error('no trigger ran');

    end;
}

codeunit 52171 "NR1 Copy Target"
{
    procedure InsertDeleteByValue(R: Record "XA NR1 Line"; ResetFirst: Boolean)
    var
        Log: Codeunit "XA NR1 Log";
    begin
        if ResetFirst then
            R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
    end;
}
