// Neighbors of the one-xRec-per-operation model (records/xrec.rs): main's answer for an assignment to a
// table procedure's implicit xRec under a write trigger, the reads the model serves, and the refusals it keeps.
table 55900 "XRN Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Value; Integer) { }
        field(3; Note; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }

    trigger OnInsert()
    begin
        RunWriteTrigger('ins');
    end;

    trigger OnModify()
    begin
        RunWriteTrigger('mod');
    end;

    trigger OnDelete()
    begin
        RunWriteTrigger('del');
    end;

    local procedure RunWriteTrigger(Prefix: Text)
    var
        Log: Codeunit "XRN Log";
    begin
        if not Log.Mode().StartsWith(Prefix) then
            exit;
        Log.Add('T x=' + Format(xRec.Value));
        case Log.Mode() of
            Prefix + '-assign':
                Rec.ProcAssign();
            Prefix + '-read':
                Rec.ProcRead();
        end;
        Log.Add('T after x=' + Format(xRec.Value));
    end;

    procedure ProcAssign()
    var
        Log: Codeunit "XRN Log";
    begin
        Log.Add('P x=' + Format(xRec.Value));
        xRec.Value := 99;
    end;

    procedure ProcRead()
    var
        Log: Codeunit "XRN Log";
    begin
        Log.Add('P x=' + Format(xRec.Value) + '/' + xRec."No.");
    end;
}

tableextension 55901 "XRN Row Ext" extends "XRN Row"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "XRN Log";
    begin
        if Log.Mode() = 'ext' then
            Log.Add('E.BI x=' + Format(xRec.Value));
    end;

    trigger OnBeforeDelete()
    var
        Log: Codeunit "XRN Log";
    begin
        if Log.Mode() = 'ext' then
            Log.Add('E.BD x=' + Format(xRec.Value));
    end;
}

codeunit 55902 "XRN Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        CurrentMode: Text;

    procedure Start(NewMode: Text)
    begin
        Lines := '';
        CurrentMode := NewMode;
    end;

    procedure Mode(): Text
    begin
        exit(CurrentMode);
    end;

    procedure Add(Line: Text)
    begin
        if Lines <> '' then
            Lines += '|';
        Lines += Line;
    end;

    procedure Get(): Text
    begin
        exit(Lines);
    end;
}

codeunit 55903 "XRN Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "XRN Log";
        Assert: Codeunit "XRN Assert";

    local procedure Stored(var R: Record "XRN Row"; No: Code[20])
    begin
        Log.Start('');
        R.Init();
        R."No." := No;
        R.Value := 10;
        R.Insert();
    end;

    [Test]
    procedure Hook_ProcAssignsXRec_UnderOnInsert()
    var
        R: Record "XRN Row";
    begin
        // Main's answer kept (running_call_xrec.rs write_trigger_own_call_xrec, a copy): the assignment stays in the procedure.
        Log.Start('ins-assign');
        R."No." := 'A1';
        R.Value := 10;
        R.Insert(true);
        Assert.Equal('T x=10|P x=10|T after x=10', Log.Get());
    end;

    [Test]
    procedure Hook_ProcAssignsXRec_UnderOnModify()
    var
        R: Record "XRN Row";
    begin
        Stored(R, 'A2');
        R.Value := 15;
        Log.Start('mod-assign');
        R.Modify(true);
        Assert.Equal('T x=15|P x=15|T after x=15', Log.Get());
    end;

    [Test]
    procedure Hook_ProcAssignsXRec_UnderOnDelete()
    var
        R: Record "XRN Row";
    begin
        Stored(R, 'A3');
        Log.Start('del-assign');
        R.Delete(true);
        Assert.Equal('T x=10|P x=10|T after x=10', Log.Get());
    end;

    [Test]
    procedure ProcReadsXRec_UnderOnModify()
    var
        R: Record "XRN Row";
    begin
        // Pinned: record/validate/XRecTableProcThroughCodeunit.al "Facts" (a procedure reached from OnModify reads the trigger's xRec).
        Stored(R, 'R1');
        R.Value := 15;
        Log.Start('mod-read');
        R.Modify(true);
        Assert.Equal('T x=15|P x=15/R1|T after x=15', Log.Get());
    end;

    [Test]
    procedure ExtBeforeInsert_ReadsXRec()
    var
        R: Record "XRN Row";
    begin
        Log.Start('ext');
        R."No." := 'E1';
        R.Value := 7;
        R.Insert(true);
        Assert.Equal('E.BI x=7', Log.Get());
    end;

    [Test]
    procedure ExtBeforeDelete_ReadsXRec()
    var
        R: Record "XRN Row";
    begin
        Stored(R, 'E2');
        R.Value := 8;
        Log.Start('ext');
        R.Delete(true);
        Assert.Equal('E.BD x=8', Log.Get());
    end;

    [Test]
    procedure RecordRefInsert_ExtBeforeInsert_ReadsXRec()
    var
        R: Record "XRN Row";
        RR: RecordRef;
    begin
        Log.Start('ext');
        R."No." := 'E3';
        R.Value := 7;
        RR.GetTable(R);
        RR.Insert(true);
        Assert.Equal('E.BI x=7', Log.Get());
    end;

    [Test]
    procedure AfterRename_ProcReadsOldRecord()
    var
        R: Record "XRN Row";
    begin
        Stored(R, 'N1');
        R.Rename('N2');
        Log.Start('');
        R.ProcRead();
        Assert.Equal('P x=10/N1', Log.Get());
    end;

    [Test]
    procedure AfterRename_ThenFind_ProcReadsXRec()
    var
        R: Record "XRN Row";
    begin
        Stored(R, 'N3');
        R.Rename('N4');
        R.Find();
        Log.Start('');
        R.ProcRead();
        Assert.Equal('P x=0/', Log.Get());
    end;

    [Test]
    procedure AfterModify_ProcReadsBlankXRec()
    var
        R: Record "XRN Row";
    begin
        Stored(R, 'M1');
        R.Value := 15;
        R.Modify(true);
        Log.Start('');
        R.ProcRead();
        Assert.Equal('P x=0/', Log.Get());
    end;

    [Test]
    procedure PlainProc_ReadsBlankXRec()
    var
        R: Record "XRN Row";
    begin
        Stored(R, 'B1');
        Log.Start('');
        R.ProcRead();
        Assert.Equal('P x=0/', Log.Get());
    end;
}

codeunit 55904 "XRN Assert"
{
    procedure Equal(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;
}
