codeunit 70400 "NXT Log"
{
    SingleInstance = true;

    var
        Values: Dictionary of [Text, Text];

    procedure Reset()
    begin
        Clear(Values);
    end;

    procedure Note(Site: Text; Value: Text)
    begin
        if not Values.ContainsKey(Site) then
            Values.Add(Site, Value);
    end;

    procedure Get(Site: Text): Text
    var
        Value: Text;
    begin
        if Values.Get(Site, Value) then
            exit(Value);
        exit('<not noted>');
    end;
}

table 70401 "NXT Own"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Log";
            begin
                Log.Note('OWN.AUX', xRec.Note);
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

// No extension: a DeleteAll(true) takes the plain path, whose rows open a call too.
table 70408 "NXT Plain"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Log";
            begin
                Log.Note('PLAIN.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

// A table without extensions whose OnDelete calls a procedure on Rec, qualified, and no Validate.
table 70409 "NXT Plain Proc"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Note := 'TRIG';
        Rec.ReadXQ();
    end;

    procedure ReadXQ()
    var
        Log: Codeunit "NXT Log";
    begin
        Log.Note('PLAINP.PROC', xRec.Note + '/' + xRec.GetFilters());
    end;
}

// No own trigger; its extension's OnBeforeDelete validates: a Validate in a table extension's trigger of a DeleteAll(true) row.
table 70410 "NXT Ext Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Log";
            begin
                Log.Note('EXTROW.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

tableextension 70411 "NXT Ext Row Ext" extends "NXT Ext Row"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }

    trigger OnBeforeDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

// Declares OnBeforeInsert, which writes nothing: G/L Budget Entry takes the measured insert path.
tableextension 70412 "NXT GLBE" extends "G/L Budget Entry"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { DataClassification = CustomerContent; }
    }

    trigger OnBeforeInsert()
    begin
    end;
}

// No own trigger; its extension's OnBeforeDelete calls a procedure that validates: a Validate below a table extension's
// trigger of a DeleteAll(true) row.
table 70413 "NXT Ext Row Proc"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Log";
            begin
                Log.Note('EXTROWP.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

tableextension 70414 "NXT Ext Row Proc Ext" extends "NXT Ext Row Proc"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }

    trigger OnBeforeDelete()
    begin
        Note := 'TRIG';
        ValidateAux();
    end;

    local procedure ValidateAux()
    begin
        Validate(Aux, 7);
    end;
}

// A Microsoft table whose extension's OnBeforeDelete validates: a Validate in a table extension's trigger of a DeleteAll(true)
// row on a table of Microsoft's apps.
tableextension 70415 "NXT Standard Text" extends "Standard Text"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { DataClassification = CustomerContent; }
    }

    trigger OnBeforeDelete()
    begin
        Validate(Description, 'TRIG');
    end;
}

// No own trigger and three extensions of this app, the first of which validates in OnBeforeDelete: a Validate in a table
// extension's trigger of a DeleteAll(true) row.
table 70416 "NXT Ext Row Three"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Log";
            begin
                Log.Note('EXTROW3.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

tableextension 70417 "NXT Ext Row Three E1" extends "NXT Ext Row Three"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }

    trigger OnBeforeDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

tableextension 70418 "NXT Ext Row Three E2" extends "NXT Ext Row Three"
{
    fields
    {
        field(70401; "NXT Note 2"; Text[30]) { }
    }
}

tableextension 70419 "NXT Ext Row Three E3" extends "NXT Ext Row Three"
{
    fields
    {
        field(70402; "NXT Note 3"; Text[30]) { }
    }
}

// No own trigger and six extensions of this app, the first of which validates in OnBeforeDelete: more extensions than the
// cells measure.
table 70420 "NXT Ext Row Six"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Log";
            begin
                Log.Note('EXTROW6.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

tableextension 70421 "NXT Ext Row Six E1" extends "NXT Ext Row Six"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }

    trigger OnBeforeDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

tableextension 70422 "NXT Ext Row Six E2" extends "NXT Ext Row Six"
{
    fields
    {
        field(70401; "NXT Note 2"; Text[30]) { }
    }
}

tableextension 70423 "NXT Ext Row Six E3" extends "NXT Ext Row Six"
{
    fields
    {
        field(70402; "NXT Note 3"; Text[30]) { }
    }
}

tableextension 70424 "NXT Ext Row Six E4" extends "NXT Ext Row Six"
{
    fields
    {
        field(70403; "NXT Note 4"; Text[30]) { }
    }
}

tableextension 70425 "NXT Ext Row Six E5" extends "NXT Ext Row Six"
{
    fields
    {
        field(70404; "NXT Note 5"; Text[30]) { }
    }
}

tableextension 70426 "NXT Ext Row Six E6" extends "NXT Ext Row Six"
{
    fields
    {
        field(70405; "NXT Note 6"; Text[30]) { }
    }
}

// An extension of this app on a table of another app (deps/dep-row): a Validate in its OnBeforeDelete.
tableextension 70427 "NXT Dep Row Ext" extends "NXT Dep Row"
{
    fields
    {
        field(70406; "NXT Note"; Text[30]) { }
    }

    trigger OnBeforeDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

// Its own OnDelete validates, and six extensions of this app add a field only (T6_DeleteAll_Range :1709 measures six).
table 70428 "NXT Own Six"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Log";
            begin
                Log.Note('OWN6.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

tableextension 70429 "NXT Own Six E1" extends "NXT Own Six"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }
}

tableextension 70430 "NXT Own Six E2" extends "NXT Own Six"
{
    fields
    {
        field(70401; "NXT Note 2"; Text[30]) { }
    }
}

tableextension 70431 "NXT Own Six E3" extends "NXT Own Six"
{
    fields
    {
        field(70402; "NXT Note 3"; Text[30]) { }
    }
}

tableextension 70432 "NXT Own Six E4" extends "NXT Own Six"
{
    fields
    {
        field(70403; "NXT Note 4"; Text[30]) { }
    }
}

tableextension 70433 "NXT Own Six E5" extends "NXT Own Six"
{
    fields
    {
        field(70404; "NXT Note 5"; Text[30]) { }
    }
}

tableextension 70434 "NXT Own Six E6" extends "NXT Own Six"
{
    fields
    {
        field(70405; "NXT Note 6"; Text[30]) { }
    }
}

// An extension of this app, a field only, on a table of another app (deps/dep-row) whose own OnDelete validates.
tableextension 70435 "NXT Dep Own Ext" extends "NXT Dep Own"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }
}

// An extension of this app that declares OnBeforeDelete, which writes nothing, on a table of another app whose own
// OnDelete validates.
tableextension 70436 "NXT Dep Own Trig Ext" extends "NXT Dep Own Trig"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }

    trigger OnBeforeDelete()
    begin
    end;
}

// An extension of this app on a table of another app with no own trigger: its OnBeforeDelete validates in a procedure.
tableextension 70477 "NXT Dep Row Proc Ext" extends "NXT Dep Row Proc"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }

    trigger OnBeforeDelete()
    begin
        ValidateAux();
    end;

    procedure ValidateAux()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

// An extension of this app on a table of another app that declares OnModify: its OnBeforeDelete validates.
tableextension 70478 "NXT Dep Row Own Trig Ext" extends "NXT Dep Row Own Trig"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }

    trigger OnBeforeDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

// A copy of DR's extension (XRecOwnValidateObjects.al:1475-1488, "LT XOV DR E1") on the copy of DR's table: the served
// control of the DR pin.
tableextension 70400 "NXT Dep DR Ext" extends "NXT Dep DR"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }

    trigger OnBeforeDelete()
    begin
        Note := 'TRIG';
        ReadX('D');
        Validate(Aux, 9);
    end;
}

// The same, with a second trigger beside DR's OnBeforeDelete.
tableextension 70401 "NXT Dep DR Two Trig Ext" extends "NXT Dep DR Two Trig"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }

    trigger OnBeforeDelete()
    begin
        Note := 'TRIG';
        ReadX('D');
        Validate(Aux, 9);
    end;

    trigger OnAfterDelete()
    begin
    end;
}

// The same, with a trigger on its field beside DR's OnBeforeDelete.
tableextension 70406 "NXT Dep DR Field Trig Ext" extends "NXT Dep DR Field Trig"
{
    fields
    {
        field(70400; "NXT Note"; Text[30])
        {
            trigger OnValidate()
            begin
            end;
        }
    }

    trigger OnBeforeDelete()
    begin
        Note := 'TRIG';
        ReadX('D');
        Validate(Aux, 9);
    end;
}

// DR's extension on a table whose ReadX differs from DR's.
tableextension 70407 "NXT Dep DR Callee Ext" extends "NXT Dep DR Callee"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }

    trigger OnBeforeDelete()
    begin
        Note := 'TRIG';
        ReadX('D');
        Validate(Aux, 9);
    end;
}

// No extension; its own OnDelete writes Rec's view by Mode before it validates (the TV cells: TV_DeleteAll_SetRangeInTrigger
// :1561, TV_DeleteAll_SetFilterInTrigger :1575); modes 3 to 16, 18 to 22 and 24 flip one fact of a cell each, mode 17
// runs a DeleteAll on the caller and modes 23 and 25 write the caller's view.
table 70479 "NXT Own View"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Log";
            begin
                Log.Note('VIEW' + Format(Mode) + '.AUX', xRec.Note + '/' + xRec.GetFilters());
                Log.Note('VIEW' + Format(Mode) + '.AUX.' + Format("Entry No."), xRec.Note + '/' + xRec.GetFilters());
            end;
        }
        field(4; Mode; Integer) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    var
        Holder: Codeunit "NXT View Holder";
    begin
        case Mode of
            1:
                SetRange("Entry No.", 1);
            2, 5:
                SetFilter("Entry No.", '1..9');
            3:
                SetFilter("Entry No.", '2..9');
            4:
                SetFilter(Note, '<>X');
            6:
                SetFilterOnKey();
            7, 12:
                SetFilter("Entry No.", '1');
            8:
                SetRange("Entry No.", 1, 9);
            9:
                begin
                    SetFilter("Entry No.", '1..9');
                    SetFilter("Entry No.", '1..9');
                end;
            10:
                begin
                    SetRange("Entry No.", 1, 2);
                    SetFilter("Entry No.", '1..9');
                end;
            11:
                SetFilter("Entry No.", '1..9');
            13:
                SetCurrentKey("Entry No.");
            14:
                SetFilter("Entry No.", Format("Entry No."));
            15:
                SetFilter("Entry No.", '1..8');
            16:
                SetRange("Entry No.", "Entry No.");
            17:
                Holder.DeleteRowTen();
            18:
                SetRecFilter();
            19:
                xRec.SetFilter("Entry No.", '1..9');
            20:
                begin
                    SetFilter("Entry No.", '1..9');
                    MarkedOnly(false);
                end;
            21:
                SetFilter("Entry No.", '');
            22:
                Modify(true);
            23:
                Holder.SetCallerFilter();
            24:
                ModifyOther();
            25:
                Holder.ClearCallerMarks();
        end;
        Note := 'TRIG';
        if Mode in [11, 12] then
            Rec.ReadX();
        if Mode = 5 then
            ValidateAux()
        else
            Validate(Aux, 7);
    end;

    trigger OnModify()
    begin
        if Mode = 22 then
            xRec.SetFilter("Entry No.", '1..9');
    end;

    procedure ReadX()
    var
        Log: Codeunit "NXT Log";
    begin
        Log.Note('VIEWP' + Format(Mode), xRec.Note + '/' + xRec.GetFilters());
    end;

    local procedure ModifyOther()
    var
        Other: Record "NXT View Other";
    begin
        if not Other.Get(1) then begin
            Other."Entry No." := 1;
            Other.Insert(false);
        end;
        Other.Modify(true);
    end;

    local procedure SetFilterOnKey()
    begin
        SetFilter("Entry No.", '1..9');
    end;

    local procedure ValidateAux()
    begin
        Validate(Aux, 7);
    end;
}

// One record of "NXT Own View" for the whole session, so that a row's OnDelete reaches the caller of its DeleteAll.
codeunit 70401 "NXT View Holder"
{
    SingleInstance = true;

    var
        R: Record "NXT Own View";

    // DeleteAll(true) of rows 1 to Count.
    procedure DeleteAllRows(Count: Integer)
    begin
        R.SetRange("Entry No.", 1, Count);
        R.DeleteAll(true);
    end;

    // A DeleteAll(true) on the same record of row 10 only; its filter stays.
    procedure DeleteRowTen()
    begin
        R.SetRange("Entry No.", 10);
        R.DeleteAll(true);
    end;

    // A write of the caller's view while its DeleteAll runs.
    procedure SetCallerFilter()
    begin
        R.SetFilter("Entry No.", '1..9');
    end;

    // DeleteAll(true) of rows 1 to Count with row 1 marked and MarkedOnly off (the runner gives no call to a row of
    // such a caller).
    procedure DeleteAllRowsMarked(Count: Integer)
    begin
        R.SetRange("Entry No.", 1, Count);
        R.FindFirst();
        R.Mark(true);
        R.DeleteAll(true);
    end;

    // The other write of the caller's view: its marks go.
    procedure ClearCallerMarks()
    begin
        R.ClearMarks();
    end;
}

// A table whose OnModify writes its xRec's view: a trigger xRec of a table other than the row's.
table 70403 "NXT View Other"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnModify()
    begin
        xRec.SetFilter("Entry No.", '1..9');
    end;
}

// One extension of this app (ER's layout, ER_DeleteAll_Range :1053) whose OnBeforeDelete runs SetRange on Rec before it
// validates: the TV cells write the view in the table's own trigger only.
table 70402 "NXT Ext View"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Log";
            begin
                Log.Note('EXTVIEW.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

tableextension 70408 "NXT Ext View E1" extends "NXT Ext View"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }

    trigger OnBeforeDelete()
    begin
        SetRange("Entry No.", 1);
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

// Three extensions of this app, a field each, on a table whose own OnDelete validates: a row's own trigger is measured
// with none to six such extensions.
table 70450 "NXT Own Three"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Log";
            begin
                Log.Note('OWN3.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

tableextension 70451 "NXT Own Three E1" extends "NXT Own Three"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }
}

tableextension 70452 "NXT Own Three E2" extends "NXT Own Three"
{
    fields
    {
        field(70401; "NXT Note 2"; Text[30]) { }
    }
}

tableextension 70453 "NXT Own Three E3" extends "NXT Own Three"
{
    fields
    {
        field(70402; "NXT Note 3"; Text[30]) { }
    }
}

// Two extensions of this app, a field each, on a table whose own OnDelete sets a filter on Rec before it validates.
table 70437 "NXT Own Two Flt"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Log";
            begin
                Log.Note('OWN2F.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        SetFilter("Entry No.", '1..9');
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

tableextension 70438 "NXT Own Two Flt E1" extends "NXT Own Two Flt"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }
}

tableextension 70439 "NXT Own Two Flt E2" extends "NXT Own Two Flt"
{
    fields
    {
        field(70401; "NXT Note 2"; Text[30]) { }
    }
}

// One extension of this app, a field only, on a table whose own OnDelete validates: on a temporary record a row's own
// trigger is measured with no extension or one that declares OnBeforeDelete, not with this one.
table 70454 "NXT Own One"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Log";
            begin
                Log.Note('OWN1.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

tableextension 70455 "NXT Own One E1" extends "NXT Own One"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }
}

// Two extensions of this app that declare OnBeforeDelete, which writes nothing, on a table whose own OnDelete validates:
// a row's own trigger is measured with one such extension only.
table 70456 "NXT Own Two Trig"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Log";
            begin
                Log.Note('OWN2T.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

tableextension 70457 "NXT Own Two Trig E1" extends "NXT Own Two Trig"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }

    trigger OnBeforeDelete()
    begin
    end;
}

tableextension 70458 "NXT Own Two Trig E2" extends "NXT Own Two Trig"
{
    fields
    {
        field(70401; "NXT Note 2"; Text[30]) { }
    }

    trigger OnBeforeDelete()
    begin
    end;
}

// One extension of this app that declares OnDelete, which writes nothing, on a table whose own OnDelete validates: a
// row's own trigger is measured with one that declares OnBeforeDelete only.
table 70459 "NXT Own Ext OnDelete"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Log";
            begin
                Log.Note('OWNOD.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

tableextension 70460 "NXT Own Ext OnDelete E1" extends "NXT Own Ext OnDelete"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }

    trigger OnDelete()
    begin
    end;
}

// The log of the T1D cells (XRecOwnValidateObjects.al:448-474), its Add as the cell's.
codeunit 70465 "NXT Line Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];

    procedure Add(Line: Text)
    begin
        Lines.Add(Line);
    end;
}

// A log whose Add differs from the cell's.
codeunit 70466 "NXT Line Log Two"
{
    SingleInstance = true;

    var
        Lines: List of [Text];

    procedure Add(Line: Text)
    begin
        Lines.Add(Line);
        Lines.Add(Line);
    end;
}

// T1D_DeleteAll_Range :792's extension (XRecOwnValidateObjects.al:390-410), its triggers and bodies as the cell's.
table 70475 "NXT Own T1D"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Log";
            begin
                Log.Note('OWNT1D.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

tableextension 70476 "NXT Own T1D E1" extends "NXT Own T1D"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NXT Line Log";
    begin
        Log.Add('E.BI x=' + xRec.Note + '/' + Format(xRec.Aux));
    end;

    trigger OnBeforeDelete()
    var
        Log: Codeunit "NXT Line Log";
    begin
        Log.Add('E.BD x=' + xRec.Note + '/' + Format(xRec.Aux));
    end;
}

// The T1D extension without its OnBeforeInsert: the trigger set differs.
table 70461 "NXT Own BD Only"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Log";
            begin
                Log.Note('OWNBD.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

tableextension 70462 "NXT Own BD Only E1" extends "NXT Own BD Only"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }

    trigger OnBeforeDelete()
    var
        Log: Codeunit "NXT Line Log";
    begin
        Log.Add('E.BD x=' + xRec.Note + '/' + Format(xRec.Aux));
    end;
}

// The T1D extension whose OnBeforeDelete also writes Rec: that body differs.
table 70463 "NXT Own T1D Writes"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Log";
            begin
                Log.Note('OWNT1DW.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

tableextension 70464 "NXT Own T1D Writes E1" extends "NXT Own T1D Writes"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NXT Line Log";
    begin
        Log.Add('E.BI x=' + xRec.Note + '/' + Format(xRec.Aux));
    end;

    trigger OnBeforeDelete()
    var
        Log: Codeunit "NXT Line Log";
    begin
        Log.Add('E.BD x=' + xRec.Note + '/' + Format(xRec.Aux));
        Rec."NXT Note" := 'EXT';
    end;
}

// The T1D extension whose OnBeforeInsert logs Rec, not xRec: that body differs (a row never runs it).
table 70467 "NXT Own T1D BI Differs"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Log";
            begin
                Log.Note('OWNT1DBI.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

tableextension 70468 "NXT Own T1D BI Differs E1" extends "NXT Own T1D BI Differs"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NXT Line Log";
    begin
        Log.Add('E.BI x=' + Rec.Note + '/' + Format(Rec.Aux));
    end;

    trigger OnBeforeDelete()
    var
        Log: Codeunit "NXT Line Log";
    begin
        Log.Add('E.BD x=' + xRec.Note + '/' + Format(xRec.Aux));
    end;
}

// The T1D extension calling a log whose Add differs: the procedure they call differs.
table 70469 "NXT Own T1D Callee"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Log";
            begin
                Log.Note('OWNT1DC.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

tableextension 70470 "NXT Own T1D Callee E1" extends "NXT Own T1D Callee"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NXT Line Log Two";
    begin
        Log.Add('E.BI x=' + xRec.Note + '/' + Format(xRec.Aux));
    end;

    trigger OnBeforeDelete()
    var
        Log: Codeunit "NXT Line Log Two";
    begin
        Log.Add('E.BD x=' + xRec.Note + '/' + Format(xRec.Aux));
    end;
}

// The T1D extension whose field declares OnValidate: the trigger set differs.
table 70471 "NXT Own T1D Field Trig"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Log";
            begin
                Log.Note('OWNT1DF.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

tableextension 70472 "NXT Own T1D Field Trig E1" extends "NXT Own T1D Field Trig"
{
    fields
    {
        field(70400; "NXT Note"; Text[30])
        {
            trigger OnValidate()
            begin
            end;
        }
    }

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NXT Line Log";
    begin
        Log.Add('E.BI x=' + xRec.Note + '/' + Format(xRec.Aux));
    end;

    trigger OnBeforeDelete()
    var
        Log: Codeunit "NXT Line Log";
    begin
        Log.Add('E.BD x=' + xRec.Note + '/' + Format(xRec.Aux));
    end;
}

// One extension of this app whose field declares OnValidate, no insert or delete trigger.
table 70473 "NXT Own Field Trig"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Log";
            begin
                Log.Note('OWNFT.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

tableextension 70474 "NXT Own Field Trig E1" extends "NXT Own Field Trig"
{
    fields
    {
        field(70400; "NXT Note"; Text[30])
        {
            trigger OnValidate()
            begin
            end;
        }
    }
}

// One extension each, a field only: the shape of runner issue 10402.
tableextension 70402 "NXT Sales Header" extends "Sales Header"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { DataClassification = CustomerContent; }
    }
}

tableextension 70403 "NXT Purchase Header" extends "Purchase Header"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { DataClassification = CustomerContent; }
    }
}

// Declares OnBeforeInsert: the call takes the measured insert path on a Microsoft table outside the measured lists.
tableextension 70404 "NXT Job" extends Job
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { DataClassification = CustomerContent; }
    }

    trigger OnBeforeInsert()
    begin
        if Rec.Description = 'TOUCH' then
            Rec.SetFilter(Description, '<>%1', 'NONE');
        if Rec.Description = 'CHECK' then begin
            Rec.TestField(Description);
            Rec.Description := 'CHECKED';
        end;
    end;
}

// Declares OnBeforeInsert, which writes nothing: an app table whose own trigger already gets the handed-out xRec.
tableextension 70405 "NXT Own Ext" extends "NXT Own"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { }
    }

    trigger OnBeforeInsert()
    begin
    end;
}

codeunit 70406 "NXT Subscribers"
{
    [EventSubscriber(ObjectType::Table, Database::"Sales Header", 'OnAfterValidateEvent', 'Location Code', false, false)]
    local procedure SHLocationCode(var Rec: Record "Sales Header"; var xRec: Record "Sales Header")
    var
        Log: Codeunit "NXT Log";
    begin
        Log.Note('SH.LOC', xRec."No.");
    end;

    [EventSubscriber(ObjectType::Table, Database::"Sales Header", 'OnAfterValidateEvent', 'Incoming Document Entry No.', false, false)]
    local procedure SHIncomingDoc(var Rec: Record "Sales Header"; var xRec: Record "Sales Header")
    var
        Log: Codeunit "NXT Log";
    begin
        Log.Note('SH.INC', xRec."Applies-to ID");
        Log.Note('SH.INCF', xRec.GetFilters());
    end;

    [EventSubscriber(ObjectType::Table, Database::"Purchase Header", 'OnAfterValidateEvent', 'Sell-to Customer No.', false, false)]
    local procedure PHSellTo(var Rec: Record "Purchase Header"; var xRec: Record "Purchase Header")
    var
        Log: Codeunit "NXT Log";
    begin
        Log.Note('PH.SELL', xRec."No.");
    end;

    [EventSubscriber(ObjectType::Table, Database::"Purchase Header", 'OnAfterValidateEvent', 'Incoming Document Entry No.', false, false)]
    local procedure PHIncomingDoc(var Rec: Record "Purchase Header"; var xRec: Record "Purchase Header")
    var
        Log: Codeunit "NXT Log";
    begin
        Log.Note('PH.INC', xRec."Applies-to ID");
    end;

    [EventSubscriber(ObjectType::Table, Database::Job, 'OnAfterValidateEvent', 'WIP Posting Method', false, false)]
    local procedure JobWipPostingMethod(var Rec: Record Job; var xRec: Record Job)
    var
        Log: Codeunit "NXT Log";
    begin
        Log.Note('JOB.WPM', xRec."No.");
    end;

    // The body of the cell's subscriber (XRecOwnValidateObjects.al:620-623), under this app's names.
    [EventSubscriber(ObjectType::Table, Database::"G/L Budget Entry", 'OnInsertOnAfterUpdateDimSets', '', false, false)]
    local procedure GLBELockTable(var TempDimensionSetEntry: Record "Dimension Set Entry" temporary; var GLBudgetEntry: Record "G/L Budget Entry")
    begin
        if (GLBudgetEntry."Budget Name" = 'NXTB') and (GLBudgetEntry.Description = 'CALLER') then
            GLBudgetEntry.LockTable();
    end;

    // The cell's body, in a subscriber that also subscribes to a second event.
    [EventSubscriber(ObjectType::Table, Database::"G/L Budget Entry", 'OnInsertOnAfterUpdateDimSets', '', false, false)]
    [EventSubscriber(ObjectType::Table, Database::"G/L Budget Entry", 'OnAfterShowDimensions', '', false, false)]
    local procedure GLBELockTableTwoEvents(var GLBudgetEntry: Record "G/L Budget Entry")
    begin
        if (GLBudgetEntry."Budget Name" = 'NXTS') and (GLBudgetEntry.Description = 'CALLER') then
            GLBudgetEntry.LockTable();
    end;

    // A body that differs from the cell's in its text only: it writes Rec before LockTable and calls no procedure.
    [EventSubscriber(ObjectType::Table, Database::"G/L Budget Entry", 'OnInsertOnAfterUpdateDimSets', '', false, false)]
    local procedure GLBEWritesThenLocks(var TempDimensionSetEntry: Record "Dimension Set Entry" temporary; var GLBudgetEntry: Record "G/L Budget Entry")
    begin
        if (GLBudgetEntry."Budget Name" = 'NXTW') and (GLBudgetEntry.Description = 'CALLER') then begin
            GLBudgetEntry.Description := 'SUBS';
            GLBudgetEntry.LockTable();
        end;
    end;

    [EventSubscriber(ObjectType::Table, Database::"G/L Budget Entry", 'OnInsertOnAfterUpdateDimSets', '', false, false)]
    local procedure GLBEOtherActs(var TempDimensionSetEntry: Record "Dimension Set Entry" temporary; var GLBudgetEntry: Record "G/L Budget Entry")
    begin
        case GLBudgetEntry."Budget Name" of
            'NXTF':
                if GLBudgetEntry.FieldNo(Description) = 0 then;
            'NXTP':
                LockBudgetEntry(GLBudgetEntry);
        end;
    end;

    local procedure LockBudgetEntry(var GLBudgetEntry: Record "G/L Budget Entry")
    begin
        GLBudgetEntry.LockTable();
    end;

    [EventSubscriber(ObjectType::Table, Database::"G/L Budget Entry", 'OnAfterValidateEvent', 'Dimension Set ID', false, false)]
    local procedure GLBEDimSetId(var Rec: Record "G/L Budget Entry"; var xRec: Record "G/L Budget Entry")
    var
        Log: Codeunit "NXT Log";
    begin
        if Rec."Budget Name" in ['NXTB', 'NXTF', 'NXTP', 'NXTS', 'NXTW'] then
            Log.Note('GLBE.DIM', xRec.Description + '|' + Format(xRec."User ID" = ''));
    end;

    [EventSubscriber(ObjectType::Table, Database::"Standard Text", 'OnAfterValidateEvent', 'Description', false, false)]
    local procedure STDescription(var Rec: Record "Standard Text"; var xRec: Record "Standard Text")
    var
        Log: Codeunit "NXT Log";
    begin
        Log.Note('ST.DESC', xRec.Description + '/' + xRec.GetFilters());
    end;

    [EventSubscriber(ObjectType::Table, Database::"Sales Header", 'OnAfterInsertEvent', '', false, false)]
    local procedure SHAfterInsert(var Rec: Record "Sales Header"; RunTrigger: Boolean)
    begin
        if Rec."Your Reference" <> 'NXTSUB' then
            exit;
        Rec."Applies-to ID" := 'NXTSUB';
        Rec.Validate("Incoming Document Entry No.", 0);
    end;
}
