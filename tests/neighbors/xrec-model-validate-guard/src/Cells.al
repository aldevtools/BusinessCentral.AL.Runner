// Neighbors of the Validate guard of records/xrec.rs xrec_for_table_call: a table procedure called while a Validate of the
// record runs that started inside an Insert, Modify, Delete or Rename (or after a Rename) gets main's xRec (nested_validate.rs
// table_proc_xrec, running_call_xrec.rs); a Modify started inside a Validate gives its own table procedures the Modify's xRec.
table 55990 "XRVG Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Value; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "XRVG Log";
            begin
                Log.Add('V x=' + Format(xRec.Value));
                case Log.Mode() of
                    'val-proc', 'mod-validate':
                        Rec.ProcRead();
                    'val-cu', 'mod-validate-cu':
                        Log.CallProc(Rec);
                    'val-modify':
                        Rec.Modify(true);
                end;
            end;
        }
        field(3; Note; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }

    trigger OnModify()
    var
        Log: Codeunit "XRVG Log";
    begin
        Log.Add('M x=' + Format(xRec.Value));
        case Log.Mode() of
            'mod-validate', 'mod-validate-cu':
                Rec.Validate(Value, 7);
            'val-modify':
                Rec.ProcRead();
        end;
    end;

    procedure ProcRead()
    var
        Log: Codeunit "XRVG Log";
    begin
        Log.Add('P x=' + Format(xRec.Value));
    end;
}

codeunit 55990 "XRVG Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        CurMode: Text;

    procedure Reset(NewMode: Text)
    begin
        Lines := '';
        CurMode := NewMode;
    end;

    procedure Mode(): Text
    begin
        exit(CurMode);
    end;

    procedure Add(Line: Text)
    begin
        Lines += Line + ';';
    end;

    procedure Get(): Text
    begin
        exit(Lines);
    end;

    procedure CallProc(var R: Record "XRVG Row")
    begin
        R.ProcRead();
    end;
}

codeunit 55991 "XRVG Tests"
{
    Subtype = Test;

    local procedure Fresh(var R: Record "XRVG Row")
    begin
        R.DeleteAll(false);
        R.Init();
        R."No." := 'A';
        R.Value := 1;
        R.Insert(false);
    end;

    [Test]
    procedure Plain_ProcCall_BlankXRec()
    var
        R: Record "XRVG Row";
        Log: Codeunit "XRVG Log";
    begin
        Fresh(R);
        Log.Reset('');
        R.ProcRead();
        if Log.Get() <> 'P x=0;' then
            Error('log %1', Log.Get());
    end;

    [Test]
    procedure ModifyInsideValidate_ProcInOnModify()
    var
        R: Record "XRVG Row";
        Log: Codeunit "XRVG Log";
    begin
        Fresh(R);
        Log.Reset('val-modify');
        R.Validate(Value, 5);
        Error('log %1', Log.Get());
    end;
}

// A refusal flags the later tests of its codeunit (ran-after-refused-step): the tests main and head may refuse sit apart.
codeunit 55992 "XRVG Refusals"
{
    Subtype = Test;

    local procedure Fresh(var R: Record "XRVG Row")
    begin
        R.DeleteAll(false);
        R.Init();
        R."No." := 'A';
        R.Value := 1;
        R.Insert(false);
    end;

    [Test]
    procedure ValidateInsideModify_ProcInOnValidate()
    var
        R: Record "XRVG Row";
        Log: Codeunit "XRVG Log";
    begin
        Fresh(R);
        R.Value := 3;
        Log.Reset('mod-validate');
        R.Modify(true);
        Log.Add('end');
        Error('log %1', Log.Get());
    end;

    [Test]
    procedure ValidateInsideModify_ProcThroughCodeunit()
    var
        R: Record "XRVG Row";
        Log: Codeunit "XRVG Log";
    begin
        Fresh(R);
        R.Value := 3;
        Log.Reset('mod-validate-cu');
        R.Modify(true);
        Error('log %1', Log.Get());
    end;

    [Test]
    procedure ValidateAfterRename_ProcInOnValidate()
    var
        R: Record "XRVG Row";
        Log: Codeunit "XRVG Log";
    begin
        Fresh(R);
        R.Rename('B');
        Log.Reset('val-proc');
        R.Validate(Value, 5);
        Error('log %1', Log.Get());
    end;

    [Test]
    procedure ValidateAfterRename_ProcThroughCodeunit()
    var
        R: Record "XRVG Row";
        Log: Codeunit "XRVG Log";
    begin
        Fresh(R);
        R.Rename('B');
        Log.Reset('val-cu');
        R.Validate(Value, 5);
        Error('log %1', Log.Get());
    end;
}
